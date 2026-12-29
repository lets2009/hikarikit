//! stats.basic: 基本の統計。値の一覧は小数の文字列（空は 0 件）。

use crate::com_error_detail::Look;
use crate::bizcore::error_codes as bec;
use crate::com_error_codes as com;
use crate::stats::error_codes as ec;
use crate::bizcore::scaled::{ck128, fmt_ans, fmt_dec, p_digits, p_mode, parse_dec, parse_dlist, scaled_div, sqrt_ratio_round, N_MAX};
use crate::bizcore::{invalid, pow10, round_div, Big, Res};

fn big(x: i128) -> Big {
    Big::from_i128(x)
}

/// 昇順の写し
fn sorted(xs: &[i64]) -> Vec<i64> {
    let mut ys = xs.to_vec();
    ys.sort_unstable();
    ys
}

/// 最頻値の候補（昇順）。空・全部が 1 回なら None
fn mode_candidates(xs: &[i64]) -> Option<Vec<i64>> {
    let ys = sorted(xs);
    let mut mx = 0usize;
    let mut i = 0;
    while i < ys.len() {
        let mut j = i;
        while j < ys.len() && ys[j] == ys[i] {
            j += 1;
        }
        mx = mx.max(j - i);
        i = j;
    }
    if mx <= 1 {
        return None;
    }
    let mut out = Vec::new();
    let mut i = 0;
    while i < ys.len() {
        let mut j = i;
        while j < ys.len() && ys[j] == ys[i] {
            j += 1;
        }
        if j - i == mx {
            out.push(ys[i]);
        }
        i = j;
    }
    Some(out)
}

/// 昇順の ys の p=a/b 分位を有理数 (分子, 分母) で返す。方法 1〜9 は Hyndman & Fan (1996)
fn quantile_rat(ys: &[i64], a: i64, b: i64, method: i64) -> (Big, i64) {
    let n = ys.len() as i64;
    let x = |k: i64| -> i64 {
        if k < 1 {
            ys[0]
        } else if k > n {
            ys[(n - 1) as usize]
        } else {
            ys[(k - 1) as usize]
        }
    };
    let one = |v: i64| (Big::from_i64(v), 1i64);
    match method {
        1 => return one(x((n * a + b - 1) / b)),
        2 => {
            let na = n * a;
            if na % b == 0 {
                let j = na / b;
                return (big(x(j) as i128 + x(j + 1) as i128), 2);
            }
            return one(x((na + b - 1) / b));
        }
        3 => {
            let h = 2 * n * a - b;
            let d2 = 2 * b;
            let j = h.div_euclid(d2);
            let r = h.rem_euclid(d2);
            let gamma0 = r == 0 && j % 2 == 0;
            return one(if gamma0 { x(j) } else { x(j + 1) });
        }
        _ => {}
    }
    let na = n * a;
    let (h, dn) = match method {
        4 => (na, b),
        5 => (2 * na + b, 2 * b),
        6 => ((n + 1) * a, b),
        7 => ((n - 1) * a + b, b),
        8 => ((3 * n + 1) * a + b, 3 * b),
        _ => ((8 * n + 2) * a + 3 * b, 8 * b),
    };
    let j = h.div_euclid(dn);
    let r = h.rem_euclid(dn);
    let num = x(j) as i128 * (dn - r) as i128 + x(j + 1) as i128 * r as i128;
    (big(num), dn)
}

/// 分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ (分子, 分母)
fn parse_p(p: &str) -> Res<(i64, i64)> {
    let (m, s) = parse_dec(p)?;
    if s > 4 || m < 0 || m > pow10(s)? {
        return Err(invalid("位置は 0〜1（小数点以下 4 桁まで）です").with_code(ec::BAD_QUANTILE_POSITION));
    }
    Ok((m, pow10(s)?))
}

fn need_method(method: i64) -> Res<i64> {
    if !(1..=9).contains(&method) {
        return Err(invalid("方法は 1〜9 です").with_code(com::BAD_ENUM));
    }
    Ok(method)
}

fn need_flag(v: i64) -> Res<i64> {
    if !(0..=1).contains(&v) {
        return Err(invalid("0 か 1 です").with_code(com::BAD_ENUM));
    }
    Ok(v)
}

/// n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）。n² × 母分散に等しい
fn ss(xs: &[i64]) -> Big {
    let n = xs.len() as i128;
    let mut t: i128 = 0;
    let mut q: i128 = 0;
    for &x in xs {
        let r = x as i128 - xs[0] as i128;
        t += r;
        q += r * r;
    }
    big(n).mul(&big(q)).sub(&big(t).mul(&big(t)))
}

fn var_den(n: usize, kind: i64) -> Big {
    let n = n as i128;
    big(if kind == 0 { n * n } else { n * (n - 1) })
}

fn sum_i128(xs: &[i64]) -> i128 {
    xs.iter().map(|&x| x as i128).sum()
}

/// 件数
pub fn count(values: &[String]) -> Res<i64> {
    count_body(values).map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_COUNT, &[&values]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn count_body(values: &[String]) -> Res<i64> {
    let (xs, _) = parse_dlist(values, N_MAX)?;
    Ok(xs.len() as i64)
}

/// 合計（桁数は一覧の中でいちばん多いものにそろえる）
pub fn sum(values: &[String]) -> Res<String> {
    sum_body(values).map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_SUM, &[&values]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn sum_body(values: &[String]) -> Res<String> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    fmt_ans(ck128(sum_i128(&xs))?, s)
}

/// 最小値。空なら None
pub fn min(values: &[String]) -> Res<Option<String>> {
    min_body(values).map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_MIN, &[&values]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn min_body(values: &[String]) -> Res<Option<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    Ok(xs.iter().min().map(|&v| fmt_dec(v, s)))
}

/// 最大値。空なら None
pub fn max(values: &[String]) -> Res<Option<String>> {
    max_body(values).map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_MAX, &[&values]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn max_body(values: &[String]) -> Res<Option<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    Ok(xs.iter().max().map(|&v| fmt_dec(v, s)))
}

/// 最大 − 最小。空なら None
pub fn range(values: &[String]) -> Res<Option<String>> {
    range_body(values).map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_RANGE, &[&values]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn range_body(values: &[String]) -> Res<Option<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    match (xs.iter().min(), xs.iter().max()) {
        (Some(&lo), Some(&hi)) => Ok(Some(fmt_dec(hi - lo, s))),
        _ => Ok(None),
    }
}

/// 平均（小数点以下 digits 桁・端数処理 mode）。空なら None
pub fn mean(values: &[String], digits: i64, mode: i64) -> Res<Option<String>> {
    mean_body(values, digits, mode)
        .map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_MEAN, &[&values, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn mean_body(values: &[String], digits: i64, mode: i64) -> Res<Option<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if xs.is_empty() {
        return Ok(None);
    }
    let v = scaled_div(&big(sum_i128(&xs)), &Big::from_i64(xs.len() as i64), s as i64, d as i64, m)?;
    Ok(Some(fmt_dec(v, d)))
}

/// 中央値。空なら None
pub fn median(values: &[String], digits: i64, mode: i64) -> Res<Option<String>> {
    median_body(values, digits, mode)
        .map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_MEDIAN, &[&values, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn median_body(values: &[String], digits: i64, mode: i64) -> Res<Option<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if xs.is_empty() {
        return Ok(None);
    }
    let ys = sorted(&xs);
    let n = ys.len();
    let v = if n % 2 == 1 {
        scaled_div(&Big::from_i64(ys[n / 2]), &Big::from_i64(1), s as i64, d as i64, m)?
    } else {
        scaled_div(&big(ys[n / 2 - 1] as i128 + ys[n / 2] as i128), &Big::from_i64(2), s as i64, d as i64, m)?
    };
    Ok(Some(fmt_dec(v, d)))
}

/// 最頻値（tie 0 は小さい方・1 は大きい方）。空・全部が 1 回なら None
pub fn mode(values: &[String], tie: i64) -> Res<Option<String>> {
    mode_body(values, tie).map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_MODE, &[&values, &tie]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn mode_body(values: &[String], tie: i64) -> Res<Option<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    let t = need_flag(tie)?;
    if xs.is_empty() {
        return Ok(None);
    }
    Ok(mode_candidates(&xs).map(|c| fmt_dec(if t == 0 { c[0] } else { c[c.len() - 1] }, s)))
}

/// 最頻値の一覧（昇順）。空・全部が 1 回なら None
pub fn modes(values: &[String]) -> Res<Option<Vec<String>>> {
    modes_body(values).map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_MODES, &[&values]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn modes_body(values: &[String]) -> Res<Option<Vec<String>>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    if xs.is_empty() {
        return Ok(None);
    }
    Ok(mode_candidates(&xs).map(|c| c.iter().map(|&k| fmt_dec(k, s)).collect()))
}

/// 分位（位置 p は 0〜1。方法 1〜9）。空なら None
pub fn quantile(values: &[String], p: &str, method: i64, digits: i64, mode: i64) -> Res<Option<String>> {
    quantile_body(values, p, method, digits, mode)
        .map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_QUANTILE, &[&values, &p, &method, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn quantile_body(values: &[String], p: &str, method: i64, digits: i64, mode: i64) -> Res<Option<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    let (num, den) = parse_p(p)?;
    let meth = need_method(method)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if xs.is_empty() {
        return Ok(None);
    }
    let (n_, dn) = quantile_rat(&sorted(&xs), num, den, meth);
    let v = scaled_div(&n_, &Big::from_i64(dn), s as i64, d as i64, m)?;
    Ok(Some(fmt_dec(v, d)))
}

/// 四分位範囲。空なら None
pub fn iqr(values: &[String], method: i64, digits: i64, mode: i64) -> Res<Option<String>> {
    iqr_body(values, method, digits, mode)
        .map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_IQR, &[&values, &method, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn iqr_body(values: &[String], method: i64, digits: i64, mode: i64) -> Res<Option<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    let meth = need_method(method)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if xs.is_empty() {
        return Ok(None);
    }
    let ys = sorted(&xs);
    let (n1, d1) = quantile_rat(&ys, 1, 4, meth);
    let (n3, d3) = quantile_rat(&ys, 3, 4, meth);
    let num = n3.mul_i64(d1).sub(&n1.mul_i64(d3));
    let v = scaled_div(&num, &Big::from_i64(d1 * d3), s as i64, d as i64, m)?;
    Ok(Some(fmt_dec(v, d)))
}

/// 分散（kind 0 は母分散・1 は不偏分散）。件数が足りなければ None
pub fn variance(values: &[String], kind: i64, digits: i64, mode: i64) -> Res<Option<String>> {
    variance_body(values, kind, digits, mode)
        .map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_VARIANCE, &[&values, &kind, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn variance_body(values: &[String], kind: i64, digits: i64, mode: i64) -> Res<Option<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    let k = need_flag(kind)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    let n = xs.len();
    if n == 0 || (k == 1 && n < 2) {
        return Ok(None);
    }
    let v = scaled_div(&ss(&xs), &var_den(n, k), 2 * s as i64, d as i64, m)?;
    Ok(Some(fmt_dec(v, d)))
}

/// 標準偏差。件数が足りなければ None
pub fn stddev(values: &[String], kind: i64, digits: i64, mode: i64) -> Res<Option<String>> {
    stddev_body(values, kind, digits, mode)
        .map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_STDDEV, &[&values, &kind, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn stddev_body(values: &[String], kind: i64, digits: i64, mode: i64) -> Res<Option<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    let k = need_flag(kind)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    let n = xs.len();
    if n == 0 || (k == 1 && n < 2) {
        return Ok(None);
    }
    let den = var_den(n, k).mul(&Big::pow10(2 * s));
    let v = sqrt_ratio_round(&ss(&xs), &den, d as i64, m)?;
    Ok(Some(fmt_dec(v, d)))
}

/// 共分散。件数が足りなければ None
pub fn covariance(xs_: &[String], ys_: &[String], kind: i64, digits: i64, mode: i64) -> Res<Option<String>> {
    covariance_body(xs_, ys_, kind, digits, mode)
        .map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_COVARIANCE, &[&xs_, &ys_, &kind, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn covariance_body(xs_: &[String], ys_: &[String], kind: i64, digits: i64, mode: i64) -> Res<Option<String>> {
    let (xs, sx) = parse_dlist(xs_, N_MAX)?;
    let (ys, sy) = parse_dlist(ys_, N_MAX)?;
    let k = need_flag(kind)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if xs.len() != ys.len() {
        return Err(invalid("件数が違います").with_code(ec::COUNT_MISMATCH));
    }
    let n = xs.len();
    if n == 0 || (k == 1 && n < 2) {
        return Ok(None);
    }
    let (mut tx, mut ty) = (0i128, 0i128);
    let mut q = Big::zero();
    for (&x, &y) in xs.iter().zip(ys.iter()) {
        let rx = x as i128 - xs[0] as i128;
        let ry = y as i128 - ys[0] as i128;
        tx += rx;
        ty += ry;
        // rx·ry は最大約 4×10^30 で 128 ビットに入る。合計は多倍長
        q = q.add(&big(rx * ry));
    }
    let num = q.mul_i64(n as i64).sub(&big(tx).mul(&big(ty)));
    let v = scaled_div(&num, &var_den(n, k), (sx + sy) as i64, d as i64, m)?;
    Ok(Some(fmt_dec(v, d)))
}

/// 加重平均。重みの合計が 0・空なら None
pub fn weighted_mean(values: &[String], weights: &[String], digits: i64, mode: i64) -> Res<Option<String>> {
    weighted_mean_body(values, weights, digits, mode)
        .map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_WEIGHTED_MEAN, &[&values, &weights, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn weighted_mean_body(values: &[String], weights: &[String], digits: i64, mode: i64) -> Res<Option<String>> {
    let (xs, sx) = parse_dlist(values, N_MAX)?;
    let (ws, _) = parse_dlist(weights, N_MAX)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if xs.len() != ws.len() {
        return Err(invalid("件数が違います").with_code(ec::COUNT_MISMATCH));
    }
    if ws.iter().any(|&w| w < 0) {
        return Err(invalid("重みが負です").with_code(ec::NEGATIVE_WEIGHT));
    }
    if xs.is_empty() {
        return Ok(None);
    }
    let mut num = Big::zero();
    for (&x, &w) in xs.iter().zip(ws.iter()) {
        num = num.add(&big(x as i128 * w as i128));
    }
    let tw = sum_i128(&ws);
    if tw == 0 {
        return Ok(None);
    }
    let v = scaled_div(&num, &big(tw), sx as i64, d as i64, m)?;
    Ok(Some(fmt_dec(v, d)))
}

/// 平方根（小数点以下 digits 桁。浮動小数点を使わない）
pub fn sqrt(value: &str, digits: i64, mode: i64) -> Res<String> {
    sqrt_body(value, digits, mode)
        .map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_SQRT, &[&value, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn sqrt_body(value: &str, digits: i64, mode: i64) -> Res<String> {
    let (mm, s) = parse_dec(value)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if mm < 0 {
        return Err(invalid("負の値の平方根です").with_code(bec::NEGATIVE_SQRT));
    }
    let v = sqrt_ratio_round(&Big::from_i64(mm), &Big::pow10(s), d as i64, m)?;
    Ok(fmt_dec(v, d))
}

/// 端数処理（小数点以下 digits 桁）
pub fn round(value: &str, digits: i64, mode: i64) -> Res<String> {
    round_body(value, digits, mode)
        .map_err(|e| e.look(crate::stats::error_codes::LOOK_BASIC_ROUND, &[&value, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn round_body(value: &str, digits: i64, mode: i64) -> Res<String> {
    let (mm, s) = parse_dec(value)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    if d >= s {
        let x = mm as i128 * 10i128.pow((d - s) as u32);
        return Ok(fmt_dec(ck128(x)?, d));
    }
    Ok(fmt_dec(round_div(mm, pow10(s - d)?, m)?, d))
}
