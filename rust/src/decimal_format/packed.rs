//! パック 10 進（COMP-3。`decimal_format.packed.*`）。

use crate::com_error_detail::{Bytes, Look};
use crate::decimal_format::error_codes as ec;
use super::*;
use crate::bizcore::parse_err;

const MAX_PACKED_BYTES: usize = 16; // 読み取りで受けるバイト数（31 桁＋符号）

/// 符号の半バイト → (負か, 有効か)
fn packed_sign(sign: u8, style: i64, signed: bool) -> (bool, bool) {
    if style == 2 {
        // GnuCOBOL: D なら負、それ以外はすべて正
        return (sign == 0xD, true);
    }
    if !signed {
        // 符号なし: F だけ
        return (false, sign == 0xF);
    }
    if style == 0 {
        // IBM NOPFD: C・D・F
        return match sign {
            0xC | 0xF => (false, true),
            0xD => (true, true),
            _ => (false, false),
        };
    }
    // IBM ALT: A〜F
    match sign {
        0xA | 0xC | 0xE | 0xF => (false, true),
        0xB | 0xD => (true, true),
        _ => (false, false),
    }
}

/// (絶対値の桁の文字列, 負か)。形が読めなければ None（!PARSE）
fn packed_read(data: &[u8], style: i64, signed: bool) -> Result<(String, bool), &'static str> {
    if data.is_empty() {
        return Err(ec::EMPTY_DATA);
    }
    let mut nib = Vec::with_capacity(data.len() * 2);
    for &b in data {
        nib.push(b >> 4);
        nib.push(b & 15);
    }
    let (last, body) = nib.split_last().ok_or(ec::EMPTY_DATA)?;
    let mut digits = String::new();
    for &d in body {
        if d > 9 {
            return Err(ec::BAD_DIGIT_BYTE);
        }
        digits.push((b'0' + d) as char);
    }
    let (neg, ok) = packed_sign(*last, style, signed);
    if !ok {
        return Err(ec::BAD_SIGN);
    }
    Ok((digits, neg))
}

/// 値をパック 10 進にする。positive_sign: 0 は C・1 は F（符号つきの正）。overflow: 0 は入らなければ !RANGE・1 は桁数で上位を切り捨てる。
/// 符号なしは符号の半バイトが F
pub fn encode(value: i64, digits: i64, signed: bool, positive_sign: i64, overflow: i64) -> Res<Vec<u8>> {
    encode_body(value, digits, signed, positive_sign, overflow)
        .map_err(|e| e.look(crate::decimal_format::error_codes::LOOK_PACKED_ENCODE, &[&value, &digits, &signed, &positive_sign, &overflow]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn encode_body(value: i64, digits: i64, signed: bool, positive_sign: i64, overflow: i64) -> Res<Vec<u8>> {
    check_enum(positive_sign, 2)?;
    check_enum(overflow, 2)?;
    crate::bizcore::check_long_arg(value)?;
    let digits = check_digits(digits)?;
    let (a, neg) = store_magnitude(value, digits, signed, overflow)?;
    let sign: u8 = if !signed {
        0xF
    } else if neg {
        0xD
    } else if positive_sign == 0 {
        0xC
    } else {
        0xF
    };
    let mut nibbles: Vec<u8> = pad_digits(a, digits).bytes().map(|b| b - b'0').collect();
    if digits % 2 == 0 {
        nibbles.insert(0, 0);
    }
    nibbles.push(sign);
    Ok(nibbles.chunks(2).map(|p| (p[0] << 4) | p[1]).collect())
}

/// パック 10 進を読む。style: 0 IBM（C・D・F）・1 IBM 拡張（A〜F）・2 GnuCOBOL（D だけ負）。
/// 読めなければ !PARSE。16 バイトを超える・18 桁を超える値は !RANGE
pub fn decode(data: &[u8], style: i64, signed: bool) -> Res<i64> {
    decode_body(data, style, signed)
        .map_err(|e| e.look(crate::decimal_format::error_codes::LOOK_PACKED_DECODE, &[&Bytes(data), &style, &signed]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn decode_body(data: &[u8], style: i64, signed: bool) -> Res<i64> {
    check_enum(style, 3)?;
    let (digits, neg) = packed_read(data, style, signed).map_err(|c| parse_err("読み取れません").with_code(c))?;
    if data.len() > MAX_PACKED_BYTES {
        return Err(range_msg("バイト数が多すぎます").with_code(ec::TOO_MANY_BYTES));
    }
    let v = digits_to_int(&digits)?;
    Ok(if neg { -v } else { v })
}

/// パック 10 進として正しいか（数値クラステスト）。形が読めなければ偽。style の番号の誤りは !INVALID
pub fn is_valid(data: &[u8], style: i64, signed: bool) -> Res<bool> {
    is_valid_body(data, style, signed)
        .map_err(|e| e.look(crate::decimal_format::error_codes::LOOK_PACKED_IS_VALID, &[&Bytes(data), &style, &signed]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_valid_body(data: &[u8], style: i64, signed: bool) -> Res<bool> {
    check_enum(style, 3)?;
    Ok(packed_read(data, style, signed).is_ok())
}
