//! 外字の置き換え表（`encoding.convert.*`）。U+XXXX=U+YYYY,U+ZZZZ;…

use crate::com_error_detail::Look;
use crate::encoding::error_codes as ec;
use super::*;
use std::collections::HashMap;

const MAX_MAP: usize = 10000; // 置き換え表の項目数の上限
const HEX_DIGITS: &str = "0123456789abcdefABCDEF";

fn parse_u(tok: &str) -> Option<char> {
    let h = tok.strip_prefix("U+")?;
    if h.len() < 4 || h.len() > 6 || !h.bytes().all(|b| HEX_DIGITS.as_bytes().contains(&b)) {
        return None;
    }
    let v = u32::from_str_radix(h, 16).ok()?;
    if v > 0x10FFFF || (0xD800..=0xDFFF).contains(&v) {
        return None;
    }
    char::from_u32(v)
}

/// 置き換え表 → {元の 1 文字: 置き換えの文字列}。誤りは !INVALID@map:何番目（1 始まり）
pub(super) fn parse_map(m: &str) -> Res<HashMap<char, Vec<char>>> {
    let mut out = HashMap::new();
    if m.is_empty() {
        return Ok(out);
    }
    let items: Vec<&str> = m.split(';').collect();
    if items.len() > MAX_MAP {
        return Err(crate::bizcore::range_msg("置き換え表の項目が多すぎます").with_code(ec::TABLE_TOO_LARGE));
    }
    for (n, item) in items.iter().enumerate() {
        let where_ = format!("map:{}", n + 1);
        let bad = || invalid_w(&where_, "").with_code(ec::BAD_REPLACE_TABLE);
        let i = item.find('=').ok_or_else(bad)?;
        let (left, right) = (&item[..i], &item[i + 1..]);
        let src = parse_u(left).ok_or_else(bad)?;
        let mut dst = Vec::new();
        if !right.is_empty() {
            for tok in right.split(',') {
                dst.push(parse_u(tok).ok_or_else(bad)?);
            }
        }
        if dst.len() > 8 || out.contains_key(&src) {
            return Err(bad());
        }
        out.insert(src, dst);
    }
    Ok(out)
}

/// (元の位置, 置き換えたあとの文字) の並び
pub(super) fn pieces(s: &str, mp: &HashMap<char, Vec<char>>) -> Vec<(usize, char)> {
    let mut out = Vec::new();
    for (i, c) in s.chars().enumerate() {
        match mp.get(&c) {
            Some(r) => out.extend(r.iter().map(|&rc| (i, rc))),
            None => out.push((i, c)),
        }
    }
    out
}

/// 置き換え表（U+301C=U+FF5E を ; でつなぐ。右が空なら削除）を 1 回だけ適用する。誤りは !INVALID@map:何番目
pub fn apply_replace_table(s: &str, replace_map: &str) -> Res<String> {
    apply_replace_table_body(s, replace_map)
        .map_err(|e| e.look(crate::encoding::error_codes::LOOK_CONVERT_APPLY_REPLACE_TABLE, &[&s, &replace_map]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn apply_replace_table_body(s: &str, replace_map: &str) -> Res<String> {
    let mp = parse_map(replace_map)?;
    let mut out = String::new();
    for c in s.chars() {
        match mp.get(&c) {
            Some(rep) => out.extend(rep.iter()),
            None => out.push(c),
        }
    }
    Ok(out)
}
