//! 時間（分）（`time.duration.*`）。

use crate::com_error_detail::Look;
use crate::bizcore::error_codes as bec;
use crate::com_error_codes as com;
use crate::time::error_codes as ec;
use super::*;
use crate::bizcore::{check_round_mode, invalid, parse_err, range_msg, round_div};

pub(crate) const DUR_MAX: i64 = 5_999_999; // 時間の上限（99999 時間 59 分）
const SEC_MAX: i64 = (DUR_MAX + 1) * 60 - 1; // 秒の上限

fn duration_minutes(text: &str) -> Res<i64> {
    let s = read_text(text);
    let s = s.as_str();
    let bad = || parse_err("読み取れません").with_code(ec::UNREADABLE);
    if s.contains(':') {
        let (h, _, mm) = partition(s, ":");
        if !((1..=5).contains(&h.len()) && digits(h) && mm.len() == 2 && digits(mm)) {
            return Err(bad());
        }
        if atoi(mm) > 59 {
            return Err(invalid("分は 00〜59 です").with_code(ec::MINUTE_OVER_59));
        }
        return Ok(atoi(h) * 60 + atoi(mm));
    }
    if s.contains("時間") {
        let (hp, _, rest) = partition(s, "時間");
        if hp.contains('.') {
            let (ip, _, fp) = partition(hp, ".");
            if !rest.is_empty() || !digits(ip) || ip.len() > 5 || !digits(fp) {
                return Err(bad());
            }
            if fp.len() > 4 {
                return Err(invalid("小数点以下は 4 桁までです").with_code(bec::TOO_MANY_DECIMALS));
            }
            let d = 10i64.pow(fp.len() as u32);
            let num = (atoi(ip) * d + atoi(fp)) * 60;
            if num % d != 0 {
                return Err(invalid("分で割り切れません（丸めるなら from_decimal）").with_code(ec::NOT_WHOLE_MINUTE));
            }
            return Ok(num / d);
        }
        if !(digits(hp) && hp.len() <= 5) {
            return Err(bad());
        }
        let h = atoi(hp);
        if rest.is_empty() {
            return Ok(h * 60);
        }
        if rest == "半" {
            return Ok(h * 60 + 30);
        }
        if let Some(body) = rest.strip_suffix('分') {
            if (1..=2).contains(&body.len()) && digits(body) {
                let m = atoi(body);
                if m > 59 {
                    return Err(invalid("分は 0〜59 です").with_code(ec::MINUTE_OVER_59));
                }
                return Ok(h * 60 + m);
            }
        }
        return Err(bad());
    }
    if let Some(body) = s.strip_suffix('分') {
        if (1..=7).contains(&body.len()) && digits(body) {
            let v = atoi(body);
            if v > DUR_MAX {
                return Err(range_msg("時間が大きすぎます").with_code(ec::DURATION_OUT_OF_RANGE));
            }
            return Ok(v);
        }
    }
    Err(bad())
}

/// 時間の書き方（7:30・7時間30分・7時間半・7.75時間・450分。全角数字も読む）を分にする。
/// 読めない形は !PARSE、小数が分で割り切れないものは !INVALID、99999 時間 59 分の外は !RANGE
pub fn parse(text: &str) -> Res<i64> {
    parse_body(text).map_err(|e| e.look(crate::time::error_codes::LOOK_DURATION_PARSE, &[&text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_body(text: &str) -> Res<i64> {
    // duration_minutes が上限（DUR_MAX）を超える値を返すことは無い
    duration_minutes(text)
}

/// 分を時間の書き方にする。style: 0 H:MM・1 HH:MM・2 H時間M分・3 0 の位を省く。0〜5,999,999 分
pub fn format(minutes: i64, style: i64) -> Res<String> {
    format_body(minutes, style)
        .map_err(|e| e.look(crate::time::error_codes::LOOK_DURATION_FORMAT, &[&minutes, &style]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_body(minutes: i64, style: i64) -> Res<String> {
    if !(0..=3).contains(&style) {
        return Err(invalid("書き方の番号が不正です").with_code(com::BAD_ENUM));
    }
    if !(0..=DUR_MAX).contains(&minutes) {
        return Err(range_msg("分は 0〜5999999 です").with_code(ec::DURATION_OUT_OF_RANGE));
    }
    let (h, m) = (minutes / 60, minutes % 60);
    Ok(match style {
        0 => format!("{}:{:02}", h, m),
        1 => format!("{:02}:{:02}", h, m),
        2 => format!("{}時間{}分", h, m),
        _ => {
            if h == 0 {
                format!("{}分", m)
            } else if m == 0 {
                format!("{}時間", h)
            } else {
                format!("{}時間{}分", h, m)
            }
        }
    })
}

/// 分を小数の時間にする（例: 465 分 → 7.75）。digits は小数点以下の桁数（0〜4）、mode は端数処理（0〜3）
pub fn to_decimal(minutes: i64, digits_n: i64, mode: i64) -> Res<String> {
    to_decimal_body(minutes, digits_n, mode)
        .map_err(|e| e.look(crate::time::error_codes::LOOK_DURATION_TO_DECIMAL, &[&minutes, &digits_n, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn to_decimal_body(minutes: i64, digits_n: i64, mode: i64) -> Res<String> {
    let mode = check_round_mode(mode, false)?;
    if !(0..=4).contains(&digits_n) {
        return Err(invalid("桁数は 0〜4 です").with_code(ec::BAD_DECIMAL_DIGITS));
    }
    if !(0..=DUR_MAX).contains(&minutes) {
        return Err(range_msg("分は 0〜5999999 です").with_code(ec::DURATION_OUT_OF_RANGE));
    }
    let d = 10i64.pow(digits_n as u32);
    let v = round_div(minutes * d, 60, mode)?;
    if digits_n == 0 {
        return Ok(v.to_string());
    }
    Ok(format!("{}.{:0width$}", v / d, v % d, width = digits_n as usize))
}

/// 小数の時間（7.75。全角数字も読む）を分にする。小数点以下は 4 桁まで
pub fn from_decimal(text: &str, mode: i64) -> Res<i64> {
    from_decimal_body(text, mode)
        .map_err(|e| e.look(crate::time::error_codes::LOOK_DURATION_FROM_DECIMAL, &[&text, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn from_decimal_body(text: &str, mode: i64) -> Res<i64> {
    let mode = check_round_mode(mode, false)?;
    let s = read_text(text);
    let (ip, dot, fp) = partition(&s, ".");
    if !digits(ip) || (!dot.is_empty() && !digits(fp)) {
        return Err(parse_err("読み取れません").with_code(ec::UNREADABLE));
    }
    if fp.len() > 4 {
        return Err(invalid("小数点以下は 4 桁までです").with_code(bec::TOO_MANY_DECIMALS));
    }
    if ip.len() > 5 {
        return Err(range_msg("時間が大きすぎます").with_code(ec::DURATION_OUT_OF_RANGE));
    }
    let d = 10i64.pow(fp.len() as u32);
    let f = if dot.is_empty() { 0 } else { atoi(fp) };
    round_div((atoi(ip) * d + f) * 60, d, mode)
}

/// H:MM:SS を秒にする（全角数字も読む）。読めない形は !PARSE、分・秒が 60 以上は !INVALID
pub fn hms_to_seconds(text: &str) -> Res<i64> {
    hms_to_seconds_body(text).map_err(|e| e.look(crate::time::error_codes::LOOK_DURATION_HMS_TO_SECONDS, &[&text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn hms_to_seconds_body(text: &str) -> Res<i64> {
    let s = read_text(text);
    let parts: Vec<&str> = s.split(':').collect();
    if parts.len() != 3 {
        return Err(parse_err("読み取れません").with_code(ec::UNREADABLE));
    }
    let (h, m, sec) = (parts[0], parts[1], parts[2]);
    if !((1..=5).contains(&h.len()) && digits(h) && m.len() == 2 && digits(m) && sec.len() == 2 && digits(sec)) {
        return Err(parse_err("読み取れません").with_code(ec::UNREADABLE));
    }
    if atoi(m) > 59 || atoi(sec) > 59 {
        return Err(invalid("分・秒は 00〜59 です").with_code(ec::MINUTE_OVER_59));
    }
    Ok(atoi(h) * 3600 + atoi(m) * 60 + atoi(sec))
}

/// 秒を H:MM:SS にする。0〜359,999,999 秒の外は !RANGE
pub fn seconds_to_hms(seconds: i64) -> Res<String> {
    seconds_to_hms_body(seconds)
        .map_err(|e| e.look(crate::time::error_codes::LOOK_DURATION_SECONDS_TO_HMS, &[&seconds]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn seconds_to_hms_body(seconds: i64) -> Res<String> {
    if !(0..=SEC_MAX).contains(&seconds) {
        return Err(range_msg("秒は 0〜359999999 です").with_code(ec::DURATION_OUT_OF_RANGE));
    }
    Ok(format!("{}:{:02}:{:02}", seconds / 3600, seconds / 60 % 60, seconds % 60))
}

/// 分を unit 分（1〜1440）の単位に丸める（例: 62 分を 15 分単位で切り上げ → 75）
pub fn round_minutes(minutes: i64, unit: i64, mode: i64) -> Res<i64> {
    round_minutes_body(minutes, unit, mode)
        .map_err(|e| e.look(crate::time::error_codes::LOOK_DURATION_ROUND_MINUTES, &[&minutes, &unit, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn round_minutes_body(minutes: i64, unit: i64, mode: i64) -> Res<i64> {
    let mode = check_round_mode(mode, false)?;
    if !(1..=1440).contains(&unit) {
        return Err(invalid("単位は 1〜1440 分です").with_code(ec::BAD_ROUND_UNIT));
    }
    if !(0..=DUR_MAX).contains(&minutes) {
        return Err(range_msg("分は 0〜5999999 です").with_code(ec::DURATION_OUT_OF_RANGE));
    }
    Ok(round_div(minutes, unit, mode)? * unit)
}
