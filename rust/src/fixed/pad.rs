//! 埋め（`fixed.pad.*`）。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::fixed::error_codes as ec;
use super::*;

fn fill_width(fill: &str) -> Res<usize> {
    let mut it = fill.chars();
    let (c, rest) = (it.next(), it.next());
    match (c, rest) {
        (Some(c), None) => cp932::char_width(c).ok_or_else(|| invalid("埋め文字が CP932 に無い文字です").with_code(ec::FILL_NOT_IN_CP932)),
        _ => Err(invalid("埋め文字は 1 文字です").with_code(ec::BAD_FILL_LENGTH)),
    }
}

fn pad(s: &str, width: i64, fill: &str, overflow: i64, other: i64, left: bool) -> Res<String> {
    other_ok(other)?;
    width_arg(width)?;
    if overflow != 0 && overflow != 1 {
        return Err(invalid("あふれたときの扱いが不正です").with_code(com::BAD_ENUM));
    }
    let fw = fill_width(fill)?;
    let mut rs: Vec<char> = s.chars().collect();
    let mut n = bytes_len(&rs, other)?;
    if n as i64 > width {
        if overflow == 0 {
            return Err(range_msg("幅を超えています").with_code(ec::VALUE_TOO_LONG));
        }
        let t = truncate(&rs, width as usize, other)?.to_vec();
        rs = t;
        n = bytes_len(&rs, other)?;
    }
    let rem = width as usize - n;
    let mut p = fill.repeat(rem / fw);
    if rem % fw != 0 {
        p.push(' '); // 全角の埋め文字で 1 バイト余るときは半角空白 1 つ
    }
    let body: String = rs.iter().collect();
    Ok(if left { p + &body } else { body + &p })
}

/// 左に寄せて右を fill で埋める（幅は CP932 のバイト）。overflow は幅を超えたときの扱い: 0 !RANGE・1 切り詰める
pub fn ljust(s: &str, width: i64, fill: &str, overflow: i64, other: i64) -> Res<String> {
    ljust_body(s, width, fill, overflow, other)
        .map_err(|e| e.look(crate::fixed::error_codes::LOOK_PAD_LJUST, &[&s, &width, &fill, &overflow, &other]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn ljust_body(s: &str, width: i64, fill: &str, overflow: i64, other: i64) -> Res<String> {
    pad(s, width, fill, overflow, other, false)
}

/// 右に寄せて左を fill で埋める
pub fn rjust(s: &str, width: i64, fill: &str, overflow: i64, other: i64) -> Res<String> {
    rjust_body(s, width, fill, overflow, other)
        .map_err(|e| e.look(crate::fixed::error_codes::LOOK_PAD_RJUST, &[&s, &width, &fill, &overflow, &other]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn rjust_body(s: &str, width: i64, fill: &str, overflow: i64, other: i64) -> Res<String> {
    pad(s, width, fill, overflow, other, true)
}

/// 数を width 桁に 0 埋め。sign 0 負の数は !INVALID・1 先頭に - を付ける（- も 1 桁に数える）。width が 1 未満は !INVALID
pub fn zero_pad(n: i64, width: i64, sign: i64) -> Res<String> {
    zero_pad_body(n, width, sign)
        .map_err(|e| e.look(crate::fixed::error_codes::LOOK_PAD_ZERO_PAD, &[&n, &width, &sign]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn zero_pad_body(n: i64, width: i64, sign: i64) -> Res<String> {
    width_arg(width)?;
    if sign != 0 && sign != 1 {
        return Err(invalid("符号の扱いが不正です").with_code(com::BAD_ENUM));
    }
    if width < 1 {
        return Err(invalid("幅は 1 以上です").with_code(ec::BAD_WIDTH));
    }
    let w = width as usize;
    let d = n.unsigned_abs().to_string();
    if n < 0 {
        if sign == 0 {
            return Err(invalid("負の数です").with_code(ec::NEGATIVE_NOT_ALLOWED));
        }
        if d.len() + 1 > w {
            return Err(range_msg("桁があふれます").with_code(ec::DIGITS_OVERFLOW));
        }
        return Ok(format!("-{}{}", "0".repeat(w - 1 - d.len()), d));
    }
    if d.len() > w {
        return Err(range_msg("桁があふれます").with_code(ec::DIGITS_OVERFLOW));
    }
    Ok(format!("{}{}", "0".repeat(w - d.len()), d))
}
