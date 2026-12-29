//! 日時（`time.datetime.*`）。

use crate::com_error_detail::Look;
use crate::time::error_codes as ec;
use super::*;
use crate::bizcore::{invalid, range_msg};
use crate::dates_calc::base as dc;

const DT_ADD_LIMIT: i64 = 10_000_000_000; // time.datetime.add_minutes の分の絶対値の上限

/// YYYY-MM-DD HH:MM（時は 00〜23）→ 0001-01-01 00:00 からの分。形の誤りは !INVALID
fn parse_dt(s: &str) -> Res<i64> {
    let r: Vec<char> = s.chars().collect();
    let sub = |a: usize, b: usize| -> String { r[a.min(r.len())..b.min(r.len())].iter().collect() };
    if r.len() != 16 || r[10] != ' ' || r[13] != ':' || !digits(&sub(11, 13)) || !digits(&sub(14, 16)) {
        return Err(invalid("YYYY-MM-DD HH:MM の形ではありません").with_code(ec::DATETIME_FORMAT));
    }
    let n = dc::parse_iso(&sub(0, 10)).map_err(de)?;
    let (h, m) = (atoi(&sub(11, 13)), atoi(&sub(14, 16)));
    if h > 23 || m > 59 {
        return Err(invalid("時刻が不正です").with_code(ec::BAD_DATETIME_TIME));
    }
    Ok(n * 1440 + h * 60 + m)
}

/// 日時に分（負も可）を足す。0001-01-01 00:00〜9999-12-31 23:59 の外、または分の絶対値が 10^10 を超えたら !RANGE
pub fn add_minutes(text: &str, minutes: i64) -> Res<String> {
    add_minutes_body(text, minutes)
        .map_err(|e| e.look(crate::time::error_codes::LOOK_DATETIME_ADD_MINUTES, &[&text, &minutes]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn add_minutes_body(text: &str, minutes: i64) -> Res<String> {
    let mut t = parse_dt(text)?;
    if !(-DT_ADD_LIMIT..=DT_ADD_LIMIT).contains(&minutes) {
        return Err(range_msg("分が大きすぎます").with_code(ec::ADD_MINUTES_TOO_LARGE));
    }
    t += minutes;
    let (n, hm) = (t.div_euclid(1440), t.rem_euclid(1440));
    if !(dc::MIN_ORD..=dc::MAX_ORD).contains(&n) {
        return Err(range_msg("日時が範囲の外です").with_code(ec::DATETIME_OUT_OF_RANGE));
    }
    Ok(format!("{} {:02}:{:02}", dc::fmt_date(n), hm / 60, hm % 60))
}

/// 2 つの日時の間の分（終了 − 開始。終了が前なら負）
pub fn diff_minutes(from: &str, to: &str) -> Res<i64> {
    diff_minutes_body(from, to)
        .map_err(|e| e.look(crate::time::error_codes::LOOK_DATETIME_DIFF_MINUTES, &[&from, &to]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn diff_minutes_body(from: &str, to: &str) -> Res<i64> {
    let a = parse_dt(from)?;
    let b = parse_dt(to)?;
    Ok(b - a)
}
