//! 照合の合計・ハッシュ（`reconcile_totals.total.*`）。

use crate::com_error_detail::Look;
use crate::reconcile_totals::error_codes as ec;
use super::sha256::{hex, sha256};
use crate::bizcore::{invalid, invalid_w, range, shape_err, Big, Res};
use crate::migrate::{
    at, cell, data_rows, fmt_dec, is_dig, need_col, opt_cols, opt_int, parse_opts, read_number, strip, sum_scaled, width, Dec,
    Row, MAX_COLS, MAX_LEN,
};
use std::collections::{BTreeMap, HashMap, HashSet};

type Digest = [u8; 32];

fn enc(c: &str) -> Vec<u8> {
    format!("{}:{}", c.len(), c).into_bytes()
}

/// 列のセル 1 つのダイジェスト（32 バイト）
fn cell_digest(c: &str) -> Digest {
    let mut b = b"C".to_vec();
    b.extend(enc(c));
    sha256(&b)
}

fn row_digest(cells: &[String]) -> Digest {
    let mut b = format!("R{};", cells.len()).into_bytes();
    for c in cells {
        b.extend(enc(c));
    }
    sha256(&b)
}

/// 順序によらないハッシュ: 各ダイジェストの先頭 16 バイト（ビッグエンディアン）を 128 ビットの整数として足し、2^128 で割った余りを 32 桁の 16 進にする
fn set_hash(ds: &[Digest]) -> String {
    let mut t: u128 = 0;
    for d in ds {
        let mut b = [0u8; 16];
        b.copy_from_slice(&d[..16]);
        t = t.wrapping_add(u128::from_be_bytes(b));
    }
    format!("{:032x}", t)
}

/// 順序つきのハッシュ: ダイジェストを順に並べて SHA-256 にかけ、先頭 16 バイトを 32 桁の 16 進にする
fn ordered_hash(ds: &[Digest]) -> String {
    let mut all = Vec::with_capacity(ds.len() * 32);
    for d in ds {
        all.extend_from_slice(d);
    }
    hex(&sha256(&all)[..16])
}

fn norm_cell(c: &str, trim: bool, num: bool) -> Res<String> {
    let c = if trim { strip(c) } else { c };
    if num {
        if strip(c).is_empty() {
            return Ok(String::new());
        }
        let d = read_number(c, 2)?;
        return Ok(fmt_dec(&d.v, d.s));
    }
    Ok(c.to_string())
}

fn col_norm(rows: &[Row], col: i64, trim: bool, num: bool) -> Res<Vec<String>> {
    let mut out = Vec::with_capacity(rows.len());
    for r in rows {
        match norm_cell(cell(r.row, col), trim, num) {
            Ok(v) => out.push(v),
            Err(e) => return Err(at(&e, &r.n.to_string())),
        }
    }
    Ok(out)
}

fn col_opts(options: &str) -> Res<(bool, bool, bool)> {
    let o = parse_opts(options, &["header", "trim", "num"], &[])?;
    Ok((
        opt_int(&o, "header", 0, 1, Some(0))? == 1,
        opt_int(&o, "trim", 0, 1, Some(0))? == 1,
        opt_int(&o, "num", 0, 1, Some(0))? == 1,
    ))
}

struct RowOpt {
    header: bool,
    trim: bool,
    num: Vec<i64>,
    cols: Option<Vec<i64>>,
}

fn row_opts(options: &str, allowed: &[&str]) -> Res<RowOpt> {
    let o = parse_opts(options, allowed, &[])?;
    Ok(RowOpt {
        header: opt_int(&o, "header", 0, 1, Some(0))? == 1,
        trim: opt_int(&o, "trim", 0, 1, Some(0))? == 1,
        num: opt_cols(&o, "num", MAX_COLS as usize)?.unwrap_or_default(),
        cols: opt_cols(&o, "cols", MAX_COLS as usize)?,
    })
}

const ROW_ALLOWED: [&str; 4] = ["header", "trim", "num", "cols"];

/// 選んだ列（無ければ全列。幅は表の最大の幅）のセルを整える。num は選んだ列の何番目か
fn row_cells(row: &[String], cols: &Option<Vec<i64>>, ncols_all: usize, trim: bool, num: &[i64], ri: usize) -> Res<Vec<String>> {
    let cs: Vec<i64> = match cols {
        Some(c) => c.clone(),
        None => (1..=ncols_all as i64).collect(),
    };
    let mut out = Vec::with_capacity(cs.len());
    for (p, &c) in cs.iter().enumerate() {
        match norm_cell(cell(row, c), trim, num.contains(&(p as i64 + 1))) {
            Ok(v) => out.push(v),
            Err(e) => return Err(at(&e, &format!("{}:{}", ri, c))),
        }
    }
    Ok(out)
}

fn digests(table: &[Vec<String>], h: bool, t: bool, num: &[i64], cols: &Option<Vec<i64>>) -> Res<Vec<Digest>> {
    let rows = data_rows(table, h)?;
    let w = width(table);
    let mut out = Vec::with_capacity(rows.len());
    for r in &rows {
        out.push(row_digest(&row_cells(r.row, cols, w, t, num, r.n)?));
    }
    Ok(out)
}

fn read_col_nums(rows: &[Row], col: i64, blank_mode: i64) -> Res<Vec<Dec>> {
    let mut vals = Vec::new();
    for r in rows {
        let c = cell(r.row, col);
        if strip(c).is_empty() {
            if blank_mode == 1 {
                return Err(invalid_w(&r.n.to_string(), "").with_code(ec::BLANK_NUMBER));
            }
            continue;
        }
        match read_number(c, 0) {
            Ok(v) => vals.push(v),
            Err(e) => return Err(at(&e, &r.n.to_string())),
        }
    }
    Ok(vals)
}

const CT_KINDS: [&str; 6] = ["sum", "hash", "ordhash", "nonblank", "blank", "distinct"];

/// 規則の指定（(列, 種類) の並びと、表全体のハッシュの種類）
type CtSpec = (Vec<(i64, String)>, Option<String>);

fn parse_ct_spec(text: &str) -> Res<CtSpec> {
    let o = parse_opts(text, &["cols", "table"], &[])?;
    let mut items = Vec::new();
    if let Some(v) = o.get("cols") {
        let parts: Vec<&str> = v.split(',').collect();
        if parts.len() as i64 > MAX_COLS {
            return Err(invalid_w("cols", "").with_code(ec::BAD_CONTROL_SPEC));
        }
        for p in parts {
            let (c, k) = match p.find(':') {
                Some(i) => (&p[..i], &p[i + 1..]),
                None => (p, ""),
            };
            let ok = is_dig(c) && c.len() <= 4 && !c.starts_with('0') && crate::migrate::atoi(c) <= MAX_COLS && CT_KINDS.contains(&k);
            if !ok {
                return Err(invalid_w("cols", "").with_code(ec::BAD_CONTROL_SPEC));
            }
            items.push((crate::migrate::atoi(c), k.to_string()));
        }
    }
    let tk = o.get("table").map(|s| s.to_string());
    if let Some(t) = &tk {
        if t != "hash" && t != "ordhash" {
            return Err(invalid_w("table", "").with_code(ec::BAD_CONTROL_SPEC));
        }
    }
    Ok((items, tk))
}

/// SHA-256 を 16 進で出す（UTF-8）
pub fn sha256_hex(t: &str) -> Res<String> {
    Ok(hex(&sha256(t.as_bytes())))
}

fn col_digests(vals: &[String]) -> Vec<Digest> {
    vals.iter().map(|v| cell_digest(v)).collect()
}

/// 列のハッシュ（行の順によらない）
pub fn column_hash(table: &[Vec<String>], col: i64, options: &str) -> Res<String> {
    column_hash_body(table, col, options)
        .map_err(|e| e.look(crate::reconcile_totals::error_codes::LOOK_TOTAL_COLUMN_HASH, &[&table, &col, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn column_hash_body(table: &[Vec<String>], col: i64, options: &str) -> Res<String> {
    need_col(col)?;
    let (h, t, n) = col_opts(options)?;
    let vals = col_norm(&data_rows(table, h)?, col, t, n)?;
    Ok(set_hash(&col_digests(&vals)))
}

/// 列のハッシュ（行の順を含む）
pub fn column_hash_ordered(table: &[Vec<String>], col: i64, options: &str) -> Res<String> {
    column_hash_ordered_body(table, col, options)
        .map_err(|e| e.look(crate::reconcile_totals::error_codes::LOOK_TOTAL_COLUMN_HASH_ORDERED, &[&table, &col, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn column_hash_ordered_body(table: &[Vec<String>], col: i64, options: &str) -> Res<String> {
    need_col(col)?;
    let (h, t, n) = col_opts(options)?;
    let vals = col_norm(&data_rows(table, h)?, col, t, n)?;
    Ok(ordered_hash(&col_digests(&vals)))
}

/// 1 行のハッシュ
pub fn row_hash(cells: &[String], options: &str) -> Res<String> {
    row_hash_body(cells, options)
        .map_err(|e| e.look(crate::reconcile_totals::error_codes::LOOK_TOTAL_ROW_HASH, &[&cells, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn row_hash_body(cells: &[String], options: &str) -> Res<String> {
    let o = parse_opts(options, &["trim", "num"], &[])?;
    let t = opt_int(&o, "trim", 0, 1, Some(0))? == 1;
    let num = opt_cols(&o, "num", MAX_COLS as usize)?.unwrap_or_default();
    if cells.len() as i64 > MAX_COLS {
        return Err(range().with_code(ec::ROW_TOO_WIDE));
    }
    let d = row_digest(&row_cells(cells, &None, cells.len(), t, &num, 1)?);
    Ok(hex(&d)[..32].to_string())
}

/// 表のハッシュ（行の順によらない）
pub fn table_hash(table: &[Vec<String>], options: &str) -> Res<String> {
    table_hash_body(table, options)
        .map_err(|e| e.look(crate::reconcile_totals::error_codes::LOOK_TOTAL_TABLE_HASH, &[&table, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn table_hash_body(table: &[Vec<String>], options: &str) -> Res<String> {
    let ro = row_opts(options, &ROW_ALLOWED)?;
    Ok(set_hash(&digests(table, ro.header, ro.trim, &ro.num, &ro.cols)?))
}

/// 表のハッシュ（行の順を含む）
pub fn table_hash_ordered(table: &[Vec<String>], options: &str) -> Res<String> {
    table_hash_ordered_body(table, options)
        .map_err(|e| e.look(crate::reconcile_totals::error_codes::LOOK_TOTAL_TABLE_HASH_ORDERED, &[&table, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn table_hash_ordered_body(table: &[Vec<String>], options: &str) -> Res<String> {
    let ro = row_opts(options, &ROW_ALLOWED)?;
    Ok(ordered_hash(&digests(table, ro.header, ro.trim, &ro.num, &ro.cols)?))
}

/// 列の合計（小数も正確に）
pub fn column_sum(table: &[Vec<String>], col: i64, options: &str) -> Res<String> {
    column_sum_body(table, col, options)
        .map_err(|e| e.look(crate::reconcile_totals::error_codes::LOOK_TOTAL_COLUMN_SUM, &[&table, &col, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn column_sum_body(table: &[Vec<String>], col: i64, options: &str) -> Res<String> {
    need_col(col)?;
    let o = parse_opts(options, &["header", "blank"], &[])?;
    let h = opt_int(&o, "header", 0, 1, Some(0))? == 1;
    let b = opt_int(&o, "blank", 0, 1, Some(0))?;
    let (t, s) = sum_scaled(&read_col_nums(&data_rows(table, h)?, col, b)?, true)?;
    Ok(fmt_dec(&t, s))
}

/// キーごとの件数と合計
pub fn group_totals(table: &[Vec<String>], kcol: i64, vcol: i64, options: &str) -> Res<Vec<Vec<String>>> {
    group_totals_body(table, kcol, vcol, options)
        .map_err(|e| e.look(crate::reconcile_totals::error_codes::LOOK_TOTAL_GROUP_TOTALS, &[&table, &kcol, &vcol, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn group_totals_body(table: &[Vec<String>], kcol: i64, vcol: i64, options: &str) -> Res<Vec<Vec<String>>> {
    need_col(kcol)?;
    need_col(vcol)?;
    let o = parse_opts(options, &["header", "trim"], &[])?;
    let h = opt_int(&o, "header", 0, 1, Some(0))? == 1;
    let tr = opt_int(&o, "trim", 0, 1, Some(0))? == 1;
    let rows = data_rows(table, h)?;
    let mut groups: BTreeMap<String, (usize, Vec<Dec>)> = BTreeMap::new();
    let mut allv: Vec<Dec> = Vec::new();
    for row in &rows {
        let mut k = cell(row.row, kcol).to_string();
        if tr {
            k = strip(&k).to_string();
        }
        let g = groups.entry(k).or_insert((0, Vec::new()));
        g.0 += 1;
        let c = cell(row.row, vcol);
        if !strip(c).is_empty() {
            let v = match read_number(c, 0) {
                Ok(v) => v,
                Err(e) => return Err(at(&e, &row.n.to_string())),
            };
            g.1.push(v.clone());
            allv.push(v);
        }
    }
    let sc = allv.iter().map(|d| d.s).max().unwrap_or(0);
    if sc > crate::migrate::MAX_SCALE_SUM {
        return Err(range().with_code(crate::migrate::error_codes::SCALE_TOO_LARGE));
    }
    let mut out = Vec::new();
    for (k, (n, vs)) in &groups {
        let mut v = vs.clone();
        v.push(Dec { v: Big::zero(), s: sc });
        let (tot, _) = sum_scaled(&v, true)?;
        out.push(vec![k.clone(), n.to_string(), fmt_dec(&tot, sc)]);
    }
    Ok(out)
}

/// コントロールトータル（件数・合計・ハッシュ）を出す
pub fn control_totals(table: &[Vec<String>], spec: &str, options: &str) -> Res<Vec<Vec<String>>> {
    control_totals_body(table, spec, options)
        .map_err(|e| e.look(crate::reconcile_totals::error_codes::LOOK_TOTAL_CONTROL_TOTALS, &[&table, &spec, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn control_totals_body(table: &[Vec<String>], spec: &str, options: &str) -> Res<Vec<Vec<String>>> {
    let (items, tk) = parse_ct_spec(spec)?;
    let ro = row_opts(options, &["header", "trim", "num"])?;
    let rows = data_rows(table, ro.header)?;
    let mut out = vec![vec!["0".to_string(), "rows".to_string(), rows.len().to_string()]];
    for (col, k) in &items {
        let cs = col.to_string();
        if k == "sum" {
            let (ts, sc) = sum_scaled(&read_col_nums(&rows, *col, 0)?, true)?;
            out.push(vec![cs, k.clone(), fmt_dec(&ts, sc)]);
            continue;
        }
        let vals = col_norm(&rows, *col, ro.trim, ro.num.contains(col))?;
        let v = match k.as_str() {
            "hash" => set_hash(&col_digests(&vals)),
            "ordhash" => ordered_hash(&col_digests(&vals)),
            "nonblank" => vals.iter().filter(|v| !strip(v).is_empty()).count().to_string(),
            "blank" => vals.iter().filter(|v| strip(v).is_empty()).count().to_string(),
            _ => vals.iter().filter(|v| !strip(v).is_empty()).collect::<HashSet<_>>().len().to_string(),
        };
        out.push(vec![cs, k.clone(), v]);
    }
    if let Some(tk) = tk {
        let ds = digests(table, ro.header, ro.trim, &ro.num, &None)?;
        let v = if tk == "hash" { set_hash(&ds) } else { ordered_hash(&ds) };
        out.push(vec!["0".to_string(), format!("table{}", tk), v]);
    }
    Ok(out)
}

/// (列番号, 種類)。列番号は先頭の 0 を除いた 10 進の文字列（桁数が大きくても数として比べる）
#[derive(Clone, PartialEq, Eq, Hash)]
struct TotKey {
    n: String,
    kind: String,
}

fn norm_num(s: &str) -> String {
    let t = s.trim_start_matches('0');
    if t.is_empty() {
        "0".to_string()
    } else {
        t.to_string()
    }
}

fn tot_cmp(a: &TotKey, b: &TotKey) -> std::cmp::Ordering {
    a.n.len().cmp(&b.n.len()).then_with(|| a.n.cmp(&b.n)).then_with(|| a.kind.cmp(&b.kind))
}

/// 移行の前後のコントロールトータルを突き合わせる
pub fn compare_totals(a: &[Vec<String>], b: &[Vec<String>]) -> Res<Vec<Vec<String>>> {
    compare_totals_body(a, b)
        .map_err(|e| e.look(crate::reconcile_totals::error_codes::LOOK_TOTAL_COMPARE_TOTALS, &[&a, &b]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn compare_totals_body(a: &[Vec<String>], b: &[Vec<String>]) -> Res<Vec<Vec<String>>> {
    for row in a.iter().chain(b.iter()) {
        if row.len() != 3 {
            return Err(shape_err("表の列の数が違います")); // 表の列の数が決まった形（列|種類|値）と違う
        }
    }
    for row in a.iter().chain(b.iter()) {
        if !is_dig(&row[0]) {
            return Err(invalid("不正な値です").with_code(ec::BAD_TOTAL_COLUMN));
        }
    }
    let mut da: HashMap<TotKey, &str> = HashMap::new();
    let mut db: HashMap<TotKey, &str> = HashMap::new();
    for row in a {
        da.insert(TotKey { n: norm_num(&row[0]), kind: row[1].clone() }, &row[2]);
    }
    for row in b {
        db.insert(TotKey { n: norm_num(&row[0]), kind: row[1].clone() }, &row[2]);
    }
    let mut keys: Vec<TotKey> = da.keys().cloned().collect();
    for k in db.keys() {
        if !da.contains_key(k) {
            keys.push(k.clone());
        }
    }
    keys.sort_by(tot_cmp);
    let mut out = Vec::new();
    for k in &keys {
        match (da.get(k), db.get(k)) {
            (Some(x), Some(y)) => {
                let mut same = x == y;
                if !same && k.kind == "sum" {
                    same = match (read_number(x, 0), read_number(y, 0)) {
                        (Ok(p), Ok(q)) => crate::migrate::dec_cmp(&p, &q) == 0,
                        _ => false,
                    };
                }
                out.push(vec![k.n.clone(), k.kind.clone(), x.to_string(), y.to_string(), (if same { "OK" } else { "NG" }).to_string()]);
            }
            (Some(x), None) => out.push(vec![k.n.clone(), k.kind.clone(), x.to_string(), String::new(), "前のみ".to_string()]),
            // キーは両方の表のどちらかにある。前に無ければ後にある
            (None, y) => out.push(vec![k.n.clone(), k.kind.clone(), String::new(), y.unwrap_or(&"").to_string(), "後のみ".to_string()]),
        }
    }
    Ok(out)
}

struct RowHash {
    n: usize,
    hex: String,
}

/// 移行の前後で、相手のない行を特定する
pub fn unmatched_rows(before: &[Vec<String>], after: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    unmatched_rows_body(before, after, options)
        .map_err(|e| e.look(crate::reconcile_totals::error_codes::LOOK_TOTAL_UNMATCHED_ROWS, &[&before, &after, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn unmatched_rows_body(before: &[Vec<String>], after: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let o = parse_opts(options, &["header", "trim", "num", "cols", "cols_b"], &[])?;
    let h = opt_int(&o, "header", 0, 1, Some(0))? == 1;
    let t = opt_int(&o, "trim", 0, 1, Some(0))? == 1;
    let num = opt_cols(&o, "num", MAX_COLS as usize)?.unwrap_or_default();
    let ca = opt_cols(&o, "cols", MAX_COLS as usize)?;
    let mut cb = opt_cols(&o, "cols_b", MAX_COLS as usize)?;
    if cb.is_none() {
        cb = ca.clone();
    }
    let digs = |table: &[Vec<String>], cols: &Option<Vec<i64>>| -> Res<Vec<RowHash>> {
        let w = width(table);
        let mut out = Vec::new();
        for row in data_rows(table, h)? {
            let d = row_digest(&row_cells(row.row, cols, w, t, &num, row.n)?);
            out.push(RowHash { n: row.n, hex: hex(&d)[..32].to_string() });
        }
        Ok(out)
    };
    let (da, db) = (digs(before, &ca)?, digs(after, &cb)?);
    let key = |x: &RowHash| (x.hex.clone(), x.n);
    let mut sa: Vec<&RowHash> = da.iter().collect();
    let mut sb: Vec<&RowHash> = db.iter().collect();
    sa.sort_by_key(|x| key(x));
    sb.sort_by_key(|x| key(x));
    let (mut i, mut j) = (0, 0);
    let (mut ua, mut ub): (Vec<&RowHash>, Vec<&RowHash>) = (Vec::new(), Vec::new());
    while i < sa.len() && j < sb.len() {
        match sa[i].hex.cmp(&sb[j].hex) {
            std::cmp::Ordering::Equal => {
                i += 1;
                j += 1;
            }
            std::cmp::Ordering::Less => {
                ua.push(sa[i]);
                i += 1;
            }
            std::cmp::Ordering::Greater => {
                ub.push(sb[j]);
                j += 1;
            }
        }
    }
    ua.extend_from_slice(&sa[i..]);
    ub.extend_from_slice(&sb[j..]);
    ua.sort_by(|x, y| x.n.cmp(&y.n).then_with(|| x.hex.cmp(&y.hex)));
    ub.sort_by(|x, y| x.n.cmp(&y.n).then_with(|| x.hex.cmp(&y.hex)));
    let mut out = Vec::new();
    for x in ua {
        out.push(vec!["前".to_string(), x.n.to_string(), x.hex.clone()]);
    }
    for x in ub {
        out.push(vec!["後".to_string(), x.n.to_string(), x.hex.clone()]);
    }
    Ok(out)
}

/// 行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る）
pub fn block_hashes(table: &[Vec<String>], size: i64, options: &str) -> Res<Vec<Vec<String>>> {
    block_hashes_body(table, size, options)
        .map_err(|e| e.look(crate::reconcile_totals::error_codes::LOOK_TOTAL_BLOCK_HASHES, &[&table, &size, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn block_hashes_body(table: &[Vec<String>], size: i64, options: &str) -> Res<Vec<Vec<String>>> {
    if size < 1 {
        return Err(invalid("不正な値です").with_code(ec::BAD_BLOCK_SIZE));
    }
    if size > MAX_LEN * 10 {
        return Err(range().with_code(ec::BLOCK_SIZE_TOO_LARGE));
    }
    let ro = row_opts(options, &ROW_ALLOWED)?;
    let rows = data_rows(table, ro.header)?;
    let w = width(table);
    let size = size as usize;
    let mut out = Vec::new();
    let mut s = 0;
    while s < rows.len() {
        let e = (s + size).min(rows.len());
        let blk = &rows[s..e];
        let mut ds = Vec::with_capacity(blk.len());
        for row in blk {
            ds.push(row_digest(&row_cells(row.row, &ro.cols, w, ro.trim, &ro.num, row.n)?));
        }
        out.push(vec![blk[0].n.to_string(), blk[blk.len() - 1].n.to_string(), ordered_hash(&ds)]);
        s += size;
    }
    Ok(out)
}

