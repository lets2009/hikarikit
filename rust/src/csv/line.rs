//! 1 件の CSV（`csv.line.*`）。

use crate::com_error_detail::Look;
use crate::csv::error_codes as ec;
use super::*;

/// 項目を書く（区切り・"・CR・LF を含むときは " で囲み、中の " は 2 つにする）。
/// mode: 0 必要なときだけ囲む（Excel と同じ）・1 すべて囲む・2 数字だけと空の項目以外を囲む
pub fn quote_field(s: &str, delim: i64, mode: i64) -> Res<String> {
    quote_field_body(s, delim, mode)
        .map_err(|e| e.look(crate::csv::error_codes::LOOK_LINE_QUOTE_FIELD, &[&s, &delim, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn quote_field_body(s: &str, delim: i64, mode: i64) -> Res<String> {
    quote(s, delim_of(delim)?, mode)
}

/// 表計算で式として実行されうる先頭（= + - @ タブ CR）の前に ' を付ける。allow_numbers なら -12.5 のような数はそのまま
pub fn neutralize_formula(s: &str, allow_numbers: bool) -> Res<String> {
    if s.starts_with(['=', '+', '-', '@', '\t', '\r']) {
        if allow_numbers && is_plain_number(s) {
            return Ok(s.to_string());
        }
        return Ok(format!("'{}", s));
    }
    Ok(s.to_string())
}

/// 1 件の CSV 文字列 → 1 行だけの表。ちょうど 1 件でなければ !PARSE
pub fn parse_record(text: &str, delim: i64) -> Res<Vec<Vec<String>>> {
    parse_record_body(text, delim)
        .map_err(|e| e.look(crate::csv::error_codes::LOOK_LINE_PARSE_RECORD, &[&text, &delim]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_record_body(text: &str, delim: i64) -> Res<Vec<Vec<String>>> {
    let d = delim_of(delim)?;
    let chars: Vec<char> = text.chars().collect();
    let recs = parse_records(&chars, d)?;
    if recs.len() != 1 {
        return Err(parse_err("1 件ではありません").with_code(ec::NOT_ONE_RECORD));
    }
    Ok(recs)
}

/// 1 行だけの表 → 1 件の CSV 文字列（行が 1 つでなければ !INVALID）
pub fn format_record(table: &[Vec<String>], delim: i64, mode: i64) -> Res<String> {
    format_record_body(table, delim, mode)
        .map_err(|e| e.look(crate::csv::error_codes::LOOK_LINE_FORMAT_RECORD, &[&table, &delim, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_record_body(table: &[Vec<String>], delim: i64, mode: i64) -> Res<String> {
    let d = delim_of(delim)?;
    if table.len() != 1 {
        return Err(invalid("1 行ではありません").with_code(ec::NOT_ONE_ROW));
    }
    quote_row(&table[0], d, mode)
}
