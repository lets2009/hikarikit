//! EBCDIC（日本語。`encoding.ebcdic.*`）。

use crate::com_error_detail::{Bytes, Look};
use super::codec::ebcdic_codec;
use super::*;

/// 文字列 → EBCDIC のバイト列。ccsid は 37・290・930・939・1390・1399。on_error 0 エラー（!INVALID@位置）・1 代わりの文字（3F）・2 読み飛ばす
pub fn encode(s: &str, ccsid: i64, on_error: i64) -> Res<Vec<u8>> {
    encode_body(s, ccsid, on_error)
        .map_err(|e| e.look(crate::encoding::error_codes::LOOK_EBCDIC_ENCODE, &[&s, &ccsid, &on_error]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn encode_body(s: &str, ccsid: i64, on_error: i64) -> Res<Vec<u8>> {
    let c = ebcdic_codec(ccsid)?;
    check_range(on_error, 0, 2, "変換できない文字の扱いが不正です")?;
    let cs: Vec<char> = s.chars().collect();
    c.encode(&cs, on_error)
}

/// EBCDIC のバイト列 → 文字列。on_error 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす
pub fn decode(data: &[u8], ccsid: i64, on_error: i64) -> Res<String> {
    decode_body(data, ccsid, on_error)
        .map_err(|e| e.look(crate::encoding::error_codes::LOOK_EBCDIC_DECODE, &[&Bytes(data), &ccsid, &on_error]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn decode_body(data: &[u8], ccsid: i64, on_error: i64) -> Res<String> {
    let c = ebcdic_codec(ccsid)?;
    check_range(on_error, 0, 2, "読めないバイトの扱いが不正です")?;
    c.decode(data, on_error)
}

/// 変換できない最初の文字の位置。無ければ -1
pub fn find_unconvertible(s: &str, ccsid: i64) -> Res<i64> {
    find_unconvertible_body(s, ccsid)
        .map_err(|e| e.look(crate::encoding::error_codes::LOOK_EBCDIC_FIND_UNCONVERTIBLE, &[&s, &ccsid]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn find_unconvertible_body(s: &str, ccsid: i64) -> Res<i64> {
    let c = ebcdic_codec(ccsid)?;
    let rs: Vec<char> = s.chars().collect();
    let mut i = 0;
    while i < rs.len() {
        match c.find(&rs, i) {
            None => return Ok(i as i64),
            Some((length, _, _)) => i += length,
        }
    }
    Ok(-1)
}

/// EBCDIC として読めるか（シフトの閉じ忘れも誤り）
pub fn is_valid(data: &[u8], ccsid: i64) -> Res<bool> {
    is_valid_body(data, ccsid)
        .map_err(|e| e.look(crate::encoding::error_codes::LOOK_EBCDIC_IS_VALID, &[&Bytes(data), &ccsid]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_valid_body(data: &[u8], ccsid: i64) -> Res<bool> {
    let c = ebcdic_codec(ccsid)?;
    Ok(c.decode(data, 0).is_ok())
}
