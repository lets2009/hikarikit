//! 値の変換（`migrate.value.*`）。

use crate::com_error_detail::Look;
use super::*;
use crate::com_error_codes as com;
use crate::migrate::error_codes as ec;
use crate::bizcore::range_msg;

fn need_mode4(m: i64) -> Res<i32> {
    if !(0..=3).contains(&m) {
        return Err(invalid("不正な値です").with_code(com::BAD_ENUM));
    }
    Ok(m as i32)
}

/// 空のゆれ（空・NULL・-・n/a など）かどうか調べる
pub fn is_blank_value(t: &str) -> Res<bool> {
    Ok(is_blank(t))
}

/// 真偽のゆれ（1・Y・有・○ など）を真偽にする。空のゆれは None
pub fn parse_bool_value(t: &str) -> Res<Option<bool>> {
    parse_bool(t)
}

/// 数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする。mode 0 そのまま・1 整数だけ・2 小数点以下の末尾の 0 を落とす
pub fn parse_number(t: &str, mode: i64) -> Res<String> {
    parse_number_body(t, mode).map_err(|e| e.look(crate::migrate::error_codes::LOOK_VALUE_PARSE_NUMBER, &[&t, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_number_body(t: &str, mode: i64) -> Res<String> {
    if !(0..=2).contains(&mode) {
        return Err(invalid("不正な値です").with_code(com::BAD_ENUM));
    }
    let d = read_number(t, mode)?;
    Ok(fmt_dec(&d.v, d.s))
}

/// 小数点以下の桁数をそろえる（端数処理を選ぶ）
pub fn set_scale(t: &str, scale: i64, mode: i64) -> Res<String> {
    set_scale_body(t, scale, mode)
        .map_err(|e| e.look(crate::migrate::error_codes::LOOK_VALUE_SET_SCALE, &[&t, &scale, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn set_scale_body(t: &str, scale: i64, mode: i64) -> Res<String> {
    set_scale_inner(t, scale, mode)
}

pub(super) fn set_scale_inner(t: &str, scale: i64, mode: i64) -> Res<String> {
    if !(0..=18).contains(&scale) {
        return Err(invalid("不正な値です").with_code(ec::BAD_ARGUMENT));
    }
    let mode = need_mode4(mode)?;
    let d = read_number(t, 0)?;
    let r = rescale(&d.v, d.s, scale as usize, mode)?;
    if n_digits(&r) > MAX_DIGITS {
        return Err(range().with_code(ec::NUMBER_TOO_LONG));
    }
    Ok(fmt_dec(&r, scale as usize))
}

/// DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り）
pub fn fit_decimal(t: &str, prec: i64, scale: i64, mode: i64) -> Res<String> {
    fit_decimal_body(t, prec, scale, mode)
        .map_err(|e| e.look(crate::migrate::error_codes::LOOK_VALUE_FIT_DECIMAL, &[&t, &prec, &scale, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fit_decimal_body(t: &str, prec: i64, scale: i64, mode: i64) -> Res<String> {
    if prec < 1 || prec > MAX_DIGITS as i64 || scale < 0 || scale > prec {
        return Err(invalid("不正な値です").with_code(ec::BAD_ARGUMENT));
    }
    let mode = need_mode4(mode)?;
    let d = read_number(t, 0)?;
    let r = rescale(&d.v, d.s, scale as usize, mode)?;
    let (ip, _) = r.abs().quo_rem(&Big::pow10(scale as usize));
    let n = if ip.is_zero() { 0 } else { ip.to_string().len() as i64 };
    if n > prec - scale {
        return Err(range().with_code(ec::DECIMAL_OVERFLOW));
    }
    Ok(fmt_dec(&r, scale as usize))
}

/// 整数の型（8・16・32・64 ビット）に収まるか確かめる
pub fn fit_int(t: &str, bits: i64, signed: bool) -> Res<String> {
    fit_int_body(t, bits, signed)
        .map_err(|e| e.look(crate::migrate::error_codes::LOOK_VALUE_FIT_INT, &[&t, &bits, &signed]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fit_int_body(t: &str, bits: i64, signed: bool) -> Res<String> {
    if bits != 8 && bits != 16 && bits != 32 && bits != 64 {
        return Err(invalid("不正な値です").with_code(com::BAD_ENUM));
    }
    let d = read_number(t, 1)?;
    let one = Big::from_i64(1);
    let (lo, hi) = if signed {
        (one.shl(bits as usize - 1).neg(), one.shl(bits as usize - 1).sub(&one))
    } else {
        (Big::zero(), one.shl(bits as usize).sub(&one))
    };
    if d.v < lo || d.v > hi {
        return Err(range().with_code(ec::INT_OVERFLOW));
    }
    Ok(d.v.to_string())
}

/// 文字列の長さを数える（unit 0 文字数・1 CP932 のバイト数・2 UTF-8 のバイト数）
pub fn length(t: &str, unit: i64) -> Res<i64> {
    length_body(t, unit).map_err(|e| e.look(crate::migrate::error_codes::LOOK_VALUE_LENGTH, &[&t, &unit]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn length_body(t: &str, unit: i64) -> Res<i64> {
    if !(0..=2).contains(&unit) {
        return Err(invalid("不正な値です").with_code(com::BAD_ENUM));
    }
    surrogate_free(t)?;
    Ok(text_length(t, unit)? as i64)
}

/// 文字列を上限の長さに切る／誤りにする。mode 0 切る・1 誤り
pub fn fit_text(t: &str, mx: i64, unit: i64, mode: i64) -> Res<String> {
    fit_text_body(t, mx, unit, mode)
        .map_err(|e| e.look(crate::migrate::error_codes::LOOK_VALUE_FIT_TEXT, &[&t, &mx, &unit, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fit_text_body(t: &str, mx: i64, unit: i64, mode: i64) -> Res<String> {
    if mx < 1 {
        return Err(invalid("不正な値です").with_code(ec::BAD_ARGUMENT));
    }
    if mx > MAX_LEN {
        return Err(range().with_code(ec::VALUE_TOO_LARGE));
    }
    if !(0..=2).contains(&unit) || (mode != 0 && mode != 1) {
        return Err(invalid("不正な値です").with_code(com::BAD_ENUM));
    }
    surrogate_free(t)?;
    let rs: Vec<char> = t.chars().collect();
    // CP932 で表せない文字があれば、長さの判定より先に !INVALID
    let lens: Vec<i64> = rs.iter().map(|&c| char_len(c, unit).map(|x| x as i64)).collect::<Res<_>>()?;
    let (mut total, mut k) = (0i64, 0usize);
    while k < rs.len() && total + lens[k] <= mx {
        total += lens[k];
        k += 1;
    }
    if k < rs.len() && mode == 1 {
        return Err(range_msg("範囲の外です").with_code(ec::TEXT_TOO_LONG));
    }
    Ok(rs[..k].iter().collect())
}

/// 決まった幅まで詰める（ゼロ埋めなど）。side 0 左に詰める・1 右に詰める
pub fn pad(t: &str, w: i64, fill: &str, side: i64) -> Res<String> {
    pad_body(t, w, fill, side)
        .map_err(|e| e.look(crate::migrate::error_codes::LOOK_VALUE_PAD, &[&t, &w, &fill, &side]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn pad_body(t: &str, w: i64, fill: &str, side: i64) -> Res<String> {
    pad_inner(t, w, fill, side)
}

pub(super) fn pad_inner(t: &str, w: i64, fill: &str, side: i64) -> Res<String> {
    if w < 0 {
        return Err(invalid("不正な値です").with_code(ec::BAD_ARGUMENT));
    }
    if w > MAX_LEN {
        return Err(range().with_code(ec::VALUE_TOO_LARGE));
    }
    if rune_len(fill) != 1 || (side != 0 && side != 1) {
        return Err(invalid("不正な値です").with_code(ec::BAD_ARGUMENT));
    }
    let n = rune_len(t) as i64;
    if n >= w {
        return Ok(t.to_string());
    }
    let padding = fill.repeat((w - n) as usize);
    Ok(if side == 0 { format!("{}{}", padding, t) } else { format!("{}{}", t, padding) })
}

/// 文字列を切り出す（1 始まり・文字単位）
pub fn substr(t: &str, start: i64, ln: i64) -> Res<String> {
    substr_body(t, start, ln).map_err(|e| e.look(crate::migrate::error_codes::LOOK_VALUE_SUBSTR, &[&t, &start, &ln]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn substr_body(t: &str, start: i64, ln: i64) -> Res<String> {
    substr_inner(t, start, ln)
}

pub(super) fn substr_inner(t: &str, start: i64, ln: i64) -> Res<String> {
    if start < 1 || ln < 0 {
        return Err(invalid("不正な値です").with_code(ec::BAD_ARGUMENT));
    }
    if start > MAX_LEN || ln > MAX_LEN {
        return Err(range().with_code(ec::VALUE_TOO_LARGE));
    }
    let rs: Vec<char> = t.chars().collect();
    let a = ((start - 1) as usize).min(rs.len());
    let b = (a + ln as usize).min(rs.len());
    Ok(rs[a..b].iter().collect())
}

/// 区切り文字で分けて n 番目を取る（1 始まり。無ければ空）
pub fn split_part(t: &str, delim: &str, idx: i64) -> Res<String> {
    split_part_body(t, delim, idx)
        .map_err(|e| e.look(crate::migrate::error_codes::LOOK_VALUE_SPLIT_PART, &[&t, &delim, &idx]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn split_part_body(t: &str, delim: &str, idx: i64) -> Res<String> {
    split_part_inner(t, delim, idx)
}

pub(super) fn split_part_inner(t: &str, delim: &str, idx: i64) -> Res<String> {
    if delim.is_empty() || idx < 1 {
        return Err(invalid("不正な値です").with_code(ec::BAD_ARGUMENT));
    }
    if idx > MAX_LEN {
        return Err(range().with_code(ec::VALUE_TOO_LARGE));
    }
    let parts: Vec<&str> = t.split(delim).collect();
    Ok(parts.get(idx as usize - 1).map_or(String::new(), |s| s.to_string()))
}
