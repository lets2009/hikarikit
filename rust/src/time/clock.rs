//! 時刻（`time.clock.*`）。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::time::error_codes as ec;
use super::*;
use crate::bizcore::{invalid, parse_err, range_msg};

pub(crate) const CLOCK_MAX: i64 = 2879; // 時刻の上限（47:59 を 0:00 からの分で）
const ADD_LIMIT: i64 = 10_000_000; // time.clock.add_minutes の分の絶対値の上限

/// HH:MM（半角・ゼロ埋め・時は 00〜47）→ 0:00 からの分。形の誤り・分が 60 以上は !INVALID、時が 48 以上は !RANGE
pub fn clock_minutes(text: &str) -> Res<i64> {
    let r: Vec<char> = text.chars().collect();
    let hs: String = r.iter().take(2).collect();
    let ms: String = r.iter().skip(3).collect();
    if r.len() != 5 || r[2] != ':' || !digits(&hs) || !digits(&ms) {
        return Err(invalid("HH:MM の形ではありません").with_code(ec::CLOCK_FORMAT));
    }
    let (h, m) = (atoi(&hs), atoi(&ms));
    if m > 59 {
        return Err(invalid("分は 00〜59 です").with_code(ec::MINUTE_OVER_59));
    }
    if h > 47 {
        return Err(range_msg("時は 00〜47 です").with_code(ec::CLOCK_HOUR_OUT_OF_RANGE));
    }
    Ok(h * 60 + m)
}

/// 0:00 からの分 → HH:MM
pub fn format_clock(t: i64) -> String {
    format!("{:02}:{:02}", t / 60, t % 60)
}

/// 時刻の書き方（9:05・0905・9時5分・9時半・午後3時30分・25:30。全角数字も読む）を HH:MM にする。
/// 読めない形は !PARSE、分が 60 以上は !INVALID、時が 48 以上は !RANGE。午前・午後は 0〜11 時
pub fn parse(text: &str) -> Res<String> {
    parse_body(text).map_err(|e| e.look(crate::time::error_codes::LOOK_CLOCK_PARSE, &[&text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_body(text: &str) -> Res<String> {
    let s0 = read_text(text);
    let mut s = s0.as_str();
    let mut ampm: i64 = -1;
    if let Some(r) = s.strip_prefix("午前") {
        ampm = 0;
        s = r;
    } else if let Some(r) = s.strip_prefix("午後") {
        ampm = 1;
        s = r;
    }
    let bad = || parse_err("読み取れません").with_code(ec::UNREADABLE);
    let (mut hh, m);
    if s.contains(':') {
        let (h, _, mm) = partition(s, ":");
        if !((1..=2).contains(&h.len()) && digits(h) && mm.len() == 2 && digits(mm)) {
            return Err(bad());
        }
        hh = atoi(h);
        m = atoi(mm);
    } else if s.contains('時') {
        let (h, _, rest) = partition(s, "時");
        if !((1..=2).contains(&h.len()) && digits(h)) {
            return Err(bad());
        }
        hh = atoi(h);
        m = if rest.is_empty() {
            0
        } else if rest == "半" {
            30
        } else if let Some(body) = rest.strip_suffix('分').filter(|b| (1..=2).contains(&b.len()) && digits(b)) {
            atoi(body)
        } else {
            return Err(bad());
        };
    } else if s.len() == 4 && digits(s) && ampm < 0 {
        hh = atoi(&s[..2]);
        m = atoi(&s[2..]);
    } else {
        return Err(bad());
    }
    if m > 59 {
        return Err(invalid("分は 00〜59 です").with_code(ec::MINUTE_OVER_59));
    }
    if ampm >= 0 {
        if hh > 11 {
            return Err(invalid("午前・午後は 0〜11 時です").with_code(ec::BAD_AMPM_HOUR));
        }
        hh += 12 * ampm;
    } else if hh > 47 {
        return Err(range_msg("時は 00〜47 です").with_code(ec::CLOCK_HOUR_OUT_OF_RANGE));
    }
    Ok(format_clock(hh * 60 + m))
}

/// 時刻を指定の書き方にする。style: 0 HH:MM・1 H:MM・2 H時M分・3 H時（0 分は省く・30 分は半）・4 午前午後（24 時未満だけ）
pub fn format(t: &str, style: i64) -> Res<String> {
    format_body(t, style).map_err(|e| e.look(crate::time::error_codes::LOOK_CLOCK_FORMAT, &[&t, &style]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_body(t: &str, style: i64) -> Res<String> {
    if !(0..=4).contains(&style) {
        return Err(invalid("書き方の番号が不正です").with_code(com::BAD_ENUM));
    }
    let x = clock_minutes(t)?;
    let (h, m) = (x / 60, x % 60);
    Ok(match style {
        0 => format!("{:02}:{:02}", h, m),
        1 => format!("{}:{:02}", h, m),
        2 => format!("{}時{}分", h, m),
        3 => match m {
            0 => format!("{}時", h),
            30 => format!("{}時半", h),
            _ => format!("{}時{}分", h, m),
        },
        _ => {
            if h >= 24 {
                return Err(range_msg("午前・午後は 24 時未満だけです").with_code(ec::AMPM_NOT_ALLOWED));
            }
            let p = if h >= 12 { "午後" } else { "午前" };
            format!("{}{}時{}分", p, h % 12, m)
        }
    })
}

/// 時刻を 0:00 からの分にする（00:00〜47:59）
pub fn to_minutes(t: &str) -> Res<i64> {
    to_minutes_body(t).map_err(|e| e.look(crate::time::error_codes::LOOK_CLOCK_TO_MINUTES, &[&t]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn to_minutes_body(t: &str) -> Res<i64> {
    clock_minutes(t)
}

/// 0:00 からの分（0〜2879）を時刻にする。外は !RANGE
pub fn from_minutes(minutes: i64) -> Res<String> {
    from_minutes_body(minutes).map_err(|e| e.look(crate::time::error_codes::LOOK_CLOCK_FROM_MINUTES, &[&minutes]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn from_minutes_body(minutes: i64) -> Res<String> {
    if !(0..=CLOCK_MAX).contains(&minutes) {
        return Err(range_msg("分は 0〜2879 です").with_code(ec::CLOCK_RESULT_OUT_OF_RANGE));
    }
    Ok(format_clock(minutes))
}

/// 2 つの時刻の間の分。overnight が false で終了が前なら !INVALID、true なら翌日とみなす
pub fn diff_minutes(from: &str, to: &str, overnight: bool) -> Res<i64> {
    diff_minutes_body(from, to, overnight)
        .map_err(|e| e.look(crate::time::error_codes::LOOK_CLOCK_DIFF_MINUTES, &[&from, &to, &overnight]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn diff_minutes_body(from: &str, to: &str, overnight: bool) -> Res<i64> {
    let (x, y) = (clock_minutes(from)?, clock_minutes(to)?);
    if y < x {
        if !overnight {
            return Err(invalid("終了が開始より前です").with_code(ec::TIME_PERIOD_REVERSED));
        }
        return Ok(y + 1440 - x);
    }
    Ok(y - x)
}

/// 時刻に分（負も可）を足す。結果が 00:00〜47:59 の外、または分の絶対値が 10,000,000 を超えたら !RANGE
pub fn add_minutes(t: &str, minutes: i64) -> Res<String> {
    add_minutes_body(t, minutes)
        .map_err(|e| e.look(crate::time::error_codes::LOOK_CLOCK_ADD_MINUTES, &[&t, &minutes]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn add_minutes_body(t: &str, minutes: i64) -> Res<String> {
    let x = clock_minutes(t)?;
    if !(-ADD_LIMIT..=ADD_LIMIT).contains(&minutes) {
        return Err(range_msg("分が大きすぎます").with_code(ec::ADD_MINUTES_TOO_LARGE));
    }
    let v = x + minutes;
    if !(0..=CLOCK_MAX).contains(&v) {
        return Err(range_msg("結果が 00:00〜47:59 の外です").with_code(ec::CLOCK_RESULT_OUT_OF_RANGE));
    }
    Ok(format_clock(v))
}

/// 2 つの時間帯の重なる分。開始が終了より後なら !INVALID
pub fn overlap_minutes(a_from: &str, a_to: &str, b_from: &str, b_to: &str) -> Res<i64> {
    overlap_minutes_body(a_from, a_to, b_from, b_to)
        .map_err(|e| e.look(crate::time::error_codes::LOOK_CLOCK_OVERLAP_MINUTES, &[&a_from, &a_to, &b_from, &b_to]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn overlap_minutes_body(a_from: &str, a_to: &str, b_from: &str, b_to: &str) -> Res<i64> {
    let (x1, x2, y1, y2) = (clock_minutes(a_from)?, clock_minutes(a_to)?, clock_minutes(b_from)?, clock_minutes(b_to)?);
    if x1 > x2 || y1 > y2 {
        return Err(invalid("開始が終了より後です").with_code(ec::TIME_PERIOD_REVERSED));
    }
    let (lo, hi) = (x1.max(y1), x2.min(y2));
    Ok((hi - lo).max(0))
}
