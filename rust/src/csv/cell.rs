//! Excel の列名・セル番地（`csv.cell.*`）。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::csv::error_codes as ec;
use super::*;

fn col_num(letters: &str) -> Res<i64> {
    let mut v: i64 = 0;
    for c in letters.bytes() {
        let c = c.to_ascii_uppercase();
        v = v * 26 + (c - 64) as i64;
        if v > MAX_COL {
            return Err(range_msg("列が XFD を超えています").with_code(ec::COLUMN_BEYOND_XFD));
        }
    }
    Ok(v)
}

fn is_letters(s: &str) -> bool {
    !s.is_empty() && s.bytes().all(|c| c.is_ascii_alphabetic())
}

fn col_name(n: i64) -> Res<String> {
    if n < 1 {
        return Err(invalid("列番号は 1 以上です").with_code(ec::COLUMN_NUMBER_TOO_SMALL));
    }
    if n > MAX_COL {
        return Err(range_msg("列番号が 16384 を超えています").with_code(ec::COLUMN_BEYOND_XFD));
    }
    let mut out = Vec::new();
    let mut k = n;
    while k > 0 {
        let r = (k - 1) % 26;
        k = (k - 1) / 26;
        out.push((65 + r) as u8 as char);
    }
    out.reverse();
    Ok(out.into_iter().collect())
}

fn ref_of(s: &str) -> Res<(i64, i64)> {
    let rs: Vec<char> = s.chars().collect();
    let mut i = 0;
    if !rs.is_empty() && rs[0] == '$' {
        i = 1;
    }
    let mut j = i;
    while j < rs.len() && rs[j].is_ascii_alphabetic() {
        j += 1;
    }
    let letters: String = rs[i..j].iter().collect();
    if letters.is_empty() {
        return Err(invalid("列の英字がありません").with_code(ec::BAD_COLUMN_NAME));
    }
    if j < rs.len() && rs[j] == '$' {
        j += 1;
    }
    let dg: String = rs[j..].iter().collect();
    if dg.is_empty() || !digits(&dg) || dg.starts_with('0') {
        return Err(invalid("行番号が不正です").with_code(ec::BAD_ROW_NUMBER));
    }
    let col = col_num(&letters)?;
    if dg.len() > 7 {
        return Err(range_msg("行が 1048576 を超えています").with_code(ec::ROW_BEYOND_LIMIT));
    }
    let row: i64 = dg.parse().unwrap_or(0);
    if row > MAX_ROW {
        return Err(range_msg("行が 1048576 を超えています").with_code(ec::ROW_BEYOND_LIMIT));
    }
    Ok((col, row))
}

/// 列名 → 列番号（A=1・XFD=16384。大文字小文字は区別しない）。英字以外は !INVALID・XFD を超えると !RANGE
pub fn column_to_number(letters: &str) -> Res<i64> {
    column_to_number_body(letters)
        .map_err(|e| e.look(crate::csv::error_codes::LOOK_CELL_COLUMN_TO_NUMBER, &[&letters]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn column_to_number_body(letters: &str) -> Res<i64> {
    if !is_letters(letters) {
        return Err(invalid("列名ではありません").with_code(ec::BAD_COLUMN_NAME));
    }
    col_num(letters)
}

/// 列番号 → 列名。1 未満は !INVALID・16384 超は !RANGE
pub fn number_to_column(n: i64) -> Res<String> {
    number_to_column_body(n).map_err(|e| e.look(crate::csv::error_codes::LOOK_CELL_NUMBER_TO_COLUMN, &[&n]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn number_to_column_body(n: i64) -> Res<String> {
    col_name(n)
}

/// セル番地（B2・$B$2・$B2・B$2）→ [列番号, 行番号]
pub fn parse_ref(reference: &str) -> Res<Vec<i64>> {
    parse_ref_body(reference).map_err(|e| e.look(crate::csv::error_codes::LOOK_CELL_PARSE_REF, &[&reference]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_ref_body(reference: &str) -> Res<Vec<i64>> {
    let (c, r) = ref_of(reference)?;
    Ok(vec![c, r])
}

/// 列番号・行番号 → セル番地。absolute 0 B2・1 $B$2・2 $B2・3 B$2
pub fn format_ref(col: i64, row: i64, absolute: i64) -> Res<String> {
    format_ref_body(col, row, absolute)
        .map_err(|e| e.look(crate::csv::error_codes::LOOK_CELL_FORMAT_REF, &[&col, &row, &absolute]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_ref_body(col: i64, row: i64, absolute: i64) -> Res<String> {
    if !(0..=3).contains(&absolute) {
        return Err(invalid("絶対参照の番号が不正です").with_code(com::BAD_ENUM));
    }
    let name = col_name(col)?;
    if row < 1 {
        return Err(invalid("行番号は 1 以上です").with_code(ec::BAD_ROW_NUMBER));
    }
    if row > MAX_ROW {
        return Err(range_msg("行が 1048576 を超えています").with_code(ec::ROW_BEYOND_LIMIT));
    }
    let ca = if absolute == 1 || absolute == 2 { "$" } else { "" };
    let ra = if absolute == 1 || absolute == 3 { "$" } else { "" };
    Ok(format!("{}{}{}{}", ca, name, ra, row))
}

/// 範囲（A1:C3・1 つのセルも可）→ [左の列, 上の行, 右の列, 下の行]
pub fn parse_range(reference: &str) -> Res<Vec<i64>> {
    parse_range_body(reference).map_err(|e| e.look(crate::csv::error_codes::LOOK_CELL_PARSE_RANGE, &[&reference]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_range_body(reference: &str) -> Res<Vec<i64>> {
    if reference.matches(':').count() > 1 {
        return Err(invalid("範囲の書き方が不正です").with_code(ec::BAD_RANGE));
    }
    let (a, b) = match reference.find(':') {
        Some(i) => (&reference[..i], &reference[i + 1..]),
        None => (reference, reference),
    };
    let (c1, r1) = ref_of(a)?;
    let (c2, r2) = ref_of(b)?;
    Ok(vec![c1.min(c2), r1.min(r2), c1.max(c2), r1.max(r2)])
}
