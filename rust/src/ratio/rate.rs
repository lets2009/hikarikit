//! ratio.rate: 割合・伸び率。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::ratio::error_codes as ec;
use super::dec_ratio;
use crate::bizcore::scaled::{ck128, div_round_nock, fmt_dec, need_rows, p_digits, p_mode, parse_dec, parse_dlist, realign, rescale, N_MAX};
use crate::bizcore::{invalid, Big, Res};
use std::collections::HashMap;

const UNITS: [i64; 3] = [100, 1000, 1];

/// 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID
fn col_dec(rows: &[Vec<String>], c: usize) -> Res<(Vec<i64>, usize)> {
    let mut ps = Vec::with_capacity(rows.len());
    for r in rows {
        // 呼び出し側が列数を確かめている
        ps.push(parse_dec(&r[c])?);
    }
    if ps.is_empty() {
        return Ok((Vec::new(), 0));
    }
    let s = ps.iter().map(|p| p.1).max().unwrap_or(0);
    let mut out = Vec::with_capacity(ps.len());
    for (m, sc) in ps {
        out.push(rescale(m, sc, s)?);
    }
    Ok((out, s))
}

fn need_flag(v: i64) -> Res<i64> {
    if !(0..=1).contains(&v) {
        return Err(invalid("0 か 1 です").with_code(com::BAD_ENUM));
    }
    Ok(v)
}

/// 呼び出し側（series_key）は長さ 4・4・2 の空でない並びだけを渡す
fn all_digits(cs: &[char]) -> bool {
    cs.iter().all(|c| c.is_ascii_digit())
}

fn num_of(cs: &[char]) -> i64 {
    cs.iter().fold(0i64, |a, c| a * 10 + (*c as i64 - '0' as i64))
}

/// 期の書き方 "YYYY"（年）か "YYYY-MM"（月）→ (種類, 通し番号)
fn series_key(s: &str) -> Res<(i64, i64)> {
    let cs: Vec<char> = s.chars().collect();
    if cs.len() == 4 && all_digits(&cs) {
        let y = num_of(&cs);
        if y < 1 {
            return Err(crate::bizcore::range_msg("0000 年は扱えません").with_code(ec::YEAR_ZERO));
        }
        return Ok((0, y));
    }
    if cs.len() == 7 && cs[4] == '-' && all_digits(&cs[..4]) && all_digits(&cs[5..]) {
        let (y, mo) = (num_of(&cs[..4]), num_of(&cs[5..]));
        if !(1..=12).contains(&mo) {
            return Err(invalid("月が不正です").with_code(ec::BAD_PERIOD_MONTH));
        }
        if y < 1 {
            return Err(crate::bizcore::range_msg("0000 年は扱えません").with_code(ec::YEAR_ZERO));
        }
        return Ok((1, y * 12 + mo - 1));
    }
    Err(invalid("期の書き方が不正です").with_code(ec::BAD_PERIOD_TEXT))
}

/// 百分率など（分子 ÷ 分母 × 単位。unit 0 は %・1 は ‰・2 は倍）。分母が 0 なら None
pub fn percent(numer: &str, denom: &str, unit: i64, digits: i64, mode: i64) -> Res<Option<String>> {
    percent_body(numer, denom, unit, digits, mode)
        .map_err(|e| e.look(crate::ratio::error_codes::LOOK_RATE_PERCENT, &[&numer, &denom, &unit, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn percent_body(numer: &str, denom: &str, unit: i64, digits: i64, mode: i64) -> Res<Option<String>> {
    let (nm, ns) = parse_dec(numer)?;
    let (dm, ds) = parse_dec(denom)?;
    if !(0..=2).contains(&unit) {
        return Err(invalid("単位は 0〜2 です").with_code(com::BAD_ENUM));
    }
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if dm == 0 {
        return Ok(None);
    }
    let v = dec_ratio(nm as i128, ns, dm as i128, ds, UNITS[unit as usize], d, m)?;
    Ok(Some(fmt_dec(v, d)))
}

/// 構成比（%）。合計が 0 なら None
pub fn share(values: &[String], digits: i64, mode: i64) -> Res<Option<Vec<String>>> {
    share_body(values, digits, mode)
        .map_err(|e| e.look(crate::ratio::error_codes::LOOK_RATE_SHARE, &[&values, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn share_body(values: &[String], digits: i64, mode: i64) -> Res<Option<Vec<String>>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if xs.is_empty() {
        return Ok(Some(Vec::new()));
    }
    let total: i128 = xs.iter().map(|&x| x as i128).sum();
    if total == 0 {
        return Ok(None);
    }
    let mut out = Vec::with_capacity(xs.len());
    for &x in &xs {
        out.push(fmt_dec(dec_ratio(x as i128, s, total, s, 100, d, m)?, d));
    }
    Ok(Some(out))
}

/// 構成比の丸め合わせ（合計がちょうど 100 になる。最大剰余法）。合計が 0 なら None
pub fn share_fit(values: &[String], digits: i64) -> Res<Option<Vec<String>>> {
    share_fit_body(values, digits)
        .map_err(|e| e.look(crate::ratio::error_codes::LOOK_RATE_SHARE_FIT, &[&values, &digits]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn share_fit_body(values: &[String], digits: i64) -> Res<Option<Vec<String>>> {
    let (xs, _) = parse_dlist(values, N_MAX)?;
    let d = p_digits(digits)?;
    if xs.iter().any(|&x| x < 0) {
        return Err(invalid("値が負です").with_code(ec::NEGATIVE_VALUE));
    }
    if xs.is_empty() {
        return Ok(Some(Vec::new()));
    }
    let total: i128 = xs.iter().map(|&x| x as i128).sum();
    if total == 0 {
        return Ok(None);
    }
    let u: i128 = 100 * 10i128.pow(d as u32);
    let mut fl = Vec::with_capacity(xs.len());
    let mut rem = Vec::with_capacity(xs.len());
    for &x in &xs {
        let v = x as i128 * u;
        fl.push(v / total);
        rem.push(v % total);
    }
    let left = u - fl.iter().sum::<i128>();
    let mut order: Vec<usize> = (0..xs.len()).collect();
    order.sort_by(|&a, &b| rem[b].cmp(&rem[a]).then(a.cmp(&b)));
    for &i in order.iter().take(left.max(0) as usize) {
        fl[i] += 1;
    }
    let mut out = Vec::with_capacity(fl.len());
    for v in fl {
        out.push(fmt_dec(ck128(v)?, d));
    }
    Ok(Some(out))
}

/// 増減率（%）。前期が 0 なら None
pub fn growth(current: &str, previous: &str, digits: i64, mode: i64) -> Res<Option<String>> {
    growth_body(current, previous, digits, mode)
        .map_err(|e| e.look(crate::ratio::error_codes::LOOK_RATE_GROWTH, &[&current, &previous, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn growth_body(current: &str, previous: &str, digits: i64, mode: i64) -> Res<Option<String>> {
    let (cm, cs) = parse_dec(current)?;
    let (pm, ps) = parse_dec(previous)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    let s = cs.max(ps);
    let c = rescale(cm, cs, s)?;
    let p = rescale(pm, ps, s)?;
    if p == 0 {
        return Ok(None);
    }
    let v = dec_ratio(c as i128 - p as i128, s, (p as i128).abs(), s, 100, d, m)?;
    Ok(Some(fmt_dec(v, d)))
}

/// 達成率（%）。cap が空でなければ上限。目標が 0 なら None
pub fn achievement(actual: &str, target: &str, cap: &str, digits: i64, mode: i64) -> Res<Option<String>> {
    achievement_body(actual, target, cap, digits, mode)
        .map_err(|e| e.look(crate::ratio::error_codes::LOOK_RATE_ACHIEVEMENT, &[&actual, &target, &cap, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn achievement_body(actual: &str, target: &str, cap: &str, digits: i64, mode: i64) -> Res<Option<String>> {
    let (am, as_) = parse_dec(actual)?;
    let (tm, ts) = parse_dec(target)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    let mut capv: Option<Big> = None;
    if !cap.is_empty() {
        let (cm, cs) = parse_dec(cap)?;
        if cm < 0 {
            return Err(invalid("上限が負です").with_code(ec::NEGATIVE_VALUE));
        }
        // 上限は 64 ビットに入らなくてよい（比べるだけ）
        capv = Some(div_round_nock(&Big::from_i64(cm), &Big::from_i64(1), d as i64 - cs as i64, m)?);
    }
    if am < 0 || tm < 0 {
        return Err(invalid("実績・目標が負です").with_code(ec::NEGATIVE_VALUE));
    }
    if tm == 0 {
        return Ok(None);
    }
    let mut v = dec_ratio(am as i128, as_, tm as i128, ts, 100, d, m)?;
    if let Some(c) = &capv {
        if Big::from_i64(v) > *c {
            v = c.to_i64().unwrap_or(v);
        }
    }
    Ok(Some(fmt_dec(v, d)))
}

/// 寄与度（%）。kind 0 は前期の合計・1 は増減の合計に対する割合。分母が 0 なら None
pub fn contribution(current: &[String], previous: &[String], kind: i64, digits: i64, mode: i64) -> Res<Option<Vec<String>>> {
    contribution_body(current, previous, kind, digits, mode)
        .map_err(|e| e.look(crate::ratio::error_codes::LOOK_RATE_CONTRIBUTION, &[&current, &previous, &kind, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn contribution_body(current: &[String], previous: &[String], kind: i64, digits: i64, mode: i64) -> Res<Option<Vec<String>>> {
    let (cs_, sc) = parse_dlist(current, N_MAX)?;
    let (ps_, sp) = parse_dlist(previous, N_MAX)?;
    let k = need_flag(kind)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if cs_.len() != ps_.len() {
        return Err(invalid("件数が違います").with_code(ec::COUNT_MISMATCH));
    }
    if cs_.is_empty() {
        return Ok(Some(Vec::new()));
    }
    let s = sc.max(sp);
    let cs2 = realign(&cs_, sc, s)?;
    let ps2 = realign(&ps_, sp, s)?;
    let c_all: i128 = cs2.iter().map(|&x| x as i128).sum();
    let p_all: i128 = ps2.iter().map(|&x| x as i128).sum();
    let den = if k == 0 { p_all } else { c_all - p_all };
    if den == 0 {
        return Ok(None);
    }
    let mut out = Vec::with_capacity(cs2.len());
    for (&c, &p) in cs2.iter().zip(ps2.iter()) {
        out.push(fmt_dec(dec_ratio(c as i128 - p as i128, s, den, s, 100, d, m)?, d));
    }
    Ok(Some(out))
}

/// 時系列の表（期|値）の前期比・増減率。結果は 期|値|lag 期前|比率|増減率 の行
pub fn series_change(table: &[Vec<String>], lag: i64, digits: i64, mode: i64) -> Res<Vec<Vec<String>>> {
    series_change_body(table, lag, digits, mode)
        .map_err(|e| e.look(crate::ratio::error_codes::LOOK_RATE_SERIES_CHANGE, &[&table, &lag, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn series_change_body(table: &[Vec<String>], lag: i64, digits: i64, mode: i64) -> Res<Vec<Vec<String>>> {
    need_rows(table.len(), N_MAX)?;
    if !(1..=1200).contains(&lag) {
        return Err(invalid("期数は 1〜1200 です").with_code(ec::BAD_LAG));
    }
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if table.iter().any(|r| r.len() < 2) {
        return Err(invalid("行の列が足りません").with_code(ec::ROW_TOO_SHORT));
    }
    let mut keys = Vec::with_capacity(table.len());
    for r in table {
        keys.push(series_key(&r[0])?);
    }
    let (xs, s) = col_dec(table, 1)?;
    if table.is_empty() {
        return Ok(Vec::new());
    }
    if keys.iter().any(|k| k.0 != keys[0].0) {
        return Err(invalid("期の書き方がそろっていません").with_code(ec::PERIOD_STYLE_MIXED));
    }
    let mut pos: HashMap<i64, i64> = HashMap::with_capacity(keys.len());
    for (&(_, idx), &x) in keys.iter().zip(xs.iter()) {
        if pos.insert(idx, x).is_some() {
            return Err(invalid("同じ期が 2 回あります").with_code(ec::DUPLICATE_PERIOD));
        }
    }
    let mut out = Vec::with_capacity(table.len());
    for ((r, &(_, idx)), &x) in table.iter().zip(keys.iter()).zip(xs.iter()) {
        match pos.get(&(idx - lag)) {
            None => out.push(vec![r[0].clone(), fmt_dec(x, s), String::new(), String::new(), String::new()]),
            Some(&base) if base == 0 => out.push(vec![r[0].clone(), fmt_dec(x, s), fmt_dec(base, s), String::new(), String::new()]),
            Some(&base) => {
                let ratio = dec_ratio(x as i128, s, base as i128, s, 100, d, m)?;
                let growth = dec_ratio(x as i128 - base as i128, s, (base as i128).abs(), s, 100, d, m)?;
                out.push(vec![r[0].clone(), fmt_dec(x, s), fmt_dec(base, s), fmt_dec(ratio, d), fmt_dec(growth, d)]);
            }
        }
    }
    Ok(out)
}
