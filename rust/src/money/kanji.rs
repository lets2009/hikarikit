//! 数を漢数字・大字で書く。0 以上 1 京（10^16）未満。
//!
//! - 漢数字: 12345 → 一万二千三百四十五（十・百・千の前の 一 は書かない。万・億・兆の前は書く）
//! - 大字: 12345 → 壱万弐千参百四拾五（壱 弐 参 拾 を使い、十・百・千の前の 1 も書く。書き換えを防ぐため）

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::money::error_codes as ec;
use super::error::MoneyError;

const DIGITS: [char; 10] = ['〇', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
const GROUP_UNITS: [&str; 4] = ["", "万", "億", "兆"];
const MAX: i64 = 10_000_000_000_000_000;

/// 漢数字。0 は「零」
pub fn to_kanji(n: i64) -> Result<String, MoneyError> {
    to_kanji_body(n).map_err(|e| e.look(crate::money::error_codes::LOOK_KANJI_NUMBERS_TO_KANJI, &[&n]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn to_kanji_body(n: i64) -> Result<String, MoneyError> {
    build(n, false)
}

/// 大字（壱 弐 参 拾）。0 は「零」
pub fn to_daiji(n: i64) -> Result<String, MoneyError> {
    to_daiji_body(n).map_err(|e| e.look(crate::money::error_codes::LOOK_KANJI_NUMBERS_TO_DAIJI, &[&n]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn to_daiji_body(n: i64) -> Result<String, MoneyError> {
    build(n, true)
}

/// 領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上）
pub fn receipt_amount(n: i64) -> Result<String, MoneyError> {
    receipt_amount_body(n).map_err(|e| e.look(crate::money::error_codes::LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT, &[&n]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn receipt_amount_body(n: i64) -> Result<String, MoneyError> {
    if n <= 0 || n >= MAX {
        return Err(MoneyError::new("金額が範囲外です（1 以上 1 京未満）").with_code(ec::RECEIPT_AMOUNT_OUT_OF_RANGE));
    }
    Ok(format!("金{}円也", to_daiji(n)?))
}

/// 3 桁区切り（-1234567 → -1,234,567）
pub fn with_commas(n: i64) -> Result<String, MoneyError> {
    with_commas_body(n).map_err(|e| e.look(crate::money::error_codes::LOOK_KANJI_NUMBERS_WITH_COMMAS, &[&n]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn with_commas_body(n: i64) -> Result<String, MoneyError> {
    if n == i64::MIN {
        return Err(MoneyError::new("範囲外です").with_code(com::INT64_MIN));
    }
    let s = n.unsigned_abs().to_string();
    let mut out = String::new();
    if n < 0 {
        out.push('-');
    }
    let first = match s.len() % 3 {
        0 => 3,
        r => r,
    };
    out.push_str(&s[..first]);
    let mut i = first;
    while i < s.len() {
        out.push(',');
        out.push_str(&s[i..i + 3]);
        i += 3;
    }
    Ok(out)
}

fn build(n: i64, daiji: bool) -> Result<String, MoneyError> {
    if !(0..MAX).contains(&n) {
        return Err(MoneyError::new("範囲外です（0 以上 1 京未満）").with_code(ec::KANJI_OUT_OF_RANGE));
    }
    if n == 0 {
        return Ok("零".to_string());
    }
    let pow: [i64; 4] = [1, 10_000, 100_000_000, 1_000_000_000_000];
    let vals = [1000, 100, 10, 1];
    let units = ["千", "百", "十", ""];
    let mut out = String::new();
    for gi in (0..4).rev() {
        let g = (n / pow[gi] % 10_000) as usize;
        if g == 0 {
            continue;
        }
        for k in 0..4 {
            let d = g / vals[k] % 10;
            if d == 0 {
                continue;
            }
            if !(d == 1 && k < 3 && !daiji) {
                out.push(digit(d, daiji));
            }
            out.push_str(if daiji && k == 2 { "拾" } else { units[k] });
        }
        out.push_str(GROUP_UNITS[gi]);
    }
    Ok(out)
}

fn digit(d: usize, daiji: bool) -> char {
    if daiji {
        match d {
            1 => return '壱',
            2 => return '弐',
            3 => return '参',
            _ => {}
        }
    }
    DIGITS[d]
}
