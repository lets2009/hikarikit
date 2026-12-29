//! 番号の検査用数字（チェックデジット）。
//!
//! `is_valid_*` は形式の検査だけを行う（実在する番号かどうかは分からない）。
//! 桁数違い・数字以外を含む入力は false。入力の空白やハイフンは取り除かないので、
//! 必要なら先に [`normalize`] を通す。
//!
//! `*_check_digit` は検査用数字を除いた部分から検査用数字（0〜9）を計算する。
//! 不正な入力は [`NumberError`]。

use crate::com_error_detail::Look;
use crate::number::error_codes as ec;
use super::{is_digits, NumberError};

fn require_digits(s: &str, len: Option<usize>, what: &str) -> Result<(), NumberError> {
    if is_digits(s, len) {
        Ok(())
    } else {
        let w = match len {
            Some(n) => format!("{} 桁", n),
            None => String::new(),
        };
        Err(NumberError::new(format!(
            "{}は半角数字{}で指定してください",
            what, w
        )).with_code(ec::BAD_DIGITS))
    }
}

/// 数字の列（検査済み）の末尾から n 番目（1 始まり）
fn digit_from_end(body: &str, n: usize) -> u32 {
    u32::from(body.as_bytes()[body.len() - n] - b'0')
}

// ---- 個人番号（マイナンバー） ------------------------------------------

/// 個人番号の検査用数字（番号法施行令 第 8 条）。`body` は先頭 11 桁。
pub fn my_number_check_digit(body: &str) -> Result<u32, NumberError> {
    my_number_check_digit_body(body)
        .map_err(|e| e.look(crate::number::error_codes::LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT, &[&body]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn my_number_check_digit_body(body: &str) -> Result<u32, NumberError> {
    require_digits(body, Some(11), "個人番号の先頭 11 桁")?;
    let mut sum = 0;
    for n in 1..=11usize {
        let p = digit_from_end(body, n);
        let q = if n <= 6 { n as u32 + 1 } else { n as u32 - 5 };
        sum += p * q;
    }
    let r = sum % 11;
    Ok(if r <= 1 { 0 } else { 11 - r })
}

/// 個人番号（12 桁）として正しいか
pub fn is_valid_my_number(s: &str) -> bool {
    is_digits(s, Some(12))
        && my_number_check_digit(&s[..11]).is_ok_and(|d| d == last_digit(s))
}

fn last_digit(s: &str) -> u32 {
    digit_from_end(s, 1)
}

// ---- 法人番号 -----------------------------------------------------------

/// 法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。法人番号では先頭の 1 桁になる。
/// `body` は基礎番号 12 桁。
pub fn corporate_number_check_digit(body: &str) -> Result<u32, NumberError> {
    corporate_number_check_digit_body(body)
        .map_err(|e| e.look(crate::number::error_codes::LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT, &[&body]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn corporate_number_check_digit_body(body: &str) -> Result<u32, NumberError> {
    require_digits(body, Some(12), "法人番号の基礎番号 12 桁")?;
    let mut sum = 0;
    for n in 1..=12usize {
        let p = digit_from_end(body, n);
        sum += p * if n % 2 == 1 { 1 } else { 2 };
    }
    Ok(9 - sum % 9)
}

/// 法人番号（13 桁）として正しいか
pub fn is_valid_corporate_number(s: &str) -> bool {
    is_digits(s, Some(13))
        && corporate_number_check_digit(&s[1..]).is_ok_and(|d| d == u32::from(s.as_bytes()[0] - b'0'))
}

/// 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ
pub fn is_valid_invoice_number(s: &str) -> bool {
    s.len() == 14 && s.starts_with('T') && is_valid_corporate_number(&s[1..])
}

// ---- GTIN（JAN など） ----------------------------------------------------

/// GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。
/// `body` は検査用数字を除いた 7・11・12・13 桁。
pub fn gtin_check_digit(body: &str) -> Result<u32, NumberError> {
    gtin_check_digit_body(body)
        .map_err(|e| e.look(crate::number::error_codes::LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT, &[&body]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn gtin_check_digit_body(body: &str) -> Result<u32, NumberError> {
    require_digits(body, None, "GTIN")?;
    let len = body.len();
    if !matches!(len, 7 | 11 | 12 | 13) {
        return Err(NumberError::new("GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）").with_code(ec::BAD_GTIN_LENGTH));
    }
    let mut sum = 0;
    for n in 1..=len {
        let p = digit_from_end(body, n);
        sum += p * if n % 2 == 1 { 3 } else { 1 };
    }
    Ok((10 - sum % 10) % 10)
}

/// GTIN（8・12・13・14 桁）として正しいか
pub fn is_valid_gtin(s: &str) -> bool {
    if !is_digits(s, None) {
        return false;
    }
    let len = s.len();
    if !matches!(len, 8 | 12 | 13 | 14) {
        return false;
    }
    gtin_check_digit(&s[..len - 1]).is_ok_and(|d| d == last_digit(s))
}

// ---- Luhn ---------------------------------------------------------------

/// Luhn（クレジットカード番号など）の検査用数字。`body` は 1 桁以上。
pub fn luhn_check_digit(body: &str) -> Result<u32, NumberError> {
    luhn_check_digit_body(body)
        .map_err(|e| e.look(crate::number::error_codes::LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT, &[&body]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn luhn_check_digit_body(body: &str) -> Result<u32, NumberError> {
    require_digits(body, None, "Luhn")?;
    let len = body.len();
    let mut sum = 0;
    for n in 1..=len {
        let mut x = digit_from_end(body, n);
        if n % 2 == 1 {
            x *= 2;
            if x > 9 {
                x -= 9;
            }
        }
        sum += x;
    }
    Ok((10 - sum % 10) % 10)
}

/// Luhn で正しいか（2 桁以上）
pub fn is_valid_luhn(s: &str) -> bool {
    if !is_digits(s, None) || s.len() < 2 {
        return false;
    }
    luhn_check_digit(&s[..s.len() - 1]).is_ok_and(|d| d == last_digit(s))
}

// ---- 正規化 ---------------------------------------------------------------

/// 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。
pub fn normalize(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    for c in s.chars() {
        if matches!(c, ' ' | '　' | '-' | '‐' | '−' | 'ー' | '－' | '―') {
            continue;
        }
        if ('０'..='９').contains(&c) || ('Ａ'..='Ｚ').contains(&c) || ('ａ'..='ｚ').contains(&c) {
            out.push(char::from_u32(c as u32 - 0xFEE0).unwrap_or(c));
        } else {
            out.push(c);
        }
    }
    out
}
