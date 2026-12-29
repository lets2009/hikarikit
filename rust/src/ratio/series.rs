//! ratio.series: 時系列。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::ratio::error_codes as ec;
use super::dec_ratio;
use crate::bizcore::scaled::{ck128, div_round, fmt_dec, p_digits, p_mode, parse_dlist, N_MAX};
use crate::bizcore::{invalid, Big, Res};

fn need_flag(v: i64) -> Res<i64> {
    if !(0..=1).contains(&v) {
        return Err(invalid("0 か 1 です").with_code(com::BAD_ENUM));
    }
    Ok(v)
}

/// 移動平均（窓 window。partial 0 は窓がそろうまで空・1 は足りない分だけで計算）
pub fn moving_average(values: &[String], window: i64, partial: i64, digits: i64, mode: i64) -> Res<Vec<String>> {
    moving_average_body(values, window, partial, digits, mode)
        .map_err(|e| e.look(crate::ratio::error_codes::LOOK_SERIES_MOVING_AVERAGE, &[&values, &window, &partial, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn moving_average_body(values: &[String], window: i64, partial: i64, digits: i64, mode: i64) -> Res<Vec<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    if !(1..=N_MAX as i64).contains(&window) {
        return Err(invalid("窓は 1〜100000 です").with_code(ec::BAD_WINDOW));
    }
    let pt = need_flag(partial)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    let w = window as usize;
    let mut pre: Vec<i128> = Vec::with_capacity(xs.len() + 1);
    pre.push(0);
    for &x in &xs {
        let last = pre[pre.len() - 1];
        pre.push(last + x as i128);
    }
    let mut out = Vec::with_capacity(xs.len());
    for i in 0..xs.len() {
        let lo = (i + 1).saturating_sub(w);
        let cnt = i - lo + 1;
        if cnt < w && pt == 0 {
            out.push(String::new());
        } else {
            let v = div_round(&Big::from_i128(pre[i + 1] - pre[lo]), &Big::from_i64(cnt as i64), d as i64 - s as i64, m)?;
            out.push(fmt_dec(v, d));
        }
    }
    Ok(out)
}

/// 累計
pub fn cumulative(values: &[String]) -> Res<Vec<String>> {
    cumulative_body(values).map_err(|e| e.look(crate::ratio::error_codes::LOOK_SERIES_CUMULATIVE, &[&values]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn cumulative_body(values: &[String]) -> Res<Vec<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    let mut out = Vec::with_capacity(xs.len());
    let mut t: i128 = 0;
    for &x in &xs {
        t += x as i128;
        out.push(fmt_dec(ck128(t)?, s));
    }
    Ok(out)
}

/// 累計構成比（%）。合計が 0 なら None
pub fn cumulative_share(values: &[String], digits: i64, mode: i64) -> Res<Option<Vec<String>>> {
    cumulative_share_body(values, digits, mode)
        .map_err(|e| e.look(crate::ratio::error_codes::LOOK_SERIES_CUMULATIVE_SHARE, &[&values, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn cumulative_share_body(values: &[String], digits: i64, mode: i64) -> Res<Option<Vec<String>>> {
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
    let mut t: i128 = 0;
    for &x in &xs {
        t += x as i128;
        out.push(fmt_dec(dec_ratio(t, s, total, s, 100, d, m)?, d));
    }
    Ok(Some(out))
}

/// 指数（基準の位置 base_pos（1 始まり）の値を 100 とする）。基準が 0 なら None
pub fn index(values: &[String], base_pos: i64, digits: i64, mode: i64) -> Res<Option<Vec<String>>> {
    index_body(values, base_pos, digits, mode)
        .map_err(|e| e.look(crate::ratio::error_codes::LOOK_SERIES_INDEX, &[&values, &base_pos, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn index_body(values: &[String], base_pos: i64, digits: i64, mode: i64) -> Res<Option<Vec<String>>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    if base_pos < 1 {
        return Err(invalid("基準の位置は 1 以上です").with_code(ec::BAD_BASE_POSITION));
    }
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if base_pos > xs.len() as i64 {
        return Err(invalid("基準の位置が件数を超えています").with_code(ec::BAD_BASE_POSITION));
    }
    let base = xs[(base_pos - 1) as usize];
    if base == 0 {
        return Ok(None);
    }
    let mut out = Vec::with_capacity(xs.len());
    for &x in &xs {
        out.push(fmt_dec(dec_ratio(x as i128, s, base as i128, s, 100, d, m)?, d));
    }
    Ok(Some(out))
}
