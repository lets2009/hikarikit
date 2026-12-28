//! 按分・単価（allocate）: 比で配る・等分・値引きの配分・税の按分・単価と数量の計算・平均単価。
//! 設計書 docs/allocate-design.md・説明書 docs/allocate.md。依存は bizcore と money。
//!
//! 関数 id `allocate.split.by_ratio` → [`split::by_ratio`]。金額は整数（円）で 10^15 未満。

pub mod error_codes;
pub mod average;
pub mod price;
pub mod split;

use crate::bizcore::error_codes as bec;
use crate::com_error_codes as com;
use crate::allocate::error_codes as ec;
use crate::bizcore::{
    big_round_div, check_long_arg, format_decimal_big, invalid, parse_decimal_parts, range_msg, Big, Res,
};

/// 金額（円）の絶対値はこの値未満（既存の money と同じ）
const AMOUNT_LIMIT: i64 = 1_000_000_000_000_000;
/// 小数点以下の桁を持つ整数（固定小数）の絶対値はこの値未満
const FIXED_LIMIT: i64 = 1_000_000_000_000_000_000;
/// 一覧・表の行数の上限
const LIST_MAX: usize = 1000;

fn bi(v: i64) -> Big {
    Big::from_i64(v)
}

fn p10(k: usize) -> Big {
    Big::pow10(k)
}

/// 列挙の番号（0〜n−1）。外は !INVALID
fn check_enum(v: i64, n: i64) -> Res<i32> {
    if v < 0 || v >= n {
        return Err(invalid("番号が不正です").with_code(com::BAD_ENUM));
    }
    Ok(v as i32)
}

fn check_longs(xs: &[i64]) -> Res<()> {
    for &x in xs {
        check_long_arg(x)?;
    }
    Ok(())
}

/// 一覧・表の件数の上限（1000）。超えたら !RANGE
fn need_items(n: usize) -> Res<()> {
    if n > LIST_MAX {
        return Err(range_msg("件数が多すぎます（1000 件まで）").with_code(bec::TOO_MANY_ITEMS));
    }
    Ok(())
}

/// 小数の文字列 → (符号つきの整数, 小数点以下の桁数)。形の誤りは !INVALID、桁数（先頭の 0 も数える）の上限超過は !RANGE
fn parse_dec(s: &str, max_digits: usize, max_frac: usize) -> Res<(Big, usize)> {
    let (v, frac) = parse_decimal_parts(s, None)?;
    let mut digits = s.len();
    if s.starts_with('-') {
        digits -= 1;
    }
    if s.contains('.') {
        digits -= 1;
    }
    if frac > max_frac || digits > max_digits {
        return Err(range_msg("桁数が多すぎます").with_code(bec::DECIMAL_TOO_LONG));
    }
    Ok((v, frac))
}

fn parse_dec_list(items: &[String], max_digits: usize, max_frac: usize) -> Res<Vec<(Big, usize)>> {
    need_items(items.len())?;
    items.iter().map(|x| parse_dec(x, max_digits, max_frac)).collect()
}

/// 金額（円）の絶対値が 10^15 未満か。外は !RANGE
fn amount_ok(a: &Big) -> Res<i64> {
    if a.abs() >= bi(AMOUNT_LIMIT) {
        return Err(range_msg("金額が範囲の外です").with_code(ec::AMOUNT_OUT_OF_RANGE));
    }
    Ok(a.to_i64().unwrap_or(0))
}

/// 整数 u を 10^scale で割った小数の文字列（|u| は 10^18 未満。外は !RANGE）
fn fmt_dec_checked(u: &Big, scale: usize) -> Res<String> {
    if u.abs() >= bi(FIXED_LIMIT) {
        return Err(range_msg("結果が範囲の外です").with_code(ec::RESULT_OUT_OF_RANGE));
    }
    Ok(format_decimal_big(u, scale, false))
}

fn round_div(n: &Big, d: &Big, mode: i32) -> Res<Big> {
    big_round_div(n, d, mode)
}

fn sum_big(xs: &[i64]) -> Big {
    xs.iter().fold(Big::zero(), |s, &x| &s + &bi(x))
}
