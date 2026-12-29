//! 電話番号・郵便番号の整形。
//!
//! 電話番号の固定電話の区切り（市外局番の長さ）は、総務省「電気通信番号指定状況」の
//! 固定電話（0AB～J 番号）のデータによる。元データで市外局番が決まらない番号
//! （まだ使われていない番号の範囲など）はエラーにする。

use crate::com_error_detail::Look;
use crate::number::error_codes as ec;
use super::check_digits::normalize;
use super::phone_area_table::RULES;
use super::NumberError;
use std::collections::HashMap;
use std::sync::OnceLock;

fn rules() -> &'static HashMap<&'static str, usize> {
    static R: OnceLock<HashMap<&'static str, usize>> = OnceLock::new();
    R.get_or_init(|| {
        RULES
            .split(';')
            .filter_map(|r| {
                let (k, v) = r.split_once('=')?;
                Some((k, v.parse().ok()?))
            })
            .collect()
    })
}

/// 電話番号をハイフン区切りにする。
///
/// - 受け付ける形: `03-1234-5678` / `0312345678` / `(03)1234-5678` / `０３－１２３４－５６７８` / `+81-3-1234-5678` など
///   （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）
/// - 固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）
/// - 携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678
/// - 0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567
///
/// 上のどれにも当たらないものは [`NumberError`]。
pub fn format_phone(s: &str) -> Result<String, NumberError> {
    format_phone_body(s).map_err(|e| e.look(crate::number::error_codes::LOOK_PHONE_NUMBERS_FORMAT_PHONE, &[&s]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_phone_body(s: &str) -> Result<String, NumberError> {
    let d = match phone_digits(s) {
        Some(d) if d.starts_with('0') => d,
        _ => return Err(invalid().with_code(ec::CANNOT_FORMAT_PHONE)),
    };
    let n = d.len();
    if n == 11 && d.starts_with("0800") {
        return Ok(format!("{}-{}-{}", &d[..4], &d[4..7], &d[7..]));
    }
    if n == 11 {
        let p3 = &d[..3];
        if matches!(p3, "070" | "080" | "090" | "060" | "050" | "020") {
            return Ok(format!("{}-{}-{}", p3, &d[3..7], &d[7..]));
        }
    }
    if n == 10 {
        let p4 = &d[..4];
        if matches!(p4, "0120" | "0570" | "0990" | "0180") {
            return Ok(format!("{}-{}-{}", p4, &d[4..7], &d[7..]));
        }
        if d.as_bytes()[1] != b'0' {
            for k in (2..=6).rev() {
                if let Some(&len) = rules().get(&d[..k]) {
                    return Ok(format!("{}-{}-{}", &d[..len], &d[len..6], &d[6..]));
                }
            }
        }
    }
    Err(invalid().with_code(ec::CANNOT_FORMAT_PHONE))
}

/// 電話番号として整形できれば true
pub fn is_valid_phone(s: &str) -> bool {
    format_phone(s).is_ok()
}

/// 数字だけにする（+81 は 0 に）。使えない文字があれば `None`
fn phone_digits(s: &str) -> Option<String> {
    let mut d = String::new();
    for mut c in s.chars() {
        if ('０'..='９').contains(&c) {
            c = char::from_u32(c as u32 - 0xFEE0).unwrap_or(c);
        } else if c == '＋' {
            c = '+';
        }
        if c.is_ascii_digit() || c == '+' {
            d.push(c);
        } else if !" 　-‐−ー－―()（）.".contains(c) {
            return None;
        }
    }
    if let Some(rest) = d.strip_prefix("+81") {
        d = format!("0{}", rest);
    }
    if d.contains('+') {
        None
    } else {
        Some(d)
    }
}

/// 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
/// 7 桁でなければ [`NumberError`]（実在するかは確かめない）。
pub fn format_postal_code(s: &str) -> Result<String, NumberError> {
    format_postal_code_body(s)
        .map_err(|e| e.look(crate::number::error_codes::LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE, &[&s]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_postal_code_body(s: &str) -> Result<String, NumberError> {
    let t = s.trim_matches(|c| c == ' ' || c == '　');
    let t = t.strip_prefix('〒').unwrap_or(t);
    let t = normalize(t);
    if t.chars().count() != 7 || !t.bytes().all(|b| b.is_ascii_digit()) {
        return Err(invalid().with_code(ec::CANNOT_FORMAT_POSTAL));
    }
    Ok(format!("{}-{}", &t[..3], &t[3..]))
}

fn invalid() -> NumberError {
    NumberError::new("整形できない番号です")
}
