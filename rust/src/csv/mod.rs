//! CSV・TSV・Excel のセル番地（csv。説明書_CSVモジュール.md）。
//!
//! 表は「行 × 文字列の列」。区切り delim: 0 ,・1 タブ・2 ;・3 |。手本は Python 版 python/hikarikit/csv/。依存は bizcore だけ。
//! 関数 id `csv.line.quote_field` → [`line::quote_field`]。

pub mod error_codes;
pub mod cell;
pub mod line;
pub mod sheet;

use crate::com_error_codes as com;
use crate::csv::error_codes as ec;
use crate::bizcore::{invalid, parse_err, range_msg, Res};

const MAX_COL: i64 = 16384; // Excel の列の数（XFD）
const MAX_ROW: i64 = 1_048_576; // Excel の行の数
const MAX_RECORDS: usize = 1_000_000;
const BOM: char = '\u{FEFF}';
const DELIMS: [char; 4] = [',', '\t', ';', '|'];
const NEWLINES: [&str; 3] = ["\r\n", "\n", "\r"];

fn delim_of(d: i64) -> Res<char> {
    if !(0..=3).contains(&d) {
        return Err(invalid("区切りの番号が不正です").with_code(com::BAD_ENUM));
    }
    Ok(DELIMS[d as usize])
}

fn digits(t: &str) -> bool {
    !t.is_empty() && t.bytes().all(|b| b.is_ascii_digit())
}

fn is_plain_number(s: &str) -> bool {
    let t = s.strip_prefix('-').unwrap_or(s);
    if t.is_empty() {
        return false;
    }
    match t.find('.') {
        Some(i) => digits(&t[..i]) && digits(&t[i + 1..]),
        None => digits(t),
    }
}

fn quote(s: &str, d: char, mode: i64) -> Res<String> {
    if !(0..=2).contains(&mode) {
        return Err(invalid("引用の番号が不正です").with_code(com::BAD_ENUM));
    }
    let mut need = s.contains(d) || s.contains(['"', '\r', '\n']);
    if mode == 1 {
        need = true;
    } else if mode == 2 {
        need = need || !(s.is_empty() || is_plain_number(s));
    }
    if need {
        return Ok(format!("\"{}\"", s.replace('"', "\"\"")));
    }
    Ok(s.to_string())
}

/// text → [[項目…]…]。!PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字
fn parse_records(text: &[char], d: char) -> Res<Vec<Vec<String>>> {
    let mut recs: Vec<Vec<String>> = Vec::new();
    let (mut i, n) = (0usize, text.len());
    while i < n {
        let mut row: Vec<String> = Vec::new();
        loop {
            // 外側の while と、区切りのあとの i >= n の分岐で、ここでは必ず i < n
            if text[i] == '"' {
                i += 1;
                let mut buf = String::new();
                loop {
                    if i >= n {
                        return Err(parse_err("引用符が閉じていません").with_code(ec::UNCLOSED_QUOTE));
                    }
                    let c = text[i];
                    if c == '"' {
                        if i + 1 < n && text[i + 1] == '"' {
                            buf.push('"');
                            i += 2;
                            continue;
                        }
                        i += 1;
                        break;
                    }
                    buf.push(c);
                    i += 1;
                }
                row.push(buf);
                if i < n && text[i] != d && text[i] != '\r' && text[i] != '\n' {
                    return Err(parse_err("閉じ引用符のあとに余計な文字があります").with_code(ec::TEXT_AFTER_QUOTE));
                }
            } else {
                let mut j = i;
                while j < n && text[j] != d && text[j] != '\r' && text[j] != '\n' {
                    j += 1;
                }
                row.push(text[i..j].iter().collect());
                i = j;
            }
            if i < n && text[i] == d {
                i += 1;
                if i >= n {
                    row.push(String::new());
                    break;
                }
                continue;
            }
            break;
        }
        recs.push(row);
        if recs.len() > MAX_RECORDS {
            return Err(range_msg("行が多すぎます").with_code(ec::TOO_MANY_RECORDS));
        }
        if i < n {
            if text[i] == '\r' {
                if i + 1 < n && text[i + 1] == '\n' {
                    i += 2;
                } else {
                    i += 1;
                }
            } else {
                i += 1;
            }
        }
    }
    Ok(recs)
}

fn sheet_parse(text: &str, delim: i64, drop_bom: bool) -> Res<Vec<Vec<String>>> {
    let d = delim_of(delim)?;
    let mut rs: &[char] = &text.chars().collect::<Vec<_>>();
    if drop_bom && !rs.is_empty() && rs[0] == BOM {
        rs = &rs[1..];
    }
    parse_records(rs, d)
}

fn quote_row(row: &[String], d: char, mode: i64) -> Res<String> {
    let mut parts = Vec::with_capacity(row.len());
    for c in row {
        parts.push(quote(c, d, mode)?);
    }
    Ok(parts.join(&d.to_string()))
}
