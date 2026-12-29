//! レコードの切り出しと組み立て（`fixed.record.*`）。

use crate::com_error_detail::{Bytes, Look};
use crate::fixed::error_codes as ec;
use super::*;
use crate::bizcore::{invalid_at, is_ascii_digits, need_columns, parse_err};
use std::collections::{HashMap, HashSet};

struct Field {
    name: String,
    pos: usize,
    ln: usize,
    kind: u8,
}

fn is_al(c: char) -> bool {
    c.is_ascii_alphabetic()
}

fn is_name(n: &str) -> bool {
    let mut it = n.chars();
    match it.next() {
        Some(c) if is_al(c) || c == '_' => {}
        _ => return false,
    }
    n.chars().all(|c| is_al(c) || c.is_ascii_digit() || c == '_')
}

/// [(名前, 位置(1 始まり), 長さ, 種類)]。誤りは !INVALID@何番目（1 始まり）、大きすぎるのは !RANGE
fn parse_spec(spec: &str) -> Res<Vec<Field>> {
    if spec.is_empty() {
        return Err(invalid_w("1", "").with_code(ec::SPEC_EMPTY));
    }
    let items: Vec<&str> = spec.split(',').collect();
    if items.len() > MAX_FIELDS {
        return Err(range_msg("項目が多すぎます").with_code(ec::TOO_MANY_FIELDS));
    }
    let mut out = Vec::new();
    let mut names: HashSet<&str> = HashSet::new();
    for (i, it) in items.iter().enumerate() {
        let n = (i + 1).to_string();
        let p: Vec<&str> = it.split(':').collect();
        if p.len() != 4 || !is_name(p[0]) || p[3].len() != 1 || !"XMC9S".contains(p[3]) {
            return Err(invalid_w(&n, "").with_code(ec::BAD_FIELD_DEFINITION));
        }
        for x in &p[1..3] {
            if !is_ascii_digits(x) || x.len() > 9 {
                return Err(invalid_w(&n, "").with_code(ec::BAD_FIELD_DEFINITION));
            }
        }
        let pos: usize = p[1].parse().unwrap_or(0);
        let ln: usize = p[2].parse().unwrap_or(0);
        if pos < 1 || ln < 1 {
            return Err(invalid_w(&n, "").with_code(ec::BAD_FIELD_DEFINITION));
        }
        if (pos + ln - 1) as i64 > MAX_WIDTH {
            return Err(range_msg("レコードが長すぎます").with_code(ec::RECORD_TOO_LONG));
        }
        if p[3] == "M" && ln % 2 != 0 {
            return Err(invalid_w(&n, "").with_code(ec::BAD_FIELD_DEFINITION));
        }
        if !p[0].starts_with('_') {
            if names.contains(p[0]) {
                return Err(invalid_w(&n, "").with_code(ec::BAD_FIELD_DEFINITION));
            }
            names.insert(p[0]);
        }
        out.push(Field {
            name: p[0].to_string(),
            pos,
            ln,
            kind: p[3].as_bytes()[0],
        });
    }
    let mut spans: Vec<(usize, usize, usize)> = out.iter().enumerate().map(|(i, f)| (f.pos, f.pos + f.ln - 1, i + 1)).collect();
    spans.sort();
    for k in 0..spans.len().saturating_sub(1) {
        let (a, b) = (spans[k], spans[k + 1]);
        if b.0 <= a.1 {
            return Err(invalid_w(&a.2.max(b.2).to_string(), "").with_code(ec::BAD_FIELD_DEFINITION));
        }
    }
    Ok(out)
}

fn rec_len(fs: &[Field]) -> usize {
    fs.iter().map(|f| f.pos + f.ln - 1).max().unwrap_or(0)
}

fn is_digits_str(s: &str) -> bool {
    s.bytes().all(|b| b.is_ascii_digit())
}

/// バイト列 → 値。形が合わなければ !PARSE
fn decode_field(raw: &[u8], kind: u8) -> Res<String> {
    let mut chars: Vec<(char, usize)> = Vec::new();
    let mut i = 0;
    while i < raw.len() {
        let (c, n) = cp932::decode_at(raw, i);
        match c {
            Some(c) => chars.push((c, n)),
            None => return Err(parse_err("CP932 として読めません").with_code(ec::BAD_CP932_BYTES)),
        }
        i += n;
    }
    let text = || -> String { chars.iter().map(|c| c.0).collect() };
    match kind {
        b'X' => {
            if chars.iter().any(|c| c.1 != 1) {
                return Err(parse_err("半角の項目に全角があります").with_code(ec::FIELD_KIND_MISMATCH));
            }
            return Ok(text().trim_end_matches(' ').to_string());
        }
        b'M' => {
            if chars.iter().any(|c| c.1 != 2) {
                return Err(parse_err("全角の項目に半角があります").with_code(ec::FIELD_KIND_MISMATCH));
            }
            return Ok(text().trim_end_matches('　').to_string());
        }
        b'C' => return Ok(text().trim_end_matches(' ').to_string()),
        _ => {}
    }
    if raw.iter().any(|&b| b >= 0x80) {
        return Err(parse_err("数字の項目に半角英数以外があります").with_code(ec::NOT_A_NUMBER));
    }
    let t0 = String::from_utf8_lossy(raw).to_string();
    if t0.trim_matches(' ').is_empty() {
        return Ok(String::new());
    }
    // 9 は右詰め・左ゼロ埋め、S は先頭に符号（負だけ）。前後の空白は許さない（空白だけの項目は空）
    let mut t = t0.as_str();
    let mut neg = false;
    if kind == b'S' && (t.starts_with('-') || t.starts_with('+')) {
        neg = t.starts_with('-');
        t = &t[1..];
    }
    if t.is_empty() || !is_digits_str(t) {
        return Err(parse_err("数字の項目が数字ではありません").with_code(ec::NOT_A_NUMBER));
    }
    let mut t = t.trim_start_matches('0');
    if t.is_empty() {
        t = "0";
    }
    if neg && t != "0" {
        return Ok(format!("-{}", t));
    }
    Ok(t.to_string())
}

fn split_bytes(data: &[u8], spec: &str) -> Res<Vec<Vec<String>>> {
    let fs = parse_spec(spec)?;
    if data.len() != rec_len(&fs) {
        return Err(parse_err("レコードの長さが定義と違います").with_code(ec::RECORD_LENGTH_MISMATCH));
    }
    let mut out = Vec::new();
    for f in &fs {
        if f.name.starts_with('_') {
            continue;
        }
        out.push(vec![f.name.clone(), decode_field(&data[f.pos - 1..f.pos - 1 + f.ln], f.kind)?]);
    }
    Ok(out)
}

fn line_bytes(line: &str) -> Res<Vec<u8>> {
    let mut out = Vec::new();
    for (i, c) in line.chars().enumerate() {
        match cp932::encode_char(c) {
            Some(b) => out.extend(b),
            None => return Err(bad_at(i)),
        }
    }
    Ok(out)
}

/// 値 → ちょうど ln バイト
fn encode_field(name: &str, value: &str, ln: usize, kind: u8) -> Res<Vec<u8>> {
    let b = line_bytes(value).map_err(|e| invalid_at(Some(name), "").inherit(&e))?;
    let vlen = value.chars().count();
    let pad: Vec<u8> = match kind {
        b'X' => {
            if b.iter().any(|&x| x >= 0x80 && !(0xA1..=0xDF).contains(&x)) || b.len() != vlen {
                return Err(invalid_at(Some(name), "").with_code(ec::VALUE_KIND_MISMATCH));
            }
            vec![b' ']
        }
        b'M' => {
            if b.len() != 2 * vlen {
                return Err(invalid_at(Some(name), "").with_code(ec::VALUE_KIND_MISMATCH));
            }
            cp932::encode_char('　').unwrap_or_default()
        }
        b'C' => vec![b' '],
        _ => {
            if value.is_empty() {
                return Ok(vec![b' '; ln]);
            }
            let mut t = value;
            let mut neg = false;
            if kind == b'S' && t.starts_with('-') {
                neg = true;
                t = &t[1..];
            }
            if t.is_empty() || !is_digits_str(t) {
                return Err(invalid_at(Some(name), "").with_code(ec::VALUE_NOT_A_NUMBER));
            }
            let mut t = t.trim_start_matches('0');
            if t.is_empty() {
                t = "0";
            }
            if t == "0" {
                neg = false;
            }
            let dlen = t.len() + usize::from(neg);
            if dlen > ln {
                return Err(range_msg("桁があふれます").with_code(ec::DIGITS_OVERFLOW));
            }
            let zeros = "0".repeat(ln - dlen);
            return Ok(if neg { format!("-{}{}", zeros, t) } else { format!("{}{}", zeros, t) }.into_bytes());
        }
    };
    if b.len() > ln {
        return Err(range_msg("項目の長さを超えています").with_code(ec::VALUE_TOO_LONG));
    }
    let mut out = b.clone();
    for _ in 0..(ln - b.len()) / pad.len() {
        out.extend(&pad);
    }
    Ok(out)
}

fn join_bytes(spec: &str, table: &[Vec<String>]) -> Res<Vec<u8>> {
    need_columns(table, &[2])?; // 行の列の数が決まった形（名前|値）と違う（!PROTOCOL）。引数の形なので spec の検査より先
    let fs = parse_spec(spec)?;
    let mut vals: HashMap<&str, &str> = HashMap::new();
    let mut order: Vec<&str> = Vec::new();
    for row in table {
        if vals.contains_key(row[0].as_str()) {
            return Err(invalid_at(Some(&row[0]), "").with_code(ec::FIELD_NAME_MISMATCH));
        }
        vals.insert(&row[0], &row[1]);
        order.push(&row[0]);
    }
    let names: HashSet<&str> = fs.iter().filter(|f| !f.name.starts_with('_')).map(|f| f.name.as_str()).collect();
    for k in &order {
        if !names.contains(k) {
            return Err(invalid_at(Some(k), "").with_code(ec::FIELD_NAME_MISMATCH));
        }
    }
    let mut buf = vec![b' '; rec_len(&fs)];
    for f in &fs {
        if f.name.starts_with('_') {
            continue;
        }
        let v = vals.get(f.name.as_str()).ok_or_else(|| invalid_at(Some(&f.name), "").with_code(ec::FIELD_NAME_MISMATCH))?;
        let e = encode_field(&f.name, v, f.ln, f.kind)?;
        buf[f.pos - 1..f.pos - 1 + f.ln].copy_from_slice(&e);
    }
    Ok(buf)
}

/// レコードの長さ（バイト）
pub fn record_length(spec: &str) -> Res<i64> {
    record_length_body(spec).map_err(|e| e.look(crate::fixed::error_codes::LOOK_RECORD_RECORD_LENGTH, &[&spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn record_length_body(spec: &str) -> Res<i64> {
    Ok(rec_len(&parse_spec(spec)?) as i64)
}

/// 1 行（文字列）を項目に切る → [[名前, 値], …]（名前が _ で始まる項目は含めない）。
/// CP932 に無い文字は !INVALID@位置・長さの違いは !PARSE
pub fn split(line: &str, spec: &str) -> Res<Vec<Vec<String>>> {
    split_body(line, spec).map_err(|e| e.look(crate::fixed::error_codes::LOOK_RECORD_SPLIT, &[&line, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn split_body(line: &str, spec: &str) -> Res<Vec<Vec<String>>> {
    parse_spec(spec)?;
    split_bytes(&line_bytes(line)?, spec)
}

/// 1 レコード（CP932 のバイト列）を項目に切る
pub fn split_hex(data: &[u8], spec: &str) -> Res<Vec<Vec<String>>> {
    split_hex_body(data, spec)
        .map_err(|e| e.look(crate::fixed::error_codes::LOOK_RECORD_SPLIT_HEX, &[&Bytes(data), &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn split_hex_body(data: &[u8], spec: &str) -> Res<Vec<Vec<String>>> {
    split_bytes(data, spec)
}

/// 項目の表（[[名前, 値], …]）からレコードのバイト列を作る。足りない項目・知らない名前・重複は !INVALID@名前
pub fn join_hex(spec: &str, table: &[Vec<String>]) -> Res<Vec<u8>> {
    join_hex_body(spec, table).map_err(|e| e.look(crate::fixed::error_codes::LOOK_RECORD_JOIN_HEX, &[&spec, &table]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn join_hex_body(spec: &str, table: &[Vec<String>]) -> Res<Vec<u8>> {
    join_bytes(spec, table)
}

/// 項目の表からレコードの文字列を作る（CP932 で読み戻した文字列）
pub fn join(spec: &str, table: &[Vec<String>]) -> Res<String> {
    join_body(spec, table).map_err(|e| e.look(crate::fixed::error_codes::LOOK_RECORD_JOIN, &[&spec, &table]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn join_body(spec: &str, table: &[Vec<String>]) -> Res<String> {
    let b = join_bytes(spec, table)?;
    let mut out = String::new();
    let mut i = 0;
    while i < b.len() {
        let (c, n) = cp932::decode_at(&b, i);
        out.push(c.unwrap_or('\u{FFFD}'));
        i += n;
    }
    Ok(out)
}
