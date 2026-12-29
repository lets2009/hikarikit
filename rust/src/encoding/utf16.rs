//! UTF-16（`encoding.utf16.*`）。

use crate::com_error_detail::{Bytes, Look};
use crate::com_error_codes as com;
use super::*;
use crate::encoding::error_codes as ec;

/// 文字列 → UTF-16 のバイト列。endian 0 ビッグ・1 リトル。bom が true なら先頭に BOM（U+FEFF）を付ける
pub fn encode(s: &str, endian: i64, bom: bool) -> Res<Vec<u8>> {
    encode_body(s, endian, bom)
        .map_err(|e| e.look(crate::encoding::error_codes::LOOK_UTF16_ENCODE, &[&s, &endian, &bom]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn encode_body(s: &str, endian: i64, bom: bool) -> Res<Vec<u8>> {
    if endian != 0 && endian != 1 {
        return Err(invalid("バイト順が不正です").with_code(com::BAD_ENUM));
    }
    let mut units: Vec<u32> = Vec::new();
    if bom {
        units.push(0xFEFF);
    }
    for c in s.chars() {
        let mut o = c as u32;
        if o >= 0x10000 {
            o -= 0x10000;
            units.push(0xD800 | (o >> 10));
            units.push(0xDC00 | (o & 0x3FF));
        } else {
            units.push(o);
        }
    }
    let mut out = Vec::with_capacity(units.len() * 2);
    for u in units {
        if endian == 0 {
            out.push((u >> 8) as u8);
            out.push((u & 0xFF) as u8);
        } else {
            out.push((u & 0xFF) as u8);
            out.push((u >> 8) as u8);
        }
    }
    Ok(out)
}

/// UTF-16 のバイト列 → 文字列。対のないサロゲート・奇数の長さは !INVALID@バイト位置。
/// endian 2 は先頭の BOM で判定して取り除く（無ければ !INVALID@0）
pub fn decode(d: &[u8], endian: i64) -> Res<String> {
    decode_body(d, endian).map_err(|e| e.look(crate::encoding::error_codes::LOOK_UTF16_DECODE, &[&Bytes(d), &endian]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn decode_body(d: &[u8], endian: i64) -> Res<String> {
    if !(0..=2).contains(&endian) {
        return Err(invalid("バイト順が不正です").with_code(com::BAD_ENUM));
    }
    let mut endian = endian;
    let mut start = 0;
    if endian == 2 {
        if d.len() >= 2 && d[0] == 0xFE && d[1] == 0xFF {
            endian = 0;
        } else if d.len() >= 2 && d[0] == 0xFF && d[1] == 0xFE {
            endian = 1;
        } else {
            return Err(bad_at(ec::NO_BOM, 0));
        }
        start = 2;
    }
    let unit = |i: usize| -> u32 {
        if endian == 0 {
            (d[i] as u32) << 8 | d[i + 1] as u32
        } else {
            (d[i + 1] as u32) << 8 | d[i] as u32
        }
    };
    let n = d.len();
    let mut out = String::new();
    let mut i = start;
    while i < n {
        if i + 1 >= n {
            return Err(bad_at(ec::BAD_UTF16, i));
        }
        let u = unit(i);
        match u {
            0xD800..=0xDBFF => {
                if i + 3 >= n {
                    return Err(bad_at(ec::BAD_UTF16, i));
                }
                let v = unit(i + 2);
                if !(0xDC00..=0xDFFF).contains(&v) {
                    return Err(bad_at(ec::BAD_UTF16, i));
                }
                out.push(char::from_u32(0x10000 + ((u - 0xD800) << 10) + (v - 0xDC00)).unwrap_or('\u{FFFD}'));
                i += 4;
            }
            0xDC00..=0xDFFF => return Err(bad_at(ec::BAD_UTF16, i)),
            _ => {
                out.push(char::from_u32(u).unwrap_or('\u{FFFD}'));
                i += 2;
            }
        }
    }
    Ok(out)
}
