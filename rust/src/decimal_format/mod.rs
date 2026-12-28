//! 10 進の形式（decimal_format）: パック 10 進（COMP-3）・ゾーン 10 進・バイナリ（COMP）の読み書き。
//! 設計書 docs/decimal_format-design.md・説明書 docs/decimal_format.md。依存は bizcore だけ。
//!
//! 関数 id `decimal_format.packed.encode` → [`packed::encode`]。値は 64 ビットの整数（18 桁まで）。

pub mod error_codes;
pub mod binary;
pub mod packed;
pub mod zoned;

use crate::com_error_codes as com;
use crate::decimal_format::error_codes as ec;
use crate::bizcore::{invalid, range_msg, Res};

/// 桁数（PICTURE の 9 の数）の上限。値は 64 ビットの整数に入る
const MAX_DIGITS: i64 = 18;

fn check_digits(digits: i64) -> Res<usize> {
    if !(1..=MAX_DIGITS).contains(&digits) {
        return Err(invalid("桁数が 1〜18 の外です").with_code(ec::BAD_DIGIT_COUNT));
    }
    Ok(digits as usize)
}

fn check_enum(v: i64, n: i64) -> Res<i64> {
    if v < 0 || v >= n {
        return Err(invalid("番号が不正です").with_code(com::BAD_ENUM));
    }
    Ok(v)
}

fn pow10(k: usize) -> i64 {
    10i64.pow(k as u32)
}

/// 書き込む値 → (絶対値, 負か)。overflow 0 は入らなければ !RANGE、1 は PICTURE の桁数で上位を切り捨てる（TRUNC(STD)）
fn store_magnitude(value: i64, digits: usize, signed: bool, overflow: i64) -> Res<(i64, bool)> {
    // overflow は呼び出し側が 0 か 1 に絞っている
    let lim = pow10(digits);
    let mut neg = value < 0;
    let mut a = value.abs();
    if overflow == 0 {
        if a >= lim || (neg && !signed) {
            return Err(range_msg("桁があふれます").with_code(ec::DIGITS_OVERFLOW));
        }
        return Ok((a, neg));
    }
    a %= lim;
    if !signed || a == 0 {
        neg = false;
    }
    Ok((a, neg))
}

fn pad_digits(a: i64, digits: usize) -> String {
    format!("{:0>width$}", a, width = digits)
}

/// 10 進の数字の文字列（先頭の 0 を含んでよい・空は 0）を 18 桁以内なら整数にする。18 桁を超えるなら !RANGE
fn digits_to_int(d: &str) -> Res<i64> {
    let t = d.trim_start_matches('0');
    if t.len() > 18 {
        return Err(range_msg("18 桁を超えます").with_code(ec::VALUE_TOO_MANY_DIGITS));
    }
    if t.is_empty() {
        return Ok(0);
    }
    Ok(t.parse::<i64>().unwrap_or(0))
}
