//! UTF-8（`encoding.utf8.*`）。

use crate::com_error_detail::{Bytes, Look};
use super::*;
use crate::encoding::error_codes as ec;

/// 厳密な UTF-8（最短形のみ・サロゲート・U+10FFFF 超は不可）。誤りは !INVALID@不正な並びの先頭のバイト位置
fn utf8_decode(d: &[u8]) -> Res<String> {
    let mut out = String::new();
    let n = d.len();
    let mut i = 0;
    while i < n {
        let b = d[i] as u32;
        if b < 0x80 {
            out.push(b as u8 as char);
            i += 1;
            continue;
        }
        let (need, lo, hi): (usize, u8, u8) = match b {
            0xC2..=0xDF => (1, 0x80, 0xBF),
            0xE0 => (2, 0xA0, 0xBF),
            0xE1..=0xEC | 0xEE | 0xEF => (2, 0x80, 0xBF),
            0xED => (2, 0x80, 0x9F),
            0xF0 => (3, 0x90, 0xBF),
            0xF1..=0xF3 => (3, 0x80, 0xBF),
            0xF4 => (3, 0x80, 0x8F),
            _ => return Err(bad_at(ec::BAD_UTF8, i)),
        };
        if i + need >= n {
            return Err(bad_at(ec::BAD_UTF8, i));
        }
        if !(lo <= d[i + 1] && d[i + 1] <= hi) {
            return Err(bad_at(ec::BAD_UTF8, i));
        }
        for k in 2..=need {
            if !(0x80..=0xBF).contains(&d[i + k]) {
                return Err(bad_at(ec::BAD_UTF8, i));
            }
        }
        let o = match need {
            1 => (b & 0x1F) << 6 | (d[i + 1] & 0x3F) as u32,
            2 => (b & 0x0F) << 12 | ((d[i + 1] & 0x3F) as u32) << 6 | (d[i + 2] & 0x3F) as u32,
            _ => {
                (b & 0x07) << 18
                    | ((d[i + 1] & 0x3F) as u32) << 12
                    | ((d[i + 2] & 0x3F) as u32) << 6
                    | (d[i + 3] & 0x3F) as u32
            }
        };
        out.push(char::from_u32(o).unwrap_or('\u{FFFD}'));
        i += need + 1;
    }
    Ok(out)
}

/// 文字列 → UTF-8 のバイト列（BOM は付けない）
pub fn encode(s: &str) -> Res<Vec<u8>> {
    Ok(s.as_bytes().to_vec())
}

/// UTF-8 のバイト列 → 文字列。最短形でない・サロゲート・U+10FFFF 超は !INVALID@不正な並びの先頭のバイト位置。BOM は残す
pub fn decode(data: &[u8]) -> Res<String> {
    decode_body(data).map_err(|e| e.look(crate::encoding::error_codes::LOOK_UTF8_DECODE, &[&Bytes(data)]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn decode_body(data: &[u8]) -> Res<String> {
    utf8_decode(data)
}

/// UTF-8 として正しいか
pub fn is_valid(data: &[u8]) -> Res<bool> {
    Ok(utf8_decode(data).is_ok())
}
