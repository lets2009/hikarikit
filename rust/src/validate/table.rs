//! 表の検査（`validate.table.*`）。

use crate::com_error_detail::Look;
use super::reason;
use crate::validate::error_codes as ec;
use super::rule::{prep_rules, rule_def};
use crate::bizcore::{invalid, invalid_w, range, shape_err, Big, Res};
use crate::dates_text;
use crate::migrate::{
    atoi, cell, check_table, data_rows, dec_cmp, fmt_dec, fold_key, is_blank, is_dig, opt_int, parse_opts, read_number, strip,
    sum_scaled, Dec, MAX_COLS,
};
use std::collections::{BTreeMap, HashMap, HashSet};

fn opts_check(options: &str) -> Res<(bool, bool, bool, bool, i64)> {
    let o = parse_opts(options, &["header", "trim", "nulls", "all", "max_errors"], &[])?;
    Ok((
        opt_int(&o, "header", 0, 1, Some(0))? == 1,
        opt_int(&o, "trim", 0, 1, Some(0))? == 1,
        opt_int(&o, "nulls", 0, 1, Some(0))? == 1,
        opt_int(&o, "all", 0, 1, Some(0))? == 1,
        opt_int(&o, "max_errors", 1, 10_000_000, Some(1_000_000))?,
    ))
}

fn col_ok(x: &str) -> bool {
    is_dig(x) && x.len() <= 4 && !x.starts_with('0') && atoi(x) <= MAX_COLS
}

fn key_cols(cols: &[String]) -> Res<Vec<i64>> {
    if cols.is_empty() || cols.len() > 20 {
        return Err(invalid("不正な値です").with_code(ec::BAD_KEY_COLUMNS));
    }
    let mut out: Vec<i64> = Vec::new();
    for c in cols {
        if !col_ok(c) {
            return Err(invalid("不正な値です").with_code(ec::BAD_KEY_COLUMNS));
        }
        let n = atoi(c);
        if out.contains(&n) {
            return Err(invalid("不正な値です").with_code(ec::BAD_KEY_COLUMNS));
        }
        out.push(n);
    }
    Ok(out)
}

/// 文字列の組を 1 つの文字列にする（長さつきなので衝突しない）
fn tup_key(xs: &[String]) -> String {
    let mut b = String::new();
    for x in xs {
        b.push_str(&format!("{}:{}", x.len(), x));
    }
    b
}

fn all_blank(xs: &[String]) -> bool {
    xs.iter().all(|x| strip(x).is_empty())
}

fn join_ints(xs: &[i64], sep: &str) -> String {
    xs.iter().map(|x| x.to_string()).collect::<Vec<_>>().join(sep)
}

// ---- 行の間の検査

const ROW_KINDS: [&str; 8] = ["le", "lt", "eq", "ne", "sumeq", "prodeq", "reqif", "reqany"];

struct RowRule {
    kind: String,
    cols: Vec<i64>,
    extra: String,
}

fn prep_row_rules(rr: &[Vec<String>]) -> Res<Vec<RowRule>> {
    if rr.len() > 10000 {
        return Err(range().with_code(ec::TOO_MANY_RULES));
    }
    let mut out = Vec::new();
    for (idx, r) in rr.iter().enumerate() {
        let w = format!("rules:{}", idx + 1);
        let bad = || invalid_w(&w, "").with_code(ec::BAD_RULE_ROW);
        let col = |x: &str| -> Res<i64> {
            if !col_ok(x) {
                return Err(bad());
            }
            Ok(atoi(x))
        };
        if r.is_empty() || !ROW_KINDS.contains(&r[0].as_str()) {
            return Err(bad());
        }
        let k = r[0].clone();
        match k.as_str() {
            "le" | "lt" | "eq" | "ne" => {
                if (r.len() != 3 && r.len() != 4) || (r.len() == 4 && r[3] != "n" && r[3] != "d" && r[3] != "s") {
                    return Err(bad());
                }
                let extra = if r.len() == 4 { r[3].clone() } else { "n".to_string() };
                out.push(RowRule { kind: k, cols: vec![col(&r[1])?, col(&r[2])?], extra });
            }
            "sumeq" => {
                if r.len() < 3 {
                    return Err(bad());
                }
                let cs = r[1..].iter().map(|x| col(x)).collect::<Res<Vec<_>>>()?;
                out.push(RowRule { kind: k, cols: cs, extra: String::new() });
            }
            "prodeq" => {
                if r.len() != 4 {
                    return Err(bad());
                }
                let cs = r[1..].iter().map(|x| col(x)).collect::<Res<Vec<_>>>()?;
                out.push(RowRule { kind: k, cols: cs, extra: String::new() });
            }
            "reqif" => {
                if r.len() != 4 {
                    return Err(bad());
                }
                out.push(RowRule { kind: k, cols: vec![col(&r[1])?, col(&r[3])?], extra: r[2].clone() });
            }
            _ => {
                if r.len() < 3 {
                    return Err(bad());
                }
                let cs = r[1..].iter().map(|x| col(x)).collect::<Res<Vec<_>>>()?;
                out.push(RowRule { kind: k, cols: cs, extra: String::new() });
            }
        }
    }
    Ok(out)
}

/// 比べるための値（数・日付・文字列のどれか）
struct CmpVal {
    d: Option<Dec>,
    s: String,
}

fn read_cmp(v: &str, t: &str) -> Option<CmpVal> {
    match t {
        "n" => read_number(v, 0).ok().map(|d| CmpVal { d: Some(d), s: String::new() }),
        "d" => dates_text::parse_date(strip(v)).ok().map(|d| CmpVal { d: None, s: d.to_string() }),
        _ => Some(CmpVal { d: None, s: v.to_string() }),
    }
}

fn cmp_vals(a: &CmpVal, b: &CmpVal) -> i32 {
    // d があるのは数の比べ（t == "n"）のときだけ
    if let (Some(x), Some(y)) = (&a.d, &b.d) {
        return dec_cmp(x, y);
    }
    match a.s.cmp(&b.s) {
        std::cmp::Ordering::Greater => 1,
        std::cmp::Ordering::Less => -1,
        std::cmp::Ordering::Equal => 0,
    }
}

/// 表を検査の定義で検査して、誤りの一覧（行・列・理由の番号と日本語・値）を返す
pub fn check(table: &[Vec<String>], rs: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    check_body(table, rs, options)
        .map_err(|e| e.look(crate::validate::error_codes::LOOK_TABLE_CHECK, &[&table, &rs, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn check_body(table: &[Vec<String>], rs: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let (header, trim, nulls, allf, maxe) = opts_check(options)?;
    let cols = prep_rules(rs)?;
    check_table(table)?;
    let mut out: Vec<Vec<String>> = Vec::new();
    for (idx, row) in table.iter().enumerate() {
        let ri = idx + 1;
        if header && ri == 1 {
            continue;
        }
        for (&col, rules) in &cols {
            let raw = cell(row, col);
            let v = if trim { strip(raw) } else { raw };
            let blank = if nulls { is_blank(v) } else { strip(v).is_empty() };
            for rp in rules {
                let rd = rule_def(&rp.kind).ok_or_else(|| invalid("不正な値です").with_code(ec::UNKNOWN_RULE))?;
                let code = rd.code;
                let bad = if rp.kind == "required" {
                    blank
                } else if blank {
                    continue;
                } else {
                    // f が無いのは required だけで、上で処理済み
                    rd.f.map_or(true, |f| !f(v, &rp.p).unwrap_or(false))
                };
                if bad {
                    out.push(vec![ri.to_string(), col.to_string(), code.to_string(), reason(code).to_string(), raw.to_string()]);
                    if out.len() as i64 >= maxe {
                        return Ok(out);
                    }
                    if !allf {
                        break;
                    }
                    if rp.kind == "required" {
                        break;
                    }
                }
            }
        }
    }
    Ok(out)
}

fn norm_num(s: &str) -> String {
    let t = s.trim_start_matches('0');
    if t.is_empty() {
        "0".to_string()
    } else {
        t.to_string()
    }
}

/// 誤りの一覧を理由ごとに数える
pub fn summary(errors: &[Vec<String>]) -> Res<Vec<Vec<String>>> {
    summary_body(errors).map_err(|e| e.look(crate::validate::error_codes::LOOK_TABLE_SUMMARY, &[&errors]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn summary_body(errors: &[Vec<String>]) -> Res<Vec<Vec<String>>> {
    if errors.iter().any(|r| r.len() != 5) {
        return Err(shape_err("表の列の数が違います")); // 誤りの一覧は 行|列|番号|理由|値 の 5 列
    }
    let mut cnt: HashMap<String, i64> = HashMap::new();
    for row in errors {
        if !is_dig(&row[2]) {
            return Err(invalid("不正な値です").with_code(ec::BAD_ERROR_LIST));
        }
        *cnt.entry(norm_num(&row[2])).or_insert(0) += 1;
    }
    let mut keys: Vec<&String> = cnt.keys().collect();
    keys.sort_by(|a, b| a.len().cmp(&b.len()).then_with(|| a.cmp(b)));
    Ok(keys
        .iter()
        .map(|k| {
            let name = if k.len() <= 9 { reason(atoi(k)) } else { "" };
            vec![k.to_string(), name.to_string(), cnt[*k].to_string()]
        })
        .collect())
}

/// キーの重複を見つける
pub fn find_duplicates(table: &[Vec<String>], keys: &[String], options: &str) -> Res<Vec<Vec<String>>> {
    find_duplicates_body(table, keys, options)
        .map_err(|e| e.look(crate::validate::error_codes::LOOK_TABLE_FIND_DUPLICATES, &[&table, &keys, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn find_duplicates_body(table: &[Vec<String>], keys: &[String], options: &str) -> Res<Vec<Vec<String>>> {
    let o = parse_opts(options, &["header", "fold", "skip_blank"], &[])?;
    let header = opt_int(&o, "header", 0, 1, Some(0))? == 1;
    let fold = opt_int(&o, "fold", 0, 7, Some(0))?;
    let skip = opt_int(&o, "skip_blank", 0, 1, Some(0))? == 1;
    let kc = key_cols(keys)?;
    let mut seen: HashMap<String, usize> = HashMap::new();
    let mut out = Vec::new();
    for row in data_rows(table, header)? {
        let cs: Vec<String> = kc.iter().map(|&c| cell(row.row, c).to_string()).collect();
        if skip && all_blank(&cs) {
            continue;
        }
        let fk: Vec<String> = cs.iter().map(|x| fold_key(x, fold)).collect();
        let k = tup_key(&fk);
        match seen.get(&k) {
            Some(first) => {
                let mut r = vec![row.n.to_string(), first.to_string()];
                r.extend(cs);
                out.push(r);
            }
            None => {
                seen.insert(k, row.n);
            }
        }
    }
    Ok(out)
}

/// コードが別の表にあるか調べる（参照の検査）
pub fn check_ref(table: &[Vec<String>], cols: &[String], rf: &[Vec<String>], refcols: &[String], options: &str) -> Res<Vec<Vec<String>>> {
    check_ref_body(table, cols, rf, refcols, options)
        .map_err(|e| e.look(crate::validate::error_codes::LOOK_TABLE_CHECK_REF, &[&table, &cols, &rf, &refcols, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn check_ref_body(table: &[Vec<String>], cols: &[String], rf: &[Vec<String>], refcols: &[String], options: &str) -> Res<Vec<Vec<String>>> {
    let o = parse_opts(options, &["header", "ref_header", "fold", "skip_blank"], &[])?;
    let header = opt_int(&o, "header", 0, 1, Some(0))? == 1;
    let rheader = opt_int(&o, "ref_header", 0, 1, Some(0))? == 1;
    let fold = opt_int(&o, "fold", 0, 7, Some(0))?;
    let skip = opt_int(&o, "skip_blank", 0, 1, Some(1))? == 1;
    let kc = key_cols(cols)?;
    let rc = key_cols(refcols)?;
    if kc.len() != rc.len() {
        return Err(invalid("不正な値です").with_code(ec::KEY_COLUMN_COUNT_MISMATCH));
    }
    let mut keys: HashSet<String> = HashSet::new();
    for row in data_rows(rf, rheader)? {
        let fk: Vec<String> = rc.iter().map(|&c| fold_key(cell(row.row, c), fold)).collect();
        keys.insert(tup_key(&fk));
    }
    let mut out = Vec::new();
    for row in data_rows(table, header)? {
        let cs: Vec<String> = kc.iter().map(|&c| cell(row.row, c).to_string()).collect();
        if skip && all_blank(&cs) {
            continue;
        }
        let fk: Vec<String> = cs.iter().map(|x| fold_key(x, fold)).collect();
        if !keys.contains(&tup_key(&fk)) {
            out.push(vec![row.n.to_string(), join_ints(&kc, "+"), "191".to_string(), reason(191).to_string(), cs.join(",")]);
        }
    }
    Ok(out)
}

/// 行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など）
pub fn check_rows(table: &[Vec<String>], rr: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    check_rows_body(table, rr, options)
        .map_err(|e| e.look(crate::validate::error_codes::LOOK_TABLE_CHECK_ROWS, &[&table, &rr, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn check_rows_body(table: &[Vec<String>], rr: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let o = parse_opts(options, &["header", "trim"], &[])?;
    let header = opt_int(&o, "header", 0, 1, Some(0))? == 1;
    let trim = opt_int(&o, "trim", 0, 1, Some(0))? == 1;
    let rrules = prep_row_rules(rr)?;
    let mut out: Vec<Vec<String>> = Vec::new();
    for row in data_rows(table, header)? {
        for rl in &rrules {
            let vals: Vec<String> = rl
                .cols
                .iter()
                .map(|&c| {
                    let v = cell(row.row, c);
                    if trim { strip(v).to_string() } else { v.to_string() }
                })
                .collect();
            let mut emit = |code: i64| {
                out.push(vec![row.n.to_string(), join_ints(&rl.cols, "+"), code.to_string(), reason(code).to_string(), vals.join(",")]);
            };
            match rl.kind.as_str() {
                "le" | "lt" | "eq" | "ne" => {
                    let (a, b) = (&vals[0], &vals[1]);
                    if strip(a).is_empty() || strip(b).is_empty() {
                        continue;
                    }
                    let (x, y) = (read_cmp(a, &rl.extra), read_cmp(b, &rl.extra));
                    let (x, y) = match (x, y) {
                        (Some(x), Some(y)) => (x, y),
                        _ => {
                            emit(185);
                            continue;
                        }
                    };
                    let c = cmp_vals(&x, &y);
                    let (bad, code) = match rl.kind.as_str() {
                        "le" => (c > 0, 181),
                        "lt" => (c >= 0, 182),
                        "eq" => (c != 0, 183),
                        _ => (c == 0, 184),
                    };
                    if bad {
                        emit(code);
                    }
                }
                "sumeq" => {
                    if strip(&vals[0]).is_empty() {
                        continue;
                    }
                    let parsed: Res<(Dec, Vec<Dec>)> = (|| {
                        let tot = read_number(&vals[0], 0)?;
                        let mut parts = Vec::new();
                        for v in &vals[1..] {
                            if !strip(v).is_empty() {
                                parts.push(read_number(v, 0)?);
                            }
                        }
                        Ok((tot, parts))
                    })();
                    let (tot, mut parts) = match parsed {
                        Ok(t) => t,
                        Err(_) => {
                            emit(185);
                            continue;
                        }
                    };
                    parts.push(Dec { v: Big::zero(), s: 0 });
                    let (s, sc) = sum_scaled(&parts, false)?;
                    if dec_cmp(&tot, &Dec { v: s, s: sc }) != 0 {
                        emit(186);
                    }
                }
                "prodeq" => {
                    if vals.iter().any(|v| strip(v).is_empty()) {
                        continue;
                    }
                    let parsed: Res<(Dec, Dec, Dec)> =
                        (|| Ok((read_number(&vals[0], 0)?, read_number(&vals[1], 0)?, read_number(&vals[2], 0)?)))();
                    let (tot, a, b) = match parsed {
                        Ok(t) => t,
                        Err(_) => {
                            emit(185);
                            continue;
                        }
                    };
                    if dec_cmp(&tot, &Dec { v: a.v.mul(&b.v), s: a.s + b.s }) != 0 {
                        emit(187);
                    }
                }
                "reqif" => {
                    if vals[0] == rl.extra && strip(&vals[1]).is_empty() {
                        emit(188);
                    }
                }
                _ => {
                    if all_blank(&vals) {
                        emit(189);
                    }
                }
            }
        }
    }
    Ok(out)
}

/// 合計が明細の和と合うか調べる
pub fn check_sum(detail: &[Vec<String>], totals: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    check_sum_body(detail, totals, spec)
        .map_err(|e| e.look(crate::validate::error_codes::LOOK_TABLE_CHECK_SUM, &[&detail, &totals, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn check_sum_body(detail: &[Vec<String>], totals: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    let o = parse_opts(
        spec,
        &["key", "value", "tkey", "tvalue", "header", "total_header", "trim"],
        &["key", "value", "tkey", "tvalue"],
    )?;
    let mut cs = Vec::new();
    for name in ["key", "value", "tkey", "tvalue"] {
        let v = o.get(name).unwrap_or("");
        if !col_ok(v) {
            return Err(invalid_w(name, "").with_code(ec::BAD_SUM_COLUMN));
        }
        cs.push(atoi(v));
    }
    let (kcol, vcol, tkcol, tvcol) = (cs[0], cs[1], cs[2], cs[3]);
    let h = opt_int(&o, "header", 0, 1, Some(0))? == 1;
    let th = opt_int(&o, "total_header", 0, 1, Some(0))? == 1;
    let trim = opt_int(&o, "trim", 0, 1, Some(0))? == 1;
    let key = |row: &[String], c: i64| -> String {
        let v = cell(row, c);
        if trim {
            strip(v).to_string()
        } else {
            v.to_string()
        }
    };
    let mut sums: BTreeMap<String, Vec<Dec>> = BTreeMap::new();
    let mut bad_rows: Vec<usize> = Vec::new();
    let detail_rows = data_rows(detail, h)?;
    for row in &detail_rows {
        let k = key(row.row, kcol);
        let v = cell(row.row, vcol);
        let entry = sums.entry(k).or_default();
        if strip(v).is_empty() {
            continue;
        }
        match read_number(v, 0) {
            Ok(d) => entry.push(d),
            Err(_) => bad_rows.push(row.n),
        }
    }
    let mut out203: Vec<Vec<String>> = Vec::new();
    for ri in &bad_rows {
        out203.push(vec![ri.to_string(), vcol.to_string(), "203".to_string(), reason(203).to_string(), cell(&detail[ri - 1], vcol).to_string()]);
    }
    let mut tkeys: HashSet<String> = HashSet::new();
    let (mut e201, mut t203): (Vec<Vec<String>>, Vec<Vec<String>>) = (Vec::new(), Vec::new());
    for row in data_rows(totals, th)? {
        let k = key(row.row, tkcol);
        tkeys.insert(k.clone());
        let tv = cell(row.row, tvcol);
        if strip(tv).is_empty() {
            continue;
        }
        let t = match read_number(tv, 0) {
            Ok(t) => t,
            Err(_) => {
                t203.push(vec![row.n.to_string(), tvcol.to_string(), "203".to_string(), reason(203).to_string(), tv.to_string()]);
                continue;
            }
        };
        let mut parts: Vec<Dec> = sums.get(&k).cloned().unwrap_or_default();
        parts.push(Dec { v: Big::zero(), s: 0 });
        let (s, sc) = sum_scaled(&parts, false)?;
        if dec_cmp(&t, &Dec { v: s.clone(), s: sc }) != 0 {
            e201.push(vec![
                row.n.to_string(),
                tvcol.to_string(),
                "201".to_string(),
                reason(201).to_string(),
                format!("{}/{}", tv, fmt_dec(&s, sc)),
            ]);
        }
    }
    let mut e202: Vec<Vec<String>> = Vec::new();
    for row in &detail_rows {
        if !tkeys.contains(&key(row.row, kcol)) {
            e202.push(vec![row.n.to_string(), kcol.to_string(), "202".to_string(), reason(202).to_string(), cell(row.row, kcol).to_string()]);
        }
    }
    let mut res = e201;
    res.extend(e202);
    res.extend(out203);
    res.extend(t203);
    Ok(res)
}
