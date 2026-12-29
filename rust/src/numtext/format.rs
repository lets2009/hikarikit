//! 固定小数の文字列・負の金額の書き方・3億5,000万 の形・単位の換算（`numtext.format.*`）。

use crate::com_error_detail::Look;
use crate::bizcore::error_codes as bec;
use crate::numtext::error_codes as ec;
use super::core::*;
use crate::bizcore::{check_long_arg, invalid, muldiv_limit, range_msg, Res};

/// 固定小数（整数・小数点以下 scale 桁）を小数の文字列にする。scale は 0〜18（外は !INVALID）。with_comma なら整数部を 3 桁区切り
pub fn fixed(value: i64, scale: i64, with_comma: bool) -> Res<String> {
    fixed_body(value, scale, with_comma)
        .map_err(|e| e.look(crate::numtext::error_codes::LOOK_FORMAT_FIXED, &[&value, &scale, &with_comma]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fixed_body(value: i64, scale: i64, with_comma: bool) -> Res<String> {
    check_long_arg(value)?;
    if !(0..=18).contains(&scale) {
        return Err(invalid("小数点以下の桁数が 0〜18 の外です").with_code(ec::SCALE_OUT_OF_RANGE));
    }
    let scale = scale as usize;
    let mut s = value.unsigned_abs().to_string();
    if s.len() < scale + 1 {
        s = format!("{}{}", "0".repeat(scale + 1 - s.len()), s);
    }
    let (mut ip, fp) = if scale > 0 {
        (s[..s.len() - scale].to_string(), s[s.len() - scale..].to_string())
    } else {
        (s, String::new())
    };
    if with_comma {
        ip = commas(&ip);
    }
    let mut out = ip;
    if scale > 0 {
        out.push('.');
        out.push_str(&fp);
    }
    if value < 0 {
        out = format!("-{}", out);
    }
    Ok(out)
}

/// 負の金額の書き方（3 桁区切りつき）。style: 0 -1,234・1 ▲1,234・2 △1,234・3 (1,234)。0 以上は符号なし
pub fn negative(amount: i64, style: i64) -> Res<String> {
    negative_body(amount, style)
        .map_err(|e| e.look(crate::numtext::error_codes::LOOK_FORMAT_NEGATIVE, &[&amount, &style]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn negative_body(amount: i64, style: i64) -> Res<String> {
    check_enum(style, 4)?;
    check_long_arg(amount)?;
    let s = commas(&amount.unsigned_abs().to_string());
    if amount >= 0 {
        return Ok(s);
    }
    Ok(match style {
        0 => format!("-{}", s),
        1 => format!("▲{}", s),
        2 => format!("△{}", s),
        _ => format!("({})", s),
    })
}

/// 3億5,000万 の形にする。style: 0 そのまま・1 末尾に 円。絶対値が 1 京未満（外は !RANGE）
pub fn man_oku(amount: i64, style: i64) -> Res<String> {
    man_oku_body(amount, style)
        .map_err(|e| e.look(crate::numtext::error_codes::LOOK_FORMAT_MAN_OKU, &[&amount, &style]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn man_oku_body(amount: i64, style: i64) -> Res<String> {
    check_enum(style, 2)?;
    check_long_arg(amount)?;
    let a = amount.abs();
    if a >= KANJI_LIMIT {
        return Err(range_msg("範囲の外です").with_code(ec::VALUE_OUT_OF_RANGE));
    }
    let parts: [(i64, &str); 4] = [
        (a / pow10(12), "兆"),
        (a / pow10(8) % 10000, "億"),
        (a / 10000 % 10000, "万"),
        (a % 10000, ""),
    ];
    let mut s = String::new();
    for (v, u) in parts {
        if v != 0 {
            s.push_str(&commas(&v.to_string()));
            s.push_str(u);
        }
    }
    if s.is_empty() {
        s = "0".to_string();
    }
    if style == 1 {
        s.push('円');
    }
    if amount < 0 {
        s = format!("-{}", s);
    }
    Ok(s)
}

/// a×b÷c を端数処理して、絶対値が limit 以上なら !RANGE
fn mul_div_range(a: i64, b: i64, c: i64, mode: i32, limit: i64) -> Res<i64> {
    muldiv_limit(a, b, c, mode, limit - 1).map_err(|_| range_msg("結果が範囲の外です").with_code(ec::VALUE_OUT_OF_RANGE))
}

/// 金額（円）を千円・万円などの単位にする（結果は小数点以下 scale 桁の固定小数）。
/// unit: 0 円・1 千円・2 万円・3 百万円・4 千万円・5 億円。|amount| ≥ 10^15・結果 ≥ 10^18 は !RANGE
pub fn to_unit(amount: i64, unit: i64, scale: i64, rounding: i64) -> Res<i64> {
    to_unit_body(amount, unit, scale, rounding)
        .map_err(|e| e.look(crate::numtext::error_codes::LOOK_FORMAT_TO_UNIT, &[&amount, &unit, &scale, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn to_unit_body(amount: i64, unit: i64, scale: i64, rounding: i64) -> Res<i64> {
    check_enum(unit, 6)?;
    let mode = round_mode(rounding)?;
    check_long_arg(amount)?;
    if !(0..=9).contains(&scale) {
        return Err(invalid("小数点以下の桁数が 0〜9 の外です").with_code(bec::BAD_DIGITS));
    }
    if amount.abs() >= AMOUNT_LIMIT {
        return Err(range_msg("金額が範囲の外です").with_code(ec::VALUE_OUT_OF_RANGE));
    }
    mul_div_range(amount, pow10(scale), UNIT_FACTOR[unit as usize], mode, FIXED_LIMIT)
}

/// 単位つきの固定小数（value・小数点以下 scale 桁）を円にする。to_unit の逆。|value| ≥ 10^18・結果 ≥ 10^15 は !RANGE
pub fn from_unit(value: i64, scale: i64, unit: i64, rounding: i64) -> Res<i64> {
    from_unit_body(value, scale, unit, rounding)
        .map_err(|e| e.look(crate::numtext::error_codes::LOOK_FORMAT_FROM_UNIT, &[&value, &scale, &unit, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn from_unit_body(value: i64, scale: i64, unit: i64, rounding: i64) -> Res<i64> {
    check_enum(unit, 6)?;
    let mode = round_mode(rounding)?;
    check_long_arg(value)?;
    if !(0..=9).contains(&scale) {
        return Err(invalid("小数点以下の桁数が 0〜9 の外です").with_code(bec::BAD_DIGITS));
    }
    if value.abs() >= FIXED_LIMIT {
        return Err(range_msg("値が範囲の外です").with_code(ec::VALUE_OUT_OF_RANGE));
    }
    mul_div_range(value, UNIT_FACTOR[unit as usize], pow10(scale), mode, AMOUNT_LIMIT)
}
