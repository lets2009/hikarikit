//! 突合モジュール（第 1 段）：2 つの表を突き合わせる（[`reconcile`]）、結果を数える（[`summary`]）、
//! 合算が合う組み合わせを探す（[`find`]）。仕様は `説明書_突合モジュール.md`。
//! 名寄せモジュール（`hikarikit::nayose`）に依存する。浮動小数点は使わない。

pub mod error_codes;
use crate::com_error_detail::Look;
use crate::tsugo::error_codes as ec;
use crate::nayose;
use std::collections::HashMap;
use std::fmt;

/// 突合モジュールのエラー（spec の書き方が不正・列が範囲外・金額が範囲外）。正解表の `!INVALID` に当たる。
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TsugoError {
    message: String,
    code: Option<&'static str>,
}

impl TsugoError {
    /// エラーを作る
    pub fn new(message: impl Into<String>) -> Self {
        TsugoError {
            message: message.into(),
            code: None,
        }
    }

    /// 説明文
    pub fn message(&self) -> &str {
        &self.message
    }

    /// エラー番号（`HK-…`。番号の無い作り方では None）。文面の先頭にも `[番号] ` が付く
    pub fn error_code(&self) -> Option<&'static str> {
        self.code
    }

    /// 別のエラーの文面（番号つき）を引き継ぐときに、その番号を持たせる（文面は変えない）
    #[allow(dead_code)]
    pub(crate) fn inherit(mut self, code: Option<&'static str>) -> Self {
        self.code = code;
        self
    }

    /// エラー番号を付ける（文面の先頭に `[番号] ` を足す）
    pub fn with_code(mut self, code: &'static str) -> Self {
        if self.code.is_none() {
            self.message = format!("[{}] {}", code, self.message);
        }
        self.code = Some(code);
        self
    }
}

crate::com_error_detail::impl_look!(TsugoError);

impl fmt::Display for TsugoError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}", self.message)
    }
}

impl std::error::Error for TsugoError {}

fn bad<T>(code: &'static str, msg: &str) -> Result<T, TsugoError> {
    Err(TsugoError::new(msg).with_code(code))
}

/// 状態: キーも項目も一致
pub const MATCH: &str = "MATCH";
/// 状態: キーは合うが項目が違う
pub const DIFF: &str = "DIFF";
/// 状態: 左にだけある
pub const LEFT: &str = "LEFT";
/// 状態: 右にだけある
pub const RIGHT: &str = "RIGHT";
/// 状態: 読めない項目・空のキー
pub const BAD: &str = "BAD";

const STATUSES: [&str; 5] = [MATCH, DIFF, LEFT, RIGHT, BAD];
const AMOUNT_MAX: i64 = 1_000_000_000_000_000;

/// 突合の結果の 1 行。`left`・`right` は件番号（1 始まり。無い側は 0）、`columns` は違った項目の番号を `,` でつないだもの。
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MatchRow {
    /// 状態（MATCH・DIFF・LEFT・RIGHT・BAD）
    pub status: String,
    /// 左の件番号
    pub left: usize,
    /// 右の件番号
    pub right: usize,
    /// 違った列
    pub columns: String,
}

impl MatchRow {
    /// 行を作る
    pub fn new(status: &str, left: usize, right: usize, columns: &str) -> Self {
        MatchRow { status: status.to_string(), left, right, columns: columns.to_string() }
    }

    /// 結果の表の 1 行（状態・左の件番号・右の件番号・違った列）
    pub fn to_list(&self) -> Vec<String> {
        vec![self.status.clone(), self.left.to_string(), self.right.to_string(), self.columns.clone()]
    }
}

#[derive(Clone, Copy, PartialEq)]
enum Kind {
    Text,
    Amount,
    Date,
    Number,
}

struct Cmp {
    l: usize,
    r: usize,
    kind: Kind,
    tol: i64,
}

struct Spec {
    keys: Vec<(usize, usize)>,
    cmps: Vec<Cmp>,
    norm: i32,
    best: bool,
}

fn all_digits(s: &str) -> bool {
    !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit())
}

/// 先頭に 0 を付けない・max_len 桁までの正の整数
fn pos_int(s: &str, max_len: usize) -> Option<usize> {
    if !all_digits(s) || s.len() > max_len || s.starts_with('0') {
        return None;
    }
    s.parse().ok()
}

/// 0 か、先頭に 0 を付けない・max_len 桁までの整数
fn zero_or_pos(s: &str, max_len: usize) -> Option<i64> {
    if s == "0" {
        return Some(0);
    }
    if !all_digits(s) || s.len() > max_len || s.starts_with('0') {
        return None;
    }
    s.parse().ok()
}

fn cols_pair(a: &str, b: &str, code: &'static str) -> Result<(usize, usize), TsugoError> {
    match (pos_int(a, 9), pos_int(b, 9)) {
        (Some(x), Some(y)) => Ok((x, y)),
        _ => bad(code, "列の組が不正です"),
    }
}

fn parse_spec(spec: &str) -> Result<Spec, TsugoError> {
    let mut seen: HashMap<&str, &str> = HashMap::new();
    for part in spec.split(';') {
        let i = match part.find('=') {
            Some(i) => i,
            None => return bad(ec::SPEC_SYNTAX, "spec は 名前=値 を ; でつなぐ"),
        };
        let (name, value) = (&part[..i], &part[i + 1..]);
        if !matches!(name, "key" | "cmp" | "norm" | "match") || seen.contains_key(name) {
            return bad(ec::BAD_SPEC_NAME, "spec の名前が不正です");
        }
        seen.insert(name, value);
    }
    let key = match seen.get("key") {
        Some(k) => *k,
        None => return bad(ec::MISSING_KEY, "spec に key がありません"),
    };
    let mut keys = Vec::new();
    for x in key.split(',') {
        let f: Vec<&str> = x.split(':').collect();
        if f.len() != 2 {
            return bad(ec::BAD_KEY, "key の列の組が不正です");
        }
        keys.push(cols_pair(f[0], f[1], ec::BAD_KEY)?);
    }
    let mut cmps = Vec::new();
    if let Some(c) = seen.get("cmp") {
        for x in c.split(',') {
            let f: Vec<&str> = x.split(':').collect();
            if f.len() != 4 {
                return bad(ec::BAD_CMP, "cmp の項目が不正です");
            }
            let kind = match f[2] {
                "text" => Kind::Text,
                "amount" => Kind::Amount,
                "date" => Kind::Date,
                "number" => Kind::Number,
                _ => return bad(ec::BAD_CMP, "cmp の種類が不正です"),
            };
            let tol = match zero_or_pos(f[3], 18) {
                Some(t) => t,
                None => return bad(ec::BAD_CMP, "cmp の許容が不正です"),
            };
            let (l, r) = cols_pair(f[0], f[1], ec::BAD_CMP)?;
            if matches!(kind, Kind::Text | Kind::Number) && tol != 0 {
                return bad(ec::BAD_CMP, "text・number の許容は 0");
            }
            cmps.push(Cmp { l, r, kind, tol });
        }
    }
    let mut norm = 0;
    if let Some(n) = seen.get("norm") {
        match zero_or_pos(n, 3) {
            Some(v) if v <= 255 => norm = v as i32,
            _ => return bad(ec::BAD_NORM, "norm は 0〜255"),
        }
    }
    let best = match seen.get("match").copied().unwrap_or("order") {
        "order" => false,
        "best" => true,
        _ => return bad(ec::BAD_MATCH_MODE, "match は order か best"),
    };
    Ok(Spec { keys, cmps, norm, best })
}

fn read_int(s: &str) -> Option<i64> {
    let d = s.strip_prefix('-').unwrap_or(s);
    if !all_digits(d) || d.len() > 18 {
        return None;
    }
    s.parse().ok()
}

fn days_from_civil(y: i64, m: i64, d: i64) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = y.div_euclid(400);
    let yoe = y - era * 400;
    let mp = if m > 2 { m - 3 } else { m + 9 };
    let doy = (153 * mp + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146097 + doe - 719468
}

fn read_date(s: &str) -> Option<i64> {
    let b = s.as_bytes();
    if b.len() != 10 || b[4] != b'-' || b[7] != b'-' {
        return None;
    }
    let (ys, ms, ds) = (&s[0..4], &s[5..7], &s[8..10]);
    if !all_digits(ys) || !all_digits(ms) || !all_digits(ds) {
        return None;
    }
    let (y, m, d): (i64, i64, i64) = (ys.parse().ok()?, ms.parse().ok()?, ds.parse().ok()?);
    if y < 1 || !(1..=12).contains(&m) {
        return None;
    }
    let leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
    let dim = [31, if leap { 29 } else { 28 }, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][(m - 1) as usize];
    if !(1..=dim).contains(&d) {
        return None;
    }
    Some(days_from_civil(y, m, d))
}

fn cell(row: &[String], c: usize) -> &str {
    if c <= row.len() {
        &row[c - 1]
    } else {
        ""
    }
}

fn nz(s: &str, norm: i32) -> String {
    if norm != 0 {
        // norm は 0〜255 に確認済みなので失敗しない
        nayose::normalize_text(s, norm).unwrap_or_default()
    } else {
        s.to_string()
    }
}

/// 1 組の評価: (状態, 違った項目の番号, 違う数)
fn evaluate(spec: &Spec, lrow: &[String], rrow: &[String]) -> (&'static str, String, usize) {
    let mut bad_cols: Vec<usize> = Vec::new();
    let mut diff: Vec<usize> = Vec::new();
    for (n, c) in spec.cmps.iter().enumerate() {
        let n = n + 1;
        let (a, b) = (cell(lrow, c.l), cell(rrow, c.r));
        let (x, y) = match c.kind {
            Kind::Text => {
                if nz(a, spec.norm) != nz(b, spec.norm) {
                    diff.push(n);
                }
                continue;
            }
            Kind::Date => (read_date(a), read_date(b)),
            _ => (read_int(a), read_int(b)),
        };
        match (x, y) {
            (Some(x), Some(y)) => {
                if (x - y).abs() > c.tol {
                    diff.push(n);
                }
            }
            _ => bad_cols.push(n),
        }
    }
    let join = |v: &[usize]| v.iter().map(|c| c.to_string()).collect::<Vec<_>>().join(",");
    if !bad_cols.is_empty() {
        return (BAD, join(&bad_cols), bad_cols.len() + diff.len());
    }
    if !diff.is_empty() {
        return (DIFF, join(&diff), diff.len());
    }
    (MATCH, String::new(), 0)
}

/// `left`・`right`（文字列の表）を `spec` に従って突き合わせ、結果の行を返す。
pub fn reconcile(left: &[Vec<String>], right: &[Vec<String>], spec: &str) -> Result<Vec<MatchRow>, TsugoError> {
    reconcile_body(left, right, spec)
        .map_err(|e| e.look(crate::tsugo::error_codes::LOOK_MATCH_RECONCILE, &[&left, &right, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn reconcile_body(left: &[Vec<String>], right: &[Vec<String>], spec: &str) -> Result<Vec<MatchRow>, TsugoError> {
    let sp = parse_spec(spec)?;
    for (tbl, side) in [(left, 0), (right, 1)] {
        if let Some(width) = tbl.iter().map(|r| r.len()).max() {
            let pick = |p: &(usize, usize)| if side == 0 { p.0 } else { p.1 };
            let over = sp.keys.iter().map(pick).any(|c| c > width)
                || sp.cmps.iter().any(|c| (if side == 0 { c.l } else { c.r }) > width);
            if over {
                return bad(ec::COLUMN_BEYOND_WIDTH, "列の番号が表の幅を超えています");
            }
        }
    }
    let keyof = |row: &[String], side: usize| -> Option<Vec<String>> {
        let v: Vec<String> = sp
            .keys
            .iter()
            .map(|k| nz(cell(row, if side == 0 { k.0 } else { k.1 }), sp.norm))
            .collect();
        if v.iter().any(|x| x.is_empty()) {
            None
        } else {
            Some(v)
        }
    };
    let lkeys: Vec<Option<Vec<String>>> = left.iter().map(|r| keyof(r, 0)).collect();
    let rkeys: Vec<Option<Vec<String>>> = right.iter().map(|r| keyof(r, 1)).collect();
    let mut lby: HashMap<&Vec<String>, Vec<usize>> = HashMap::new();
    let mut rby: HashMap<&Vec<String>, Vec<usize>> = HashMap::new();
    for (i, k) in lkeys.iter().enumerate() {
        if let Some(k) = k {
            lby.entry(k).or_default().push(i + 1);
        }
    }
    for (j, k) in rkeys.iter().enumerate() {
        if let Some(k) = k {
            rby.entry(k).or_default().push(j + 1);
        }
    }
    // 左の件番号 → (右の件番号, 状態, 違った列)
    let mut pairs: HashMap<usize, (usize, &'static str, String)> = HashMap::new();
    let mut used_right = vec![false; right.len() + 1];
    for (k, ls) in &lby {
        let rs = match rby.get(k) {
            Some(rs) => rs,
            None => continue,
        };
        let mut chosen: Vec<(usize, usize, &'static str, String)> = Vec::new();
        if !sp.best {
            for t in 0..ls.len().min(rs.len()) {
                let (st, cols, _) = evaluate(&sp, &left[ls[t] - 1], &right[rs[t] - 1]);
                chosen.push((ls[t], rs[t], st, cols));
            }
        } else {
            let mut evs = Vec::new();
            for &l in ls {
                for &r in rs {
                    let (st, cols, cnt) = evaluate(&sp, &left[l - 1], &right[r - 1]);
                    evs.push((cnt, l, r, st, cols));
                }
            }
            evs.sort_by_key(|a| (a.0, a.1, a.2));
            let mut ul: Vec<usize> = Vec::new();
            let mut ur: Vec<usize> = Vec::new();
            for (_, l, r, st, cols) in evs {
                if !ul.contains(&l) && !ur.contains(&r) {
                    ul.push(l);
                    ur.push(r);
                    chosen.push((l, r, st, cols));
                }
            }
        }
        for (l, r, st, cols) in chosen {
            pairs.insert(l, (r, st, cols));
            used_right[r] = true;
        }
    }
    let mut out = Vec::new();
    for i in 1..=left.len() {
        if lkeys[i - 1].is_none() {
            out.push(MatchRow::new(BAD, i, 0, ""));
        } else if let Some((r, st, cols)) = pairs.get(&i) {
            out.push(MatchRow::new(st, i, *r, cols));
        } else {
            out.push(MatchRow::new(LEFT, i, 0, ""));
        }
    }
    for j in 1..=right.len() {
        if rkeys[j - 1].is_none() {
            out.push(MatchRow::new(BAD, 0, j, ""));
        } else if !used_right[j] {
            out.push(MatchRow::new(RIGHT, 0, j, ""));
        }
    }
    Ok(out)
}

/// 結果を数えて `MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数` にする。状態が不正な行があればエラー。
pub fn summary(result: &[MatchRow]) -> Result<String, TsugoError> {
    summary_body(result).map_err(|e| e.look(crate::tsugo::error_codes::LOOK_MATCH_SUMMARY, &[&result]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn summary_body(result: &[MatchRow]) -> Result<String, TsugoError> {
    let mut counts = [0usize; 5];
    for r in result {
        match STATUSES.iter().position(|s| *s == r.status) {
            Some(i) => counts[i] += 1,
            None => return bad(ec::BAD_STATUS, "状態が不正です"),
        }
    }
    Ok(STATUSES
        .iter()
        .zip(counts.iter())
        .map(|(s, c)| format!("{} {}", s, c))
        .collect::<Vec<_>>()
        .join("|"))
}

/// `amounts`（金額の並び）から、合計が `target`（± tol）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）を返す。
/// 見つからなければ空。`spec` は `max=…;tol=…;limit=…`（省略可。空文字なら全部既定）。
pub fn find(amounts: &[i64], target: i64, spec: &str) -> Result<Vec<usize>, TsugoError> {
    find_body(amounts, target, spec)
        .map_err(|e| e.look(crate::tsugo::error_codes::LOOK_COMBINATION_FIND, &[&amounts, &target, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn find_body(amounts: &[i64], target: i64, spec: &str) -> Result<Vec<usize>, TsugoError> {
    let (mut mx, mut tol, mut limit) = (5usize, 0i64, 1_000_000u64);
    if !spec.is_empty() {
        let mut seen: Vec<&str> = Vec::new();
        for part in spec.split(';') {
            let i = match part.find('=') {
                Some(i) => i,
                None => return bad(ec::SPEC_SYNTAX, "spec は 名前=値 を ; でつなぐ"),
            };
            let (name, value) = (&part[..i], &part[i + 1..]);
            if seen.contains(&name) {
                return bad(ec::BAD_FIND_SPEC, "spec が重複しています");
            }
            match name {
                "max" => match pos_int(value, 3) {
                    Some(v) => mx = v,
                    None => return bad(ec::BAD_FIND_SPEC, "max は 1〜100"),
                },
                "tol" => match zero_or_pos(value, 15) {
                    Some(v) => tol = v,
                    None => return bad(ec::BAD_FIND_SPEC, "tol が不正です"),
                },
                "limit" => match pos_int(value, 12) {
                    Some(v) => limit = v as u64,
                    None => return bad(ec::BAD_FIND_SPEC, "limit が不正です"),
                },
                _ => return bad(ec::BAD_FIND_SPEC, "spec の名前が不正です"),
            }
            seen.push(name);
        }
        // 1〜999 の書き方は読めても、100 を超える値は、全部の項目を読み終えてから断る（手本と同じ順）
        if mx > 100 {
            return bad(ec::MAX_TOO_LARGE, "max は 1〜100");
        }
    }
    if !(0..=AMOUNT_MAX).contains(&target) || amounts.iter().any(|a| !(0..=AMOUNT_MAX).contains(a)) {
        return bad(ec::AMOUNT_OUT_OF_RANGE, "金額は 0〜10^15");
    }
    let n = amounts.len();
    let mut examined: u64 = 0;
    for k in 1..=mx.min(n) {
        let mut idx: Vec<usize> = (0..k).collect();
        loop {
            examined += 1;
            let total: i64 = idx.iter().map(|&i| amounts[i]).sum();
            if (total - target).abs() <= tol {
                return Ok(idx.iter().map(|i| i + 1).collect());
            }
            if examined >= limit {
                return Ok(Vec::new());
            }
            let mut p = k as isize - 1;
            while p >= 0 && idx[p as usize] == n - k + p as usize {
                p -= 1;
            }
            if p < 0 {
                break;
            }
            let p = p as usize;
            idx[p] += 1;
            for q in p + 1..k {
                idx[q] = idx[q - 1] + 1;
            }
        }
    }
    Ok(Vec::new())
}
