//! ゾーン 10 進（`decimal_format.zoned.*`）。

use crate::com_error_detail::{Bytes, Look};
use crate::decimal_format::error_codes as ec;
use super::*;
use crate::bizcore::{check_long_arg, parse_err};

const MAX_ZONED_BYTES: usize = 31;
const POS_LETTERS: &[u8] = b"{ABCDEFGHI";
const NEG_LETTERS: &[u8] = b"}JKLMNOPQR";

fn zoned_read(data: &[u8], style: i64, signed: bool) -> Result<(String, bool), &'static str> {
    if data.is_empty() {
        return Err(ec::EMPTY_DATA);
    }
    let mut digs = String::new();
    let mut neg = false;
    for (i, &b) in data.iter().enumerate() {
        let last = i == data.len() - 1;
        let d: u8;
        match style {
            0 | 1 => {
                let (z, dd) = (b >> 4, b & 15);
                if dd > 9 {
                    return Err(ec::BAD_DIGIT_BYTE);
                }
                d = dd;
                if !last || !signed {
                    if z != 0xF {
                        return Err(ec::BAD_DIGIT_BYTE);
                    }
                } else {
                    let (n, ok) = if style == 0 {
                        match z {
                            0xC | 0xF => (false, true),
                            0xD => (true, true),
                            _ => (false, false),
                        }
                    } else {
                        match z {
                            0xA | 0xC | 0xE | 0xF => (false, true),
                            0xB | 0xD => (true, true),
                            _ => (false, false),
                        }
                    };
                    if !ok {
                        return Err(ec::BAD_SIGN);
                    }
                    neg = n;
                }
            }
            2 => {
                if (0x30..=0x39).contains(&b) {
                    d = b - 0x30;
                } else if last && signed && (0x70..=0x79).contains(&b) {
                    d = b - 0x70;
                    neg = true;
                } else {
                    return Err(ec::BAD_DIGIT_BYTE);
                }
            }
            _ => {
                if last && signed {
                    if let Some(p) = POS_LETTERS.iter().position(|&x| x == b) {
                        d = p as u8;
                    } else {
                        d = NEG_LETTERS.iter().position(|&x| x == b).ok_or(ec::BAD_SIGN)? as u8;
                        neg = true;
                    }
                } else if (0x30..=0x39).contains(&b) {
                    d = b - 0x30;
                } else {
                    return Err(ec::BAD_DIGIT_BYTE);
                }
            }
        }
        digs.push((b'0' + d) as char);
    }
    Ok((digs, neg))
}

/// 値をゾーン 10 進にする。style: 0 EBCDIC（F0〜F9・符号は最後のゾーン C/D/F）・1 EBCDIC 拡張・2 ASCII（負は 0x70〜0x79）・
/// 3 ASCII の文字の符号（正 { A〜I・負 } J〜R）。positive_sign は EBCDIC だけ（0 C・1 F）
pub fn encode(value: i64, digits: i64, signed: bool, style: i64, positive_sign: i64, overflow: i64) -> Res<Vec<u8>> {
    encode_body(value, digits, signed, style, positive_sign, overflow)
        .map_err(|e| e.look(crate::decimal_format::error_codes::LOOK_ZONED_ENCODE, &[&value, &digits, &signed, &style, &positive_sign, &overflow]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn encode_body(value: i64, digits: i64, signed: bool, style: i64, positive_sign: i64, overflow: i64) -> Res<Vec<u8>> {
    check_enum(style, 4)?;
    check_enum(positive_sign, 2)?;
    check_enum(overflow, 2)?;
    check_long_arg(value)?;
    let digits = check_digits(digits)?;
    let (a, neg) = store_magnitude(value, digits, signed, overflow)?;
    let ds = pad_digits(a, digits);
    let mut out = Vec::with_capacity(digits);
    let ebcdic = style == 0 || style == 1;
    for (i, c) in ds.bytes().enumerate() {
        let d = c - b'0';
        let last = i == digits - 1;
        if ebcdic {
            let mut zone = 0xFu8;
            if last && signed {
                zone = if neg {
                    0xD
                } else if positive_sign == 0 {
                    0xC
                } else {
                    0xF
                };
            }
            out.push(zone * 16 + d);
        } else if style == 2 {
            let base = if last && signed && neg { 0x70 } else { 0x30 };
            out.push(base + d);
        } else if last && signed {
            out.push(if neg { NEG_LETTERS[d as usize] } else { POS_LETTERS[d as usize] });
        } else {
            out.push(0x30 + d);
        }
    }
    Ok(out)
}

/// ゾーン 10 進を読む。読めなければ !PARSE。31 バイトを超える・18 桁を超える値は !RANGE
pub fn decode(data: &[u8], style: i64, signed: bool) -> Res<i64> {
    decode_body(data, style, signed)
        .map_err(|e| e.look(crate::decimal_format::error_codes::LOOK_ZONED_DECODE, &[&Bytes(data), &style, &signed]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn decode_body(data: &[u8], style: i64, signed: bool) -> Res<i64> {
    check_enum(style, 4)?;
    let (digits, neg) = zoned_read(data, style, signed).map_err(|c| parse_err("読み取れません").with_code(c))?;
    if data.len() > MAX_ZONED_BYTES {
        return Err(range_msg("バイト数が多すぎます").with_code(ec::TOO_MANY_BYTES));
    }
    let v = digits_to_int(&digits)?;
    Ok(if neg { -v } else { v })
}

/// ゾーン 10 進として正しいか。形が読めなければ偽。style の番号の誤りは !INVALID
pub fn is_valid(data: &[u8], style: i64, signed: bool) -> Res<bool> {
    is_valid_body(data, style, signed)
        .map_err(|e| e.look(crate::decimal_format::error_codes::LOOK_ZONED_IS_VALID, &[&Bytes(data), &style, &signed]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_valid_body(data: &[u8], style: i64, signed: bool) -> Res<bool> {
    check_enum(style, 4)?;
    Ok(zoned_read(data, style, signed).is_ok())
}
