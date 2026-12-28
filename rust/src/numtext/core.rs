//! numtext の共通の部品（内部）。

use crate::com_error_codes as com;
use crate::bizcore::{check_round_mode, fullwidth_ascii_to_half, invalid, Res};

pub const AMOUNT_LIMIT: i64 = 1_000_000_000_000_000; // 金額（円）の絶対値はこの値未満
pub const FIXED_LIMIT: i64 = 1_000_000_000_000_000_000; // 固定小数（整数）の絶対値はこの値未満
pub const KANJI_LIMIT: i64 = 10_000_000_000_000_000; // 10^16

pub const UNIT_FACTOR: [i64; 6] = [1, 1000, 10000, 1_000_000, 10_000_000, 100_000_000];

pub fn pow10(k: i64) -> i64 {
    10i64.pow(k as u32)
}

pub fn check_enum(v: i64, n: i64) -> Res<()> {
    if v < 0 || v >= n {
        return Err(invalid("番号が不正です").with_code(com::BAD_ENUM));
    }
    Ok(())
}

pub fn round_mode(v: i64) -> Res<i32> {
    check_round_mode(v, false)
}

pub fn to_half(s: &str) -> String {
    fullwidth_ascii_to_half(s).replace('−', "-").replace('￥', "¥")
}

/// 10 進の数字の文字列を 3 桁区切りにする
pub fn commas(digits: &str) -> String {
    let n = digits.len();
    if n <= 3 {
        return digits.to_string();
    }
    let mut b = String::new();
    let pre = n % 3;
    if pre > 0 {
        b.push_str(&digits[..pre]);
    }
    let mut i = pre;
    while i < n {
        if !b.is_empty() {
            b.push(',');
        }
        b.push_str(&digits[i..i + 3]);
        i += 3;
    }
    b
}
