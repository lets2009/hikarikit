//! CSV 全体（`csv.sheet.*`）。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::csv::error_codes as ec;
use super::*;

/// CSV 全体 → 表。drop_bom が true なら先頭の BOM を読み飛ばす。閉じていない引用符などは !PARSE
pub fn parse(text: &str, delim: i64, drop_bom: bool) -> Res<Vec<Vec<String>>> {
    parse_body(text, delim, drop_bom)
        .map_err(|e| e.look(crate::csv::error_codes::LOOK_SHEET_PARSE, &[&text, &delim, &drop_bom]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_body(text: &str, delim: i64, drop_bom: bool) -> Res<Vec<Vec<String>>> {
    sheet_parse(text, delim, drop_bom)
}

/// 表 → CSV 全体。newline 0 CRLF・1 LF・2 CR。flags 1 先頭に BOM・2 最後の行にも改行（0〜3）
pub fn format(table: &[Vec<String>], delim: i64, newline: i64, mode: i64, flags: i64) -> Res<String> {
    format_body(table, delim, newline, mode, flags)
        .map_err(|e| e.look(crate::csv::error_codes::LOOK_SHEET_FORMAT, &[&table, &delim, &newline, &mode, &flags]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_body(table: &[Vec<String>], delim: i64, newline: i64, mode: i64, flags: i64) -> Res<String> {
    let d = delim_of(delim)?;
    if !(0..=2).contains(&newline) {
        return Err(invalid("改行の番号が不正です").with_code(com::BAD_ENUM));
    }
    if !(0..=3).contains(&flags) {
        return Err(invalid("flags が不正です").with_code(ec::BAD_FLAGS));
    }
    let nl = NEWLINES[newline as usize];
    let mut rows = Vec::with_capacity(table.len());
    for row in table {
        rows.push(quote_row(row, d, mode)?);
    }
    let mut body = rows.join(nl);
    if flags & 2 != 0 && !table.is_empty() {
        body.push_str(nl);
    }
    if flags & 1 != 0 {
        return Ok(format!("{}{}", BOM, body));
    }
    Ok(body)
}

/// 区切り（0〜3）を推定する（引用符の外の、最初の行で数えた個数が最大のもの。同数は番号の小さい方）
pub fn detect_delimiter(text: &str) -> Res<i64> {
    let all: Vec<char> = text.chars().collect();
    let rs: &[char] = if !all.is_empty() && all[0] == BOM { &all[1..] } else { &all };
    let mut counts = [0usize; 4];
    let mut inq = false;
    let mut i = 0;
    while i < rs.len() {
        let c = rs[i];
        if c == '"' {
            if inq && i + 1 < rs.len() && rs[i + 1] == '"' {
                i += 2;
                continue;
            }
            inq = !inq;
        } else if !inq {
            if c == '\r' || c == '\n' {
                if counts.iter().any(|&x| x > 0) {
                    break;
                }
            } else {
                for (k, &dc) in DELIMS.iter().enumerate() {
                    if c == dc {
                        counts[k] += 1;
                    }
                }
            }
        }
        i += 1;
    }
    let (mut best, mut bc) = (0usize, counts[0]);
    for (k, &cnt) in counts.iter().enumerate().skip(1) {
        if cnt > bc {
            best = k;
            bc = cnt;
        }
    }
    Ok(best as i64)
}

/// 件数（BOM は読み飛ばす）
pub fn record_count(text: &str, delim: i64) -> Res<i64> {
    record_count_body(text, delim)
        .map_err(|e| e.look(crate::csv::error_codes::LOOK_SHEET_RECORD_COUNT, &[&text, &delim]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn record_count_body(text: &str, delim: i64) -> Res<i64> {
    Ok(sheet_parse(text, delim, true)?.len() as i64)
}

fn column_counts_of(text: &str, delim: i64) -> Res<Vec<usize>> {
    Ok(sheet_parse(text, delim, true)?.iter().map(|r| r.len()).collect())
}

/// 各行の項目の数
pub fn column_counts(text: &str, delim: i64) -> Res<Vec<i64>> {
    column_counts_body(text, delim)
        .map_err(|e| e.look(crate::csv::error_codes::LOOK_SHEET_COLUMN_COUNTS, &[&text, &delim]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn column_counts_body(text: &str, delim: i64) -> Res<Vec<i64>> {
    Ok(column_counts_of(text, delim)?.into_iter().map(|x| x as i64).collect())
}

/// 項目の数が違う最初の行（1 始まり）。全部同じなら 0。expected 0 は 1 行目に合わせる。負は !INVALID
pub fn check_columns(text: &str, delim: i64, expected: i64) -> Res<i64> {
    check_columns_body(text, delim, expected)
        .map_err(|e| e.look(crate::csv::error_codes::LOOK_SHEET_CHECK_COLUMNS, &[&text, &delim, &expected]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn check_columns_body(text: &str, delim: i64, expected: i64) -> Res<i64> {
    if expected < 0 {
        return Err(invalid("項目の数が負です").with_code(ec::NEGATIVE_COLUMN_COUNT));
    }
    let counts = column_counts_of(text, delim)?;
    if counts.is_empty() {
        return Ok(0);
    }
    let want = if expected != 0 { expected } else { counts[0] as i64 };
    for (i, &c) in counts.iter().enumerate() {
        if c as i64 != want {
            return Ok(i as i64 + 1);
        }
    }
    Ok(0)
}

/// row 行目（1 始まり）・col 列目の項目。範囲の外は None（`!NULL`）。row・col が 1 未満は !INVALID
pub fn get_cell(text: &str, delim: i64, row: i64, col: i64) -> Res<Option<String>> {
    get_cell_body(text, delim, row, col)
        .map_err(|e| e.look(crate::csv::error_codes::LOOK_SHEET_GET_CELL, &[&text, &delim, &row, &col]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn get_cell_body(text: &str, delim: i64, row: i64, col: i64) -> Res<Option<String>> {
    if row < 1 || col < 1 {
        return Err(invalid("行・列は 1 以上です").with_code(ec::ROW_COL_TOO_SMALL));
    }
    let recs = sheet_parse(text, delim, true)?;
    if row > recs.len() as i64 || col > recs[(row - 1) as usize].len() as i64 {
        return Ok(None);
    }
    Ok(Some(recs[(row - 1) as usize][(col - 1) as usize].clone()))
}
