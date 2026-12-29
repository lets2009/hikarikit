//! 漢数字・大字を数にする・位取りの漢数字にする（`numtext.kanji.*`）。

use crate::com_error_detail::Look;
use crate::numtext::error_codes as ec;
use super::core::*;
use crate::bizcore::{check_long_arg, parse_err, range_msg, Res};

const KANJI_MAX: usize = 60;

fn kd(c: char) -> Option<i64> {
    Some(match c {
        '〇' => 0,
        '一' | '壱' => 1,
        '二' | '弐' => 2,
        '三' | '参' => 3,
        '四' => 4,
        '五' => 5,
        '六' => 6,
        '七' => 7,
        '八' => 8,
        '九' => 9,
        _ => return None,
    })
}

fn ks(c: char) -> Option<i64> {
    match c {
        '十' | '拾' => Some(1),
        '百' => Some(2),
        '千' => Some(3),
        _ => None,
    }
}

fn kb(c: char) -> Option<i64> {
    match c {
        '万' => Some(1),
        '億' => Some(2),
        '兆' => Some(3),
        _ => None,
    }
}

/// 漢数字・大字（一万二千・壱万弐千・金壱万円也・二〇二六）を数にする。money の書き出しの逆。読めなければ !PARSE（60 文字まで）。
/// 位取りの書き方（二〇二六）は 16 桁を超えると !RANGE
pub fn parse(text: &str) -> Res<i64> {
    parse_body(text).map_err(|e| e.look(crate::numtext::error_codes::LOOK_KANJI_PARSE, &[&text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_body(text: &str) -> Res<i64> {
    if text.chars().count() > KANJI_MAX {
        return Err(parse_err("文字列が長すぎます").with_code(ec::TEXT_TOO_LONG));
    }
    let mut t = text.strip_prefix('金').unwrap_or(text);
    if let Some(r) = t.strip_suffix("円也") {
        t = r;
    } else if let Some(r) = t.strip_suffix('円') {
        t = r;
    }
    if t.is_empty() {
        return Err(parse_err("数字がありません").with_code(ec::NOT_A_NUMBER));
    }
    if t == "零" {
        return Ok(0);
    }
    let tr: Vec<char> = t.chars().collect();
    if tr.iter().all(|&c| kd(c).is_some()) {
        // 位取りの書き方（二〇二六）。一桁だけ（一）もここ
        if tr.len() > 16 {
            return Err(range_msg("桁数が多すぎます").with_code(ec::TOO_MANY_DIGITS));
        }
        return Ok(tr.iter().fold(0i64, |v, &c| v * 10 + kd(c).unwrap_or(0)));
    }
    let n = tr.len();
    let mut pos = 0;
    let mut last_big = 4;
    let mut total: i64 = 0;
    loop {
        let mut sec: i64 = 0;
        let mut last_small = 4;
        let mut any_term = false;
        loop {
            let mut d: i64 = -1;
            if pos < n && tr[pos] != '〇' {
                if let Some(v) = kd(tr[pos]) {
                    d = v;
                    pos += 1;
                }
            }
            if pos < n {
                if let Some(o) = ks(tr[pos]) {
                    if o >= last_small {
                        return Err(parse_err("単位の順序が不正です").with_code(ec::BAD_UNIT_ORDER));
                    }
                    let m = if d >= 0 { d } else { 1 };
                    sec += m * pow10(o);
                    last_small = o;
                    pos += 1;
                    any_term = true;
                    continue;
                }
            }
            if d >= 0 {
                sec += d;
                any_term = true;
            }
            break;
        }
        if !any_term {
            return Err(parse_err("数字がありません").with_code(ec::NOT_A_NUMBER));
        }
        if pos < n {
            if let Some(o) = kb(tr[pos]) {
                if o >= last_big {
                    return Err(parse_err("単位の順序が不正です").with_code(ec::BAD_UNIT_ORDER));
                }
                total += sec * pow10(4 * o);
                last_big = o;
                pos += 1;
                if pos == n {
                    break;
                }
                continue;
            }
        }
        total += sec;
        if pos != n {
            return Err(parse_err("読めない文字があります").with_code(ec::NOT_A_NUMBER));
        }
        break;
    }
    Ok(total)
}

/// 数を位取りの漢数字（2026 → 二〇二六）にする。0 以上 1 京未満。外は !RANGE
pub fn to_positional(number: i64) -> Res<String> {
    to_positional_body(number).map_err(|e| e.look(crate::numtext::error_codes::LOOK_KANJI_TO_POSITIONAL, &[&number]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn to_positional_body(number: i64) -> Res<String> {
    check_long_arg(number)?;
    if !(0..KANJI_LIMIT).contains(&number) {
        return Err(range_msg("範囲の外です").with_code(ec::VALUE_OUT_OF_RANGE));
    }
    let digits: Vec<char> = "〇一二三四五六七八九".chars().collect();
    Ok(number
        .to_string()
        .bytes()
        .map(|c| digits[(c - b'0') as usize])
        .collect())
}
