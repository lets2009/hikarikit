//! CP932（Windows の Shift_JIS）。表は `tables.rs` から最初に使うときに 1 回だけ読む（`encoding.cp932.*`）。
//!
//! 2 バイト文字は表（バイト列 → Unicode の BMP の 1 文字）。1 バイト文字は規則: 00〜7F はそのまま、A1〜DF は U+FF61〜FF9F。
//! 80・A0・FD〜FF は使わない。同じ字が複数のコードに当たるときは「JIS の区（81〜84・88〜EA）→ NEC 13 区（87）→
//! IBM 拡張（FA〜FC）→ NEC 選定 IBM 拡張（ED・EE）」の順で最初のものを書き込みに使う（Windows の変換と同じ）。

use crate::com_error_detail::{Bytes, Look};
use super::convert::{parse_map, pieces};
use super::*;
use crate::encoding::error_codes as ec;
use std::sync::OnceLock;

struct Tables {
    dec: Vec<u16>, // 2 バイトのコード → Unicode（0 は無し）
    enc: Vec<u16>, // Unicode → 2 バイトのコード（0 は無し）
}

static TABLES: OnceLock<Tables> = OnceLock::new();

fn rank(code: usize) -> i32 {
    let a = code >> 8;
    match a {
        0x87 => 1,
        0xFA..=0xFC => 2,
        0xED | 0xEE => 3,
        _ => 0,
    }
}

fn tables() -> &'static Tables {
    TABLES.get_or_init(|| {
        let mut dec = vec![0u16; 0x10000];
        let mut enc = vec![0u16; 0x10000];
        for line in super::tables::CP932_TEXT.split('\n') {
            if line.is_empty() || line.starts_with('#') {
                continue;
            }
            let mut f = line.split_whitespace();
            let code = usize::from_str_radix(f.next().unwrap_or("0"), 16).unwrap_or(0);
            let uni = usize::from_str_radix(f.next().unwrap_or("0"), 16).unwrap_or(0);
            let n: usize = f.next().unwrap_or("0").parse().unwrap_or(0);
            for k in 0..n {
                dec[code + k] = (uni + k) as u16;
            }
        }
        for (code, &du) in dec.iter().enumerate() {
            let u = du as usize;
            if u == 0 {
                continue;
            }
            let old = enc[u] as usize;
            if old == 0 || rank(code) < rank(old) || (rank(code) == rank(old) && code < old) {
                enc[u] = code as u16;
            }
        }
        Tables { dec, enc }
    })
}

/// 1 文字 → CP932 のバイト列（表せなければ None）
pub fn encode_char(c: char) -> Option<Vec<u8>> {
    let u = c as u32;
    if u < 0x80 {
        return Some(vec![u as u8]);
    }
    if (0xFF61..=0xFF9F).contains(&u) {
        return Some(vec![(u - 0xFF61 + 0xA1) as u8]);
    }
    if u > 0xFFFF {
        return None;
    }
    let code = tables().enc[u as usize];
    if code == 0 {
        return None;
    }
    Some(vec![(code >> 8) as u8, (code & 0xFF) as u8])
}

/// CP932 のバイト数（1 か 2）。表せない文字は None
pub fn char_width(c: char) -> Option<usize> {
    let u = c as u32;
    if u < 0x80 || (0xFF61..=0xFF9F).contains(&u) {
        return Some(1);
    }
    if u <= 0xFFFF && tables().enc[u as usize] != 0 {
        return Some(2);
    }
    None
}

fn is_lead(b: u8) -> bool {
    (0x81..=0x9F).contains(&b) || (0xE0..=0xFC).contains(&b)
}

fn is_trail(b: u8) -> bool {
    (0x40..=0x7E).contains(&b) || (0x80..=0xFC).contains(&b)
}

/// data[i..] の先頭の 1 文字を読む。戻りは (文字, 使うバイト数)。読めないときの文字は None（使うバイト数は読み飛ばす長さ）
pub fn decode_at(data: &[u8], i: usize) -> (Option<char>, usize) {
    let b = data[i];
    match b {
        0..=0x7F => (Some(b as char), 1),
        0xA1..=0xDF => (char::from_u32(b as u32 - 0xA1 + 0xFF61), 1),
        _ if is_lead(b) => {
            if i + 1 >= data.len() {
                return (None, 1);
            }
            let t = data[i + 1];
            if !is_trail(t) {
                return (None, 1);
            }
            let u = tables().dec[(b as usize) << 8 | t as usize];
            if u == 0 {
                return (None, 2);
            }
            (char::from_u32(u as u32), 2)
        }
        _ => (None, 1),
    }
}

/// 文字列 → CP932 のバイト列。置き換え表を先に適用する。on_error（変換できない文字）0 エラー（!INVALID@位置）・1 ?・2 〓・3 読み飛ばす
pub fn encode(s: &str, on_error: i64, replace_map: &str) -> Res<Vec<u8>> {
    encode_body(s, on_error, replace_map)
        .map_err(|e| e.look(crate::encoding::error_codes::LOOK_CP932_ENCODE, &[&s, &on_error, &replace_map]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn encode_body(s: &str, on_error: i64, replace_map: &str) -> Res<Vec<u8>> {
    check_range(on_error, 0, 3, "変換できない文字の扱いが不正です")?;
    let mp = parse_map(replace_map)?;
    let mut out = Vec::new();
    for (pos, c) in pieces(s, &mp) {
        let b = match encode_char(c) {
            Some(b) => b,
            None => match on_error {
                0 => return Err(bad_at(ec::CHAR_NOT_CONVERTIBLE, pos)),
                1 => vec![b'?'],
                2 => encode_char('〓').unwrap_or_default(),
                _ => continue,
            },
        };
        out.extend(b);
    }
    Ok(out)
}

/// CP932 に変換できない最初の文字の位置（置き換え表を適用したあと）。無ければ -1
pub fn find_unconvertible(s: &str, replace_map: &str) -> Res<i64> {
    find_unconvertible_body(s, replace_map)
        .map_err(|e| e.look(crate::encoding::error_codes::LOOK_CP932_FIND_UNCONVERTIBLE, &[&s, &replace_map]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn find_unconvertible_body(s: &str, replace_map: &str) -> Res<i64> {
    let mp = parse_map(replace_map)?;
    for (pos, c) in pieces(s, &mp) {
        if encode_char(c).is_none() {
            return Ok(pos as i64);
        }
    }
    Ok(-1)
}

/// CP932 のバイト列 → 文字列。on_error（読めないバイト）0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす
pub fn decode(d: &[u8], on_error: i64) -> Res<String> {
    decode_body(d, on_error)
        .map_err(|e| e.look(crate::encoding::error_codes::LOOK_CP932_DECODE, &[&Bytes(d), &on_error]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn decode_body(d: &[u8], on_error: i64) -> Res<String> {
    check_range(on_error, 0, 2, "読めないバイトの扱いが不正です")?;
    let mut out = String::new();
    let mut i = 0;
    while i < d.len() {
        let (c, n) = decode_at(d, i);
        match c {
            None => {
                if on_error == 0 {
                    return Err(bad_at(ec::BAD_BYTES, i));
                }
                if on_error == 1 {
                    out.push('\u{FFFD}');
                }
            }
            Some(c) => out.push(c),
        }
        i += n;
    }
    Ok(out)
}
