//! 整数の部品: 64 ビットの範囲・ASCII の整数の読み取り・端数処理・muldiv（docs/boundary-rules.md §2・§3）。
//!
//! 端数処理の番号（どのモジュールも同じ）: 0 切り捨て・1 四捨五入（半分は 0 から遠い方）・2 切り上げ・
//! 3 銀行型（半分は偶数へ）・4 五捨六入（半分は 0 に近い方）。**負の数は 0 を中心に対称**（絶対値で処理して符号を戻す）。

use crate::com_error_codes as com;
use crate::bizcore::error_codes as ec;
use super::big::Big;
use super::error::{invalid, invalid_at, range_msg, Res};

/// 端数処理: 切り捨て（0 の方へ）
pub const ROUND_DOWN: i32 = 0;
/// 端数処理: 四捨五入（半分は 0 から遠い方）
pub const HALF_UP: i32 = 1;
/// 端数処理: 切り上げ（0 から遠い方へ）
pub const ROUND_UP: i32 = 2;
/// 端数処理: 銀行型（半分は偶数へ）
pub const HALF_EVEN: i32 = 3;
/// 端数処理: 五捨六入（半分は 0 に近い方）
pub const HALF_DOWN: i32 = 4;

/// 2^63 − 1
pub const INT64_MAX: i64 = i64::MAX;

/// 空でなく ASCII の 0〜9 だけか
pub fn is_ascii_digits(s: &str) -> bool {
    !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit())
}

/// x が ±(2^63−1) に入れば i64 にして返す。入らなければ !RANGE
pub fn check_big(x: &Big) -> Res<i64> {
    match x.to_i64() {
        Some(v) if v != i64::MIN => Ok(v),
        _ => Err(range_msg("64 ビットの整数に入りません").with_code(ec::INT64_OVERFLOW)),
    }
}

/// i128 が ±(2^63−1) に入れば i64 に。外は !RANGE
pub fn check_i128(x: i128) -> Res<i64> {
    if x > i64::MAX as i128 || x < -(i64::MAX as i128) {
        return Err(range_msg("64 ビットの整数に入りません").with_code(ec::INT64_OVERFLOW));
    }
    Ok(x as i64)
}

/// long の引数の −2^63 はどの関数でも受けない（!INVALID。docs/boundary-rules.md §3.1）。x を返す
pub fn check_long_arg(x: i64) -> Res<i64> {
    if x == i64::MIN {
        return Err(invalid("64 ビットの最小値は受けません").with_code(com::INT64_MIN));
    }
    Ok(x)
}

/// 端数処理の番号が 0〜3（allow_half_down なら 0〜4）でなければ !INVALID
pub fn check_round_mode(mode: i64, allow_half_down: bool) -> Res<i32> {
    let max = if allow_half_down { 4 } else { 3 };
    if !(0..=max).contains(&mode) {
        return Err(invalid("端数処理の番号が不正です").with_code(com::BAD_ENUM));
    }
    Ok(mode as i32)
}

fn valid_mode(mode: i32) -> bool {
    (ROUND_DOWN..=HALF_DOWN).contains(&mode)
}

/// 商 q・余り r（0 < r < d）のとき、絶対値を 1 足すか
fn round_up(q: u128, r: u128, d: u128, mode: i32) -> bool {
    match mode {
        ROUND_DOWN => return false,
        ROUND_UP => return true,
        _ => {}
    }
    let other = d - r; // 2r と d の比べ（2r のあふれを避ける）
    if r != other {
        return r > other;
    }
    match mode {
        HALF_UP => true,
        HALF_EVEN => q % 2 == 1,
        _ => false, // HALF_DOWN
    }
}

fn signed(v: u128, neg: bool) -> Res<i64> {
    if v > i64::MAX as u128 {
        return Err(range_msg("答えが範囲に入りません").with_code(ec::ANSWER_OUT_OF_RANGE));
    }
    Ok(if neg { -(v as i64) } else { v as i64 })
}

/// n ÷ d（d > 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す（0 を中心に対称）。入らなければ !RANGE
pub fn round_div(n: i64, d: i64, mode: i32) -> Res<i64> {
    if d <= 0 {
        return Err(invalid("割る数が 0 以下です").with_code(ec::BAD_DIVISOR));
    }
    if !valid_mode(mode) {
        return Err(invalid("端数処理の番号が不正です").with_code(com::BAD_ENUM));
    }
    let a = n.unsigned_abs() as u128;
    let d = d as u128;
    let (mut q, r) = (a / d, a % d);
    if r != 0 && round_up(q, r, d, mode) {
        q += 1;
    }
    signed(q, n < 0)
}

/// a × b ÷ c（c > 0）を端数処理した整数。途中の積（最大で約 10^36）は 128 ビットで計算し、
/// 答えが 64 ビット（±(2^63−1)）に入れば返す。入らなければ !RANGE
pub fn muldiv(a: i64, b: i64, c: i64, mode: i32) -> Res<i64> {
    muldiv_limit(a, b, c, mode, i64::MAX)
}

/// muldiv で、答えの絶対値が limit を超えたら !RANGE
pub fn muldiv_limit(a: i64, b: i64, c: i64, mode: i32, limit: i64) -> Res<i64> {
    if c <= 0 {
        return Err(invalid("割る数が 0 以下です").with_code(ec::BAD_DIVISOR));
    }
    if !valid_mode(mode) {
        return Err(invalid("端数処理の番号が不正です").with_code(com::BAD_ENUM));
    }
    let p = a.unsigned_abs() as u128 * b.unsigned_abs() as u128; // 最大 2^126
    let c = c as u128;
    let (mut q, r) = (p / c, p % c);
    if r != 0 && round_up(q, r, c, mode) {
        q += 1;
    }
    let v = signed(q, (a < 0) != (b < 0))?;
    if v > limit || v < -limit {
        return Err(range_msg("答えが範囲に入りません").with_code(ec::ANSWER_OUT_OF_RANGE));
    }
    Ok(v)
}

/// n ÷ d（d > 0）を端数処理した整数（多倍長）。負の n は 0 を中心に対称
pub fn big_round_div(n: &Big, d: &Big, mode: i32) -> Res<Big> {
    if d.sign() <= 0 {
        return Err(invalid("割る数が 0 以下です").with_code(ec::BAD_DIVISOR));
    }
    if !valid_mode(mode) {
        return Err(invalid("端数処理の番号が不正です").with_code(com::BAD_ENUM));
    }
    let (mut q, r) = n.abs().quo_rem(d);
    if !r.is_zero() {
        let up = match mode {
            ROUND_DOWN => false,
            ROUND_UP => true,
            _ => {
                let c = r.shl(1).cmp(d);
                match c {
                    std::cmp::Ordering::Greater => true,
                    std::cmp::Ordering::Less => false,
                    std::cmp::Ordering::Equal => match mode {
                        HALF_UP => true,
                        HALF_EVEN => q.is_odd(),
                        _ => false,
                    },
                }
            }
        };
        if up {
            q = q.add_i64(1);
        }
    }
    Ok(if n.is_neg() { q.neg() } else { q })
}

/// a × b ÷ c（c > 0）を端数処理した整数（多倍長。答えは確かめない）
pub fn big_muldiv(a: &Big, b: &Big, c: &Big, mode: i32) -> Res<Big> {
    big_round_div(&a.mul(b), c, mode)
}

/// 10^k（k は 0〜18）。外は !RANGE
pub fn pow10(k: usize) -> Res<i64> {
    if k > 18 {
        return Err(range_msg("桁が大きすぎます"));
    }
    Ok(10i64.pow(k as u32))
}

/// 文字列の中の整数（spec・表の欄など）。形は -?[0-9]+（ASCII だけ。+・空白・全角は不可）で 18 桁まで。
/// 形の誤り・18 桁を超える・lo 未満は !INVALID@where。hi を超えると !INVALID@where（range_is_error なら !RANGE）。
pub fn parse_ascii_int(s: &str, lo: Option<i64>, hi: Option<i64>, location: Option<&str>, range_is_error: bool) -> Res<i64> {
    let body = s.strip_prefix('-').unwrap_or(s);
    if !is_ascii_digits(body) || body.len() > 18 {
        return Err(invalid_at(location, "整数ではありません").with_code(ec::NOT_INTEGER));
    }
    let mut v: i64 = body.bytes().fold(0, |acc, b| acc * 10 + (b - b'0') as i64);
    if s.starts_with('-') {
        v = -v;
    }
    if lo.is_some_and(|l| v < l) {
        return Err(invalid_at(location, "範囲の外です").with_code(ec::INTEGER_NOT_ALLOWED));
    }
    if hi.is_some_and(|h| v > h) {
        if range_is_error {
            return Err(range_msg("範囲の外です").with_code(ec::INTEGER_TOO_LARGE));
        }
        return Err(invalid_at(location, "範囲の外です").with_code(ec::INTEGER_NOT_ALLOWED));
    }
    Ok(v)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rounding() {
        assert_eq!(round_div(5, 2, HALF_UP), Ok(3));
        assert_eq!(round_div(-5, 2, HALF_UP), Ok(-3));
        assert_eq!(round_div(5, 2, HALF_EVEN), Ok(2));
        assert_eq!(round_div(7, 2, HALF_EVEN), Ok(4));
        assert_eq!(round_div(5, 2, HALF_DOWN), Ok(2));
        assert_eq!(round_div(-5, 2, HALF_DOWN), Ok(-2));
        assert_eq!(round_div(1, 3, ROUND_UP), Ok(1));
        assert_eq!(round_div(-1, 3, ROUND_UP), Ok(-1));
        assert_eq!(round_div(i64::MAX, 1, ROUND_DOWN), Ok(i64::MAX));
        assert_eq!(round_div(i64::MIN, 1, ROUND_DOWN).unwrap_err().code(), "!RANGE");
        assert_eq!(round_div(1, 0, 0).unwrap_err().code(), "!INVALID");
        assert_eq!(round_div(1, 1, 9).unwrap_err().code(), "!INVALID");
    }

    #[test]
    fn muldiv_big() {
        assert_eq!(muldiv(i64::MAX, i64::MAX, i64::MAX, HALF_UP), Ok(i64::MAX));
        assert_eq!(muldiv(i64::MAX, 2, 1, HALF_UP).unwrap_err().code(), "!RANGE");
        assert_eq!(muldiv(-3, 5, 2, HALF_UP), Ok(-8));
        let b = big_muldiv(&Big::from_i64(i64::MAX), &Big::from_i64(i64::MAX), &Big::from_i64(i64::MAX), HALF_UP).unwrap();
        assert_eq!(b.to_i64(), Some(i64::MAX));
    }

    #[test]
    fn ascii_int() {
        assert_eq!(parse_ascii_int("-12", None, None, None, false), Ok(-12));
        assert!(parse_ascii_int("+1", None, None, None, false).is_err());
        assert!(parse_ascii_int("１", None, None, None, false).is_err());
        assert!(parse_ascii_int("1234567890123456789", None, None, None, false).is_err());
    }
}
