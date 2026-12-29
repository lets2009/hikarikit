//! 利用者の変換表（`encoding.custom.*`）。

use crate::com_error_detail::{Bytes, Look};
use super::codec::parse_custom;
use super::*;

/// 表を読んで検査し、変換の項目数（so・si を除く）を返す
pub fn check_table(table: &str) -> Res<i64> {
    check_table_body(table).map_err(|e| e.look(crate::encoding::error_codes::LOOK_CUSTOM_CHECK_TABLE, &[&table]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn check_table_body(table: &str) -> Res<i64> {
    parse_custom(table)?;
    if table.is_empty() {
        return Ok(0);
    }
    Ok(table
        .split(';')
        .filter(|it| !it.starts_with("so=") && !it.starts_with("si="))
        .count() as i64)
}

/// 文字列 → バイト列。on_error 0 エラー・1 代わりの文字（3F）・2 読み飛ばす
pub fn encode(s: &str, table: &str, on_error: i64) -> Res<Vec<u8>> {
    encode_body(s, table, on_error)
        .map_err(|e| e.look(crate::encoding::error_codes::LOOK_CUSTOM_ENCODE, &[&s, &table, &on_error]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn encode_body(s: &str, table: &str, on_error: i64) -> Res<Vec<u8>> {
    let c = parse_custom(table)?;
    check_range(on_error, 0, 2, "変換できない文字の扱いが不正です")?;
    let cs: Vec<char> = s.chars().collect();
    c.encode(&cs, on_error)
}

/// バイト列 → 文字列。on_error 0 エラー・1 U+FFFD・2 読み飛ばす
pub fn decode(data: &[u8], table: &str, on_error: i64) -> Res<String> {
    decode_body(data, table, on_error)
        .map_err(|e| e.look(crate::encoding::error_codes::LOOK_CUSTOM_DECODE, &[&Bytes(data), &table, &on_error]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn decode_body(data: &[u8], table: &str, on_error: i64) -> Res<String> {
    let c = parse_custom(table)?;
    check_range(on_error, 0, 2, "読めないバイトの扱いが不正です")?;
    c.decode(data, on_error)
}
