//! 小数の文字列（`12.345`・`-0.5`）の読み書き。値は 10^scale 倍の整数で持つ（浮動小数点を使わない）。
//! 書き方は `-?[0-9]+(\.[0-9]+)?`（ASCII の数字だけ。`+`・`.5`・`5.`・指数・全角・桁区切りは不可）。

use crate::bizcore::error_codes as ec;
use super::big::Big;
use super::error::{invalid_at, Res};
use super::num::is_ascii_digits;

/// `-?[0-9]+(\.[0-9]+)?` を 符号・整数部・小数部 に分ける。形の誤りは None
pub fn split_decimal(s: &str) -> Option<(bool, &str, &str)> {
    let (neg, body) = match s.strip_prefix('-') {
        Some(b) => (true, b),
        None => (false, s),
    };
    let (ip, fp) = match body.find('.') {
        Some(i) => {
            let fp = &body[i + 1..];
            if !is_ascii_digits(fp) {
                return None;
            }
            (&body[..i], fp)
        }
        None => (body, ""),
    };
    if !is_ascii_digits(ip) {
        return None;
    }
    Some((neg, ip, fp))
}

/// 小数の文字列 → (符号つきの整数, 小数点以下の桁数)。`-1.50` → (-150, 2)。形の誤りは !INVALID@where
pub fn parse_decimal_parts(s: &str, location: Option<&str>) -> Res<(Big, usize)> {
    let (neg, ip, fp) = split_decimal(s).ok_or_else(|| invalid_at(location, "小数ではありません").with_code(ec::NOT_DECIMAL))?;
    let v = Big::parse_digits(&format!("{}{}", ip, fp)).unwrap_or_default();
    Ok((if neg { v.neg() } else { v }, fp.len()))
}

/// 小数の文字列を 10^scale 倍の多倍長整数にする。形の誤り・負（allow_neg でないとき）・小数点以下が scale 桁を超える・
/// 整数部（先頭の 0 を除く）が max_int_digits 桁（0 なら見ない）を超えるときは !INVALID@where
pub fn parse_decimal_big(s: &str, scale: usize, allow_neg: bool, location: Option<&str>, max_int_digits: usize) -> Res<Big> {
    let (neg, ip, fp) = match split_decimal(s) {
        Some(t) if !t.0 || allow_neg => t,
        _ => return Err(invalid_at(location, "小数ではありません").with_code(ec::NOT_DECIMAL)),
    };
    if fp.len() > scale {
        return Err(invalid_at(location, "小数点以下の桁が多すぎます").with_code(ec::TOO_MANY_DECIMALS));
    }
    if max_int_digits > 0 && ip.trim_start_matches('0').len() > max_int_digits {
        return Err(invalid_at(location, "桁が多すぎます").with_code(ec::TOO_MANY_INT_DIGITS));
    }
    let digits = format!("{}{}{}", ip, fp, "0".repeat(scale - fp.len()));
    let v = Big::parse_digits(&digits).unwrap_or_default();
    Ok(if neg { v.neg() } else { v })
}

/// 小数の文字列を 10^scale 倍の整数にする。値が i64 に入らないときも !INVALID@where
pub fn parse_decimal(s: &str, scale: usize, allow_neg: bool, location: Option<&str>, max_int_digits: usize) -> Res<i64> {
    let v = parse_decimal_big(s, scale, allow_neg, location, max_int_digits)?;
    v.to_i64().ok_or_else(|| invalid_at(location, "桁が多すぎます").with_code(ec::TOO_MANY_INT_DIGITS))
}

/// すぐあとで上限と比べる値の読み取り。負は受けない。i64 に入らない値は i64 の最大値にして返す
/// （「桁が多すぎます」ではなく、呼ぶ側の範囲の外のエラーにするため。上限はどれも i64 の最大値より小さいこと）
pub fn parse_decimal_sat(s: &str, scale: usize, location: Option<&str>) -> Res<i64> {
    Ok(parse_decimal_big(s, scale, false, location, 0)?.to_i64().unwrap_or(i64::MAX))
}

/// 10^scale 倍の整数 v を小数の文字列にする（`format_decimal(-150, 2, false)` → `-1.50`）。
/// trim なら小数点以下の末尾の 0（と小数点）を省く。0 は符号を付けない
pub fn format_decimal(v: i64, scale: usize, trim: bool) -> String {
    format_decimal_big(&Big::from_i64(v), scale, trim)
}

/// format_decimal の多倍長版
pub fn format_decimal_big(v: &Big, scale: usize, trim: bool) -> String {
    let a = v.abs();
    let s = if scale == 0 {
        a.to_string()
    } else {
        let (ip, fp) = a.quo_rem(&Big::pow10(scale));
        let mut f = fp.to_string();
        f = format!("{}{}", "0".repeat(scale - f.len()), f);
        if trim {
            f = f.trim_end_matches('0').to_string();
        }
        if f.is_empty() {
            ip.to_string()
        } else {
            format!("{}.{}", ip, f)
        }
    };
    if v.is_neg() {
        format!("-{}", s)
    } else {
        s
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn decimals() {
        assert_eq!(parse_decimal("12.3", 3, false, None, 0), Ok(12300));
        assert_eq!(parse_decimal("-1.5", 2, true, None, 0), Ok(-150));
        assert!(parse_decimal("-1.5", 2, false, None, 0).is_err());
        assert!(parse_decimal(".5", 2, false, None, 0).is_err());
        assert!(parse_decimal("5.", 2, false, None, 0).is_err());
        assert!(parse_decimal("1.234", 2, false, None, 0).is_err());
        assert_eq!(format_decimal(-150, 2, false), "-1.50");
        assert_eq!(format_decimal(-150, 2, true), "-1.5");
        assert_eq!(format_decimal(100, 2, true), "1");
        assert_eq!(format_decimal(5, 3, false), "0.005");
        assert_eq!(format_decimal(0, 2, false), "0.00");
    }
}
