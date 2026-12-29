//! 日付の計算（関数 id `dates.calc.*`・`dates.wareki.era_*`・`dates.ages.school_grade`）。

use crate::com_error_detail::{Lit, Look};
use crate::com_error_codes as com;
use crate::dates::error_codes as dec;
use crate::dates_calc::error_codes as ec;
use super::base::{
    atoi, date_of, dim, era_of_ord, era_parts, fmt_date, fmt_ym, from_ord, guard, guard_code, invalid, is_dig, is_leap, iso_wd,
    need_month, need_year, ord_of, parse_error, parse_iso, parse_ym, range_error_code, to_ord, ym_add, ERAS, LIST_LIMIT,
    WAREKI_MAX_YEAR, WAREKI_MIN_YEAR, WD_EN, WD_EN3, WD_KANJI,
};
use crate::dates::{Date, DateError};

type R<T> = Result<T, DateError>;

/// 曜日の番号の付け方（[`weekday`] の style）: ISO（1=月〜7=日）
pub const WEEKDAY_ISO: i64 = 0;
/// 曜日の番号の付け方: 0=日〜6=土
pub const WEEKDAY_SUN0: i64 = 1;
/// 月末の扱い（[`add_months`]・[`add_ymd`]）: 丸める（1/31+1か月→2/28）
pub const END_CLAMP: i64 = 0;
/// 月末の扱い: あふれる（1/31+1か月→3/3）
pub const END_OVERFLOW: i64 = 1;
/// 月末の扱い: 月末を保つ（2/28+1か月→3/31）
pub const END_KEEP: i64 = 2;
/// 2/29 の扱い（[`add_years`]）: 2/28
pub const LEAP_FEB28: i64 = 0;
/// 2/29 の扱い: 3/1
pub const LEAP_MAR1: i64 = 1;
/// 週の始まり: 月曜
pub const WEEK_MON: i64 = 0;
/// 週の始まり: 日曜
pub const WEEK_SUN: i64 = 1;

const STEMS: [&str; 10] = ["甲", "乙", "丙", "丁", "戊", "己", "庚", "辛", "壬", "癸"];
const BRANCHES: [&str; 12] = ["子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥"];

const GUARD_DAYS: i64 = 1_000_000_000;
const GUARD_MONTHS: i64 = 1_000_000_000;

/// 0 の方へ切り捨てる整数の割り算（Rust の `/` と同じ）
fn tdiv(a: i64, b: i64) -> i64 {
    a / b
}

/// 通日に k か月を足す（mode は月末の扱い 0・1・2。外は INVALID）
pub(crate) fn add_months_ord(n: i64, k: i64, mode: i64) -> R<i64> {
    if !(0..=2).contains(&mode) {
        return Err(invalid("月末の扱いは 0・1・2 です").with_code(com::BAD_ENUM));
    }
    guard(GUARD_MONTHS, &[k])?;
    let (y, m, d) = from_ord(n);
    let (y2, m2) = ym_add(y, m, k)?;
    let dm = dim(y2, m2);
    if mode == 1 && d > dm {
        return Ok(to_ord(y2, m2, dm) + (d - dm));
    }
    if mode == 2 && d == dim(y, m) {
        return Ok(to_ord(y2, m2, dm));
    }
    Ok(to_ord(y2, m2, d.min(dm)))
}

fn diff_months_ord(a: i64, b: i64) -> R<i64> {
    if b < a {
        return Ok(-diff_months_ord(b, a)?);
    }
    let (fy, fm, _) = from_ord(a);
    let (ty, tm, _) = from_ord(b);
    let m0 = (ty * 12 + tm) - (fy * 12 + fm);
    Ok(if add_months_ord(a, m0, 0)? <= b { m0 } else { m0 - 1 })
}

fn week_offset(n: i64, start: i64) -> R<i64> {
    match start {
        0 => Ok(iso_wd(n) - 1),
        1 => Ok(iso_wd(n) % 7),
        _ => Err(invalid("週の始まりは 0（月曜）か 1（日曜）です").with_code(com::BAD_ENUM)),
    }
}

fn need_start(sm: i64) -> R<()> {
    if !(1..=12).contains(&sm) {
        return Err(invalid("年度の始まりの月は 1〜12 です").with_code(ec::BAD_FISCAL_START_MONTH));
    }
    Ok(())
}

/// (年, 月, 年度の最初の月から何か月目か 0〜11)
fn fiscal_k(n: i64, sm: i64) -> (i64, i64, i64) {
    let (y, m, _) = from_ord(n);
    (y, m, (m - sm).rem_euclid(12))
}

fn era_by_name(tok: &str) -> Option<usize> {
    let cs: Vec<char> = tok.chars().collect();
    for (i, e) in ERAS.iter().enumerate() {
        if tok == e.name || tok == e.short {
            return Some(i);
        }
        if cs.len() == 1 && cs[0].is_ascii_alphabetic() && cs[0].to_ascii_uppercase().to_string() == e.abbr {
            return Some(i);
        }
    }
    None
}

// ---------------------------------------------------------------- 曜日

/// 曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土
pub fn weekday(date: Date, style: i64) -> R<i64> {
    weekday_body(date, style)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_WEEKDAY, &[&Lit("日付"), &style]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn weekday_body(date: Date, style: i64) -> R<i64> {
    let w = iso_wd(ord_of(date));
    match style {
        0 => Ok(w),
        1 => Ok(w % 7),
        _ => Err(invalid("style は 0 か 1 です").with_code(com::BAD_ENUM)),
    }
}

/// 曜日の名前。style 0 `月`・1 `月曜日`・2 `Mon`・3 `Monday`
pub fn weekday_name(date: Date, style: i64) -> R<String> {
    weekday_name_body(date, style)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_WEEKDAY_NAME, &[&Lit("日付"), &style]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn weekday_name_body(date: Date, style: i64) -> R<String> {
    let w = (iso_wd(ord_of(date)) - 1) as usize;
    match style {
        0 => Ok(WD_KANJI[w].to_string()),
        1 => Ok(format!("{}曜日", WD_KANJI[w])),
        2 => Ok(WD_EN3[w].to_string()),
        3 => Ok(WD_EN[w].to_string()),
        _ => Err(invalid("style は 0〜3 です").with_code(com::BAD_ENUM)),
    }
}

/// 土曜か日曜か
pub fn is_weekend(date: Date) -> R<bool> {
    is_weekend_body(date).map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_IS_WEEKEND, &[&Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_weekend_body(date: Date) -> R<bool> {
    Ok(iso_wd(ord_of(date)) >= 6)
}

/// その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める
pub fn next_weekday(date: Date, weekday: i64, include: bool) -> R<Date> {
    next_weekday_body(date, weekday, include)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_NEXT_WEEKDAY, &[&Lit("日付"), &weekday, &include]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn next_weekday_body(date: Date, weekday: i64, include: bool) -> R<Date> {
    let n = ord_of(date);
    if !(1..=7).contains(&weekday) {
        return Err(invalid("曜日は 1〜7 です").with_code(com::BAD_ENUM));
    }
    let mut delta = (weekday - iso_wd(n)).rem_euclid(7);
    if delta == 0 && !include {
        delta = 7;
    }
    date_of(n + delta)
}

/// その日より前の最初の ○曜日。include なら当日も含める
pub fn prev_weekday(date: Date, weekday: i64, include: bool) -> R<Date> {
    prev_weekday_body(date, weekday, include)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_PREV_WEEKDAY, &[&Lit("日付"), &weekday, &include]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn prev_weekday_body(date: Date, weekday: i64, include: bool) -> R<Date> {
    let n = ord_of(date);
    if !(1..=7).contains(&weekday) {
        return Err(invalid("曜日は 1〜7 です").with_code(com::BAD_ENUM));
    }
    let mut delta = (iso_wd(n) - weekday).rem_euclid(7);
    if delta == 0 && !include {
        delta = 7;
    }
    date_of(n - delta)
}

/// 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID
pub fn nth_weekday(year: i64, month: i64, n: i64, weekday: i64) -> R<Date> {
    nth_weekday_body(year, month, n, weekday)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_NTH_WEEKDAY, &[&year, &month, &n, &weekday]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn nth_weekday_body(year: i64, month: i64, n: i64, weekday: i64) -> R<Date> {
    need_month(month)?;
    if !(1..=7).contains(&weekday) || n == 0 || !(-5..=5).contains(&n) {
        return Err(invalid("n か曜日が範囲外です").with_code(ec::BAD_NTH_OR_WEEKDAY));
    }
    need_year(year)?;
    let first = to_ord(year, month, 1);
    let dm = dim(year, month);
    let day = if n > 0 {
        1 + (weekday - iso_wd(first)).rem_euclid(7) + 7 * (n - 1)
    } else {
        dm - (iso_wd(first + dm - 1) - weekday).rem_euclid(7) - 7 * (-n - 1)
    };
    if day < 1 || day > dm {
        return Err(invalid("その月に該当の日がありません").with_code(ec::NO_SUCH_WEEKDAY_IN_MONTH));
    }
    date_of(first + day - 1)
}

// ---------------------------------------------------------------- 足し引き

/// n 日後
pub fn add_days(date: Date, n: i64) -> R<Date> {
    add_days_body(date, n).map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_ADD_DAYS, &[&Lit("日付"), &n]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn add_days_body(date: Date, n: i64) -> R<Date> {
    guard(GUARD_DAYS, &[n])?;
    date_of(ord_of(date) + n)
}

/// n 週後
pub fn add_weeks(date: Date, n: i64) -> R<Date> {
    add_weeks_body(date, n)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_ADD_WEEKS, &[&Lit("日付"), &n]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn add_weeks_body(date: Date, n: i64) -> R<Date> {
    guard(GUARD_DAYS, &[n])?;
    date_of(ord_of(date) + 7 * n)
}

/// n か月後。end_mode は `END_CLAMP`・`END_OVERFLOW`・`END_KEEP`
pub fn add_months(date: Date, n: i64, end_mode: i64) -> R<Date> {
    add_months_body(date, n, end_mode)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_ADD_MONTHS, &[&Lit("日付"), &n, &end_mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn add_months_body(date: Date, n: i64, end_mode: i64) -> R<Date> {
    date_of(add_months_ord(ord_of(date), n, end_mode)?)
}

/// n 年後。2/29 だけ leap_mode（0: 2/28、1: 3/1）で扱う
pub fn add_years(date: Date, n: i64, leap_mode: i64) -> R<Date> {
    add_years_body(date, n, leap_mode)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_ADD_YEARS, &[&Lit("日付"), &n, &leap_mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn add_years_body(date: Date, n: i64, leap_mode: i64) -> R<Date> {
    let (y, m, d) = from_ord(ord_of(date));
    if leap_mode != 0 && leap_mode != 1 {
        return Err(invalid("leap_mode は 0 か 1 です").with_code(com::BAD_ENUM));
    }
    guard_code(GUARD_MONTHS, &[n], dec::YEAR_OUT_OF_RANGE)?;
    let y2 = y + n;
    need_year(y2)?;
    if m == 2 && d == 29 && !is_leap(y2) {
        return date_of(if leap_mode == 0 { to_ord(y2, 2, 28) } else { to_ord(y2, 3, 1) });
    }
    date_of(to_ord(y2, m, d))
}

/// 年・月・日をまとめて足す（年月を先に足し、あとで日を足す）
pub fn add_ymd(date: Date, years: i64, months: i64, days: i64, end_mode: i64) -> R<Date> {
    add_ymd_body(date, years, months, days, end_mode)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_ADD_YMD, &[&Lit("日付"), &years, &months, &days, &end_mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn add_ymd_body(date: Date, years: i64, months: i64, days: i64, end_mode: i64) -> R<Date> {
    if !(0..=2).contains(&end_mode) {
        // 列挙の番号の検査が先（範囲の検査より。docs/boundary-rules.md の 4）
        return Err(invalid("月末の扱いは 0・1・2 です").with_code(com::BAD_ENUM));
    }
    guard(GUARD_MONTHS / 12, &[years])?;
    guard(GUARD_MONTHS, &[months])?;
    guard(GUARD_DAYS, &[days])?;
    let r = add_months_ord(ord_of(date), years * 12 + months, end_mode)?;
    date_of(r + days)
}

// ---------------------------------------------------------------- 差

/// 日数の差（to - from）
pub fn diff_days(from: Date, to: Date) -> R<i64> {
    diff_days_body(from, to)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_DIFF_DAYS, &[&Lit("日付"), &Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn diff_days_body(from: Date, to: Date) -> R<i64> {
    Ok(ord_of(to) - ord_of(from))
}

/// 週数の差（0 の方へ切り捨て）
pub fn diff_weeks(from: Date, to: Date) -> R<i64> {
    diff_weeks_body(from, to)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_DIFF_WEEKS, &[&Lit("日付"), &Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn diff_weeks_body(from: Date, to: Date) -> R<i64> {
    Ok(tdiv(ord_of(to) - ord_of(from), 7))
}

/// 満の月数（`add_months(from, m, 丸める)` が to 以下となる最大の m。to が前なら符号を逆にする）
pub fn diff_months(from: Date, to: Date) -> R<i64> {
    diff_months_body(from, to)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_DIFF_MONTHS, &[&Lit("日付"), &Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn diff_months_body(from: Date, to: Date) -> R<i64> {
    diff_months_ord(ord_of(from), ord_of(to))
}

/// 満の年数（0 の方へ切り捨て）
pub fn diff_years(from: Date, to: Date) -> R<i64> {
    diff_years_body(from, to)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_DIFF_YEARS, &[&Lit("日付"), &Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn diff_years_body(from: Date, to: Date) -> R<i64> {
    Ok(tdiv(diff_months_ord(ord_of(from), ord_of(to))?, 12))
}

/// `[年, 月, 日]`。to が from より前なら INVALID
pub fn diff_ymd(from: Date, to: Date) -> R<Vec<i64>> {
    diff_ymd_body(from, to)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_DIFF_YMD, &[&Lit("日付"), &Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn diff_ymd_body(from: Date, to: Date) -> R<Vec<i64>> {
    let (a, b) = (ord_of(from), ord_of(to));
    if b < a {
        return Err(invalid("終了日が開始日より前です").with_code(ec::END_BEFORE_START));
    }
    let m = diff_months_ord(a, b)?;
    let base = add_months_ord(a, m, 0)?;
    Ok(vec![m / 12, m % 12, b - base])
}

// ---------------------------------------------------------------- 月・年

/// 月初め
pub fn first_of_month(date: Date) -> R<Date> {
    first_of_month_body(date)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_FIRST_OF_MONTH, &[&Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn first_of_month_body(date: Date) -> R<Date> {
    let (y, m, _) = from_ord(ord_of(date));
    date_of(to_ord(y, m, 1))
}

/// 月末
pub fn end_of_month(date: Date) -> R<Date> {
    end_of_month_body(date).map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_END_OF_MONTH, &[&Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn end_of_month_body(date: Date) -> R<Date> {
    let (y, m, _) = from_ord(ord_of(date));
    date_of(to_ord(y, m, dim(y, m)))
}

/// その月の日数
pub fn days_in_month(year: i64, month: i64) -> R<i64> {
    days_in_month_body(year, month)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_DAYS_IN_MONTH, &[&year, &month]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn days_in_month_body(year: i64, month: i64) -> R<i64> {
    need_month(month)?;
    need_year(year)?;
    Ok(dim(year, month))
}

/// うるう年か
pub fn is_leap_year(year: i64) -> R<bool> {
    is_leap_year_body(year).map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_IS_LEAP_YEAR, &[&year]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_leap_year_body(year: i64) -> R<bool> {
    need_year(year)?;
    Ok(is_leap(year))
}

/// 年の通し日（1 月 1 日が 1）
pub fn day_of_year(date: Date) -> R<i64> {
    day_of_year_body(date).map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_DAY_OF_YEAR, &[&Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn day_of_year_body(date: Date) -> R<i64> {
    let n = ord_of(date);
    let (y, _, _) = from_ord(n);
    Ok(n - to_ord(y, 1, 1) + 1)
}

/// 年月（YYYY-MM）に n か月を足す
pub fn add_year_month(ym: &str, n: i64) -> R<String> {
    add_year_month_body(ym, n)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_ADD_YEAR_MONTH, &[&ym, &n]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn add_year_month_body(ym: &str, n: i64) -> R<String> {
    let (y, m) = parse_ym(ym)?;
    guard(GUARD_MONTHS, &[n])?;
    let (y2, m2) = ym_add(y, m, n)?;
    Ok(fmt_ym(y2, m2))
}

/// 年月の差（か月）
pub fn diff_year_month(from_ym: &str, to_ym: &str) -> R<i64> {
    diff_year_month_body(from_ym, to_ym)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_DIFF_YEAR_MONTH, &[&from_ym, &to_ym]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn diff_year_month_body(from_ym: &str, to_ym: &str) -> R<i64> {
    let (fy, fm) = parse_ym(from_ym)?;
    let (ty, tm) = parse_ym(to_ym)?;
    Ok((ty * 12 + tm) - (fy * 12 + fm))
}

/// 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE
pub fn list_year_months(from_ym: &str, to_ym: &str) -> R<Vec<String>> {
    list_year_months_body(from_ym, to_ym)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_LIST_YEAR_MONTHS, &[&from_ym, &to_ym]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn list_year_months_body(from_ym: &str, to_ym: &str) -> R<Vec<String>> {
    let (fy, fm) = parse_ym(from_ym)?;
    let (ty, tm) = parse_ym(to_ym)?;
    let cnt = (ty * 12 + tm) - (fy * 12 + fm) + 1;
    if cnt <= 0 {
        return Ok(Vec::new());
    }
    if cnt > LIST_LIMIT as i64 {
        return Err(range_error_code("一覧が 3,700 個を超えます", ec::LIST_TOO_LONG));
    }
    let mut out = Vec::with_capacity(cnt as usize);
    for i in 0..cnt {
        let (y, m) = ym_add(fy, fm, i)?;
        out.push(fmt_ym(y, m));
    }
    Ok(out)
}

// ---------------------------------------------------------------- 週

/// 週の始まりの日（start 0=月曜始まり、1=日曜始まり）
pub fn week_start(date: Date, start: i64) -> R<Date> {
    week_start_body(date, start)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_WEEK_START, &[&Lit("日付"), &start]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn week_start_body(date: Date, start: i64) -> R<Date> {
    let n = ord_of(date);
    date_of(n - week_offset(n, start)?)
}

/// 週の終わりの日
pub fn week_end(date: Date, start: i64) -> R<Date> {
    week_end_body(date, start)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_WEEK_END, &[&Lit("日付"), &start]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn week_end_body(date: Date, start: i64) -> R<Date> {
    let n = ord_of(date);
    date_of(n - week_offset(n, start)? + 6)
}

/// ISO 週番号
pub fn iso_week(date: Date) -> R<i64> {
    iso_week_body(date).map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_ISO_WEEK, &[&Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn iso_week_body(date: Date) -> R<i64> {
    let n = ord_of(date);
    let th = n - iso_wd(n) + 4;
    let (y, _, _) = from_ord(th);
    Ok((th - to_ord(y, 1, 1)).div_euclid(7) + 1)
}

/// ISO 週の年
pub fn iso_week_year(date: Date) -> R<i64> {
    iso_week_year_body(date)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_ISO_WEEK_YEAR, &[&Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn iso_week_year_body(date: Date) -> R<i64> {
    let n = ord_of(date);
    Ok(from_ord(n - iso_wd(n) + 4).0)
}

/// 1 日を含む週を第 1 週として、何週目か
pub fn week_of_month(date: Date, start: i64) -> R<i64> {
    week_of_month_body(date, start)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_WEEK_OF_MONTH, &[&Lit("日付"), &start]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn week_of_month_body(date: Date, start: i64) -> R<i64> {
    let (y, m, d) = from_ord(ord_of(date));
    let off = week_offset(to_ord(y, m, 1), start)?;
    Ok((off + d - 1) / 7 + 1)
}

// ---------------------------------------------------------------- 年度・期

/// 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）
pub fn fiscal_year(date: Date, start_month: i64) -> R<i64> {
    fiscal_year_body(date, start_month)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_FISCAL_YEAR, &[&Lit("日付"), &start_month]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fiscal_year_body(date: Date, start_month: i64) -> R<i64> {
    let n = ord_of(date);
    need_start(start_month)?;
    let (y, m, _) = from_ord(n);
    Ok(if m >= start_month { y } else { y - 1 })
}

/// 年度の初日
pub fn fiscal_year_start(fiscal_year: i64, start_month: i64) -> R<Date> {
    fiscal_year_start_body(fiscal_year, start_month)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_FISCAL_YEAR_START, &[&fiscal_year, &start_month]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fiscal_year_start_body(fiscal_year: i64, start_month: i64) -> R<Date> {
    need_start(start_month)?;
    need_year(fiscal_year)?;
    date_of(to_ord(fiscal_year, start_month, 1))
}

/// 年度の末日
pub fn fiscal_year_end(fiscal_year: i64, start_month: i64) -> R<Date> {
    fiscal_year_end_body(fiscal_year, start_month)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_FISCAL_YEAR_END, &[&fiscal_year, &start_month]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fiscal_year_end_body(fiscal_year: i64, start_month: i64) -> R<Date> {
    need_start(start_month)?;
    need_year(fiscal_year)?;
    if start_month == 1 {
        return date_of(to_ord(fiscal_year, 12, 31));
    }
    need_year(fiscal_year + 1)?;
    date_of(to_ord(fiscal_year + 1, start_month, 1) - 1)
}

/// 四半期（1〜4）
pub fn fiscal_quarter(date: Date, start_month: i64) -> R<i64> {
    fiscal_quarter_body(date, start_month)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_FISCAL_QUARTER, &[&Lit("日付"), &start_month]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fiscal_quarter_body(date: Date, start_month: i64) -> R<i64> {
    let n = ord_of(date);
    need_start(start_month)?;
    Ok(fiscal_k(n, start_month).2 / 3 + 1)
}

/// 四半期の初日
pub fn quarter_start(date: Date, start_month: i64) -> R<Date> {
    quarter_start_body(date, start_month)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_QUARTER_START, &[&Lit("日付"), &start_month]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn quarter_start_body(date: Date, start_month: i64) -> R<Date> {
    let n = ord_of(date);
    need_start(start_month)?;
    let (y, m, k) = fiscal_k(n, start_month);
    let (y2, m2) = ym_add(y, m, -(k % 3))?;
    date_of(to_ord(y2, m2, 1))
}

/// 四半期の末日
pub fn quarter_end(date: Date, start_month: i64) -> R<Date> {
    quarter_end_body(date, start_month)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_QUARTER_END, &[&Lit("日付"), &start_month]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn quarter_end_body(date: Date, start_month: i64) -> R<Date> {
    let n = ord_of(date);
    need_start(start_month)?;
    let (y, m, k) = fiscal_k(n, start_month);
    let (y2, m2) = ym_add(y, m, 3 - (k % 3))?;
    date_of(to_ord(y2, m2, 1) - 1)
}

/// 1 上期・2 下期
pub fn fiscal_half(date: Date, start_month: i64) -> R<i64> {
    fiscal_half_body(date, start_month)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_FISCAL_HALF, &[&Lit("日付"), &start_month]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fiscal_half_body(date: Date, start_month: i64) -> R<i64> {
    let n = ord_of(date);
    need_start(start_month)?;
    Ok(if fiscal_k(n, start_month).2 < 6 { 1 } else { 2 })
}

// ---------------------------------------------------------------- 期間

fn two_periods(a_from: Date, a_to: Date, b_from: Date, b_to: Date) -> R<(i64, i64, i64, i64)> {
    let (af, at, bf, bt) = (ord_of(a_from), ord_of(a_to), ord_of(b_from), ord_of(b_to));
    if af > at || bf > bt {
        return Err(invalid("期間の始めが終わりより後です").with_code(ec::PERIOD_REVERSED));
    }
    Ok((af, at, bf, bt))
}

/// 2 つの期間（両端を含む）が重なるか
pub fn overlaps(a_from: Date, a_to: Date, b_from: Date, b_to: Date) -> R<bool> {
    overlaps_body(a_from, a_to, b_from, b_to)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_OVERLAPS, &[&Lit("日付"), &Lit("日付"), &Lit("日付"), &Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn overlaps_body(a_from: Date, a_to: Date, b_from: Date, b_to: Date) -> R<bool> {
    let (af, at, bf, bt) = two_periods(a_from, a_to, b_from, b_to)?;
    Ok(af.max(bf) <= at.min(bt))
}

/// 2 つの期間が重なる日数
pub fn overlap_days(a_from: Date, a_to: Date, b_from: Date, b_to: Date) -> R<i64> {
    overlap_days_body(a_from, a_to, b_from, b_to)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_OVERLAP_DAYS, &[&Lit("日付"), &Lit("日付"), &Lit("日付"), &Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn overlap_days_body(a_from: Date, a_to: Date, b_from: Date, b_to: Date) -> R<i64> {
    let (af, at, bf, bt) = two_periods(a_from, a_to, b_from, b_to)?;
    Ok((at.min(bt) - af.max(bf) + 1).max(0))
}

/// 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると RANGE
pub fn list_days(from_date: Date, to_date: Date, weekdays: i64) -> R<Vec<Date>> {
    list_days_body(from_date, to_date, weekdays)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_LIST_DAYS, &[&Lit("日付"), &Lit("日付"), &weekdays]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn list_days_body(from_date: Date, to_date: Date, weekdays: i64) -> R<Vec<Date>> {
    let (f, t) = (ord_of(from_date), ord_of(to_date));
    if !(1..=127).contains(&weekdays) {
        return Err(invalid("weekdays は 1〜127 です").with_code(ec::BAD_WEEKDAY_MASK));
    }
    let mut out = Vec::new();
    let mut n = f;
    while n <= t {
        if weekdays & (1 << (iso_wd(n) - 1)) != 0 {
            out.push(date_of(n)?);
            if out.len() > LIST_LIMIT {
                return Err(range_error_code("一覧が 3,700 個を超えます", ec::LIST_TOO_LONG));
            }
        }
        n += 1;
    }
    Ok(out)
}

/// `YYYY-MM-DD`（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら true
pub fn is_valid_date(text: &str) -> bool {
    parse_iso(text).is_ok()
}

// ---------------------------------------------------------------- 暦の周辺

/// 元号（令和 など）。1873-01-01〜2099-12-31 の外は RANGE
pub fn era_of(date: Date) -> R<&'static str> {
    era_of_body(date).map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_WAREKI_ERA_OF, &[&Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn era_of_body(date: Date) -> R<&'static str> {
    Ok(ERAS[era_of_ord(ord_of(date))?].name)
}

/// 元号の年（元年は 1）
pub fn era_year(date: Date) -> R<i64> {
    era_year_body(date).map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_WAREKI_ERA_YEAR, &[&Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn era_year_body(date: Date) -> R<i64> {
    Ok(era_parts(ord_of(date))?.1)
}

/// 元号の表 `[[元号, 略記, 初日, 末日], ...]`（末日の無い令和は空文字）
pub fn eras() -> Vec<Vec<String>> {
    ERAS.iter()
        .map(|e| {
            vec![
                e.name.to_string(),
                e.abbr.to_string(),
                fmt_date(e.start),
                e.end.map_or_else(String::new, fmt_date),
            ]
        })
        .collect()
}

/// 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE
pub fn to_seireki(era: &str, year: i64) -> R<i64> {
    to_seireki_body(era, year)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_WAREKI_TO_SEIREKI, &[&era, &year]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn to_seireki_body(era: &str, year: i64) -> R<i64> {
    let e = match era_by_name(era) {
        Some(i) if year >= 1 => &ERAS[i],
        _ => return Err(invalid("元号か年が不正です").with_code(ec::BAD_ERA_NAME_OR_YEAR)),
    };
    // year は i32 全体を受ける（手本の Python と同じ答え）。i64 なのであふれない
    let gy = from_ord(e.start).0 + year - 1;
    if let Some(end) = e.end {
        if gy > from_ord(end).0 {
            return Err(invalid("その元号にない年です").with_code(ec::NO_SUCH_ERA_YEAR));
        }
    }
    if !(WAREKI_MIN_YEAR..=WAREKI_MAX_YEAR).contains(&gy) {
        return Err(range_error_code("和暦は 1873〜2099 年だけです", dec::WAREKI_OUT_OF_RANGE));
    }
    Ok(gy)
}

// 元号の番号（1 明治〜5 令和）は ERAS の並び順 + 1。

/// 半角数字 width けたを確かめ、(元号の番号, 年) を返す
fn split_code(text: &str, width: usize) -> R<(usize, i64)> {
    if text.len() != width || !is_dig(text) {
        return Err(parse_error(&format!("半角数字 {} けたで書いてください", width)).with_code(ec::CODE_DIGITS));
    }
    let (g, yy) = (atoi(&text[..1]), atoi(&text[1..3]));
    if !(1..=5).contains(&g) || yy < 1 {
        return Err(invalid("元号の番号（1〜5）か年が不正です").with_code(ec::BAD_ERA_NUMBER_OR_YEAR));
    }
    Ok((g as usize, yy))
}

fn need_rule(rule: i64) -> R<()> {
    if rule != 0 && rule != 1 {
        return Err(invalid("rule は 0（法律どおり）か 1（年度で切り替え）です").with_code(com::BAD_ENUM));
    }
    Ok(())
}

/// 改元の日 start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）
fn fiscal_first_year(start: i64) -> i64 {
    let (y, m, d) = from_ord(start);
    if (m, d) <= (4, 1) {
        y
    } else {
        y + 1
    }
}

/// 元号 g の、ルールでの (最初の年, 最後の年。無ければ None)
fn era_years(g: usize, rule: i64) -> (i64, Option<i64>) {
    let e = &ERAS[g - 1];
    if rule == 0 {
        return (from_ord(e.start).0, e.end.map(|end| from_ord(end).0));
    }
    let last = if g == ERAS.len() { None } else { Some(fiscal_first_year(ERAS[g].start)) };
    (fiscal_first_year(e.start), last)
}

fn code_year(g: usize, yy: i64, rule: i64) -> R<i64> {
    let (first, last) = era_years(g, rule);
    let gy = from_ord(ERAS[g - 1].start).0 + yy - 1;
    if gy < first || last.is_some_and(|l| gy > l) {
        return Err(invalid("その元号にない年です").with_code(ec::NO_SUCH_ERA_YEAR));
    }
    if !(WAREKI_MIN_YEAR..=WAREKI_MAX_YEAR).contains(&gy) {
        return Err(range_error_code("和暦は 1873〜2099 年だけです", dec::WAREKI_OUT_OF_RANGE));
    }
    Ok(gy)
}

/// 通日 n の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は RANGE
fn era_index(n: i64, rule: i64) -> R<usize> {
    era_of_ord(n)?; // 範囲の確かめ
    let mut n = n;
    if rule == 1 {
        let (y, m, _) = from_ord(n);
        n = to_ord(if m >= 4 { y } else { y - 1 }, 4, 1); // 年度の初日
    }
    let mut g = 1;
    for (k, e) in ERAS.iter().enumerate() {
        if n >= e.start {
            g = k + 1;
        }
    }
    Ok(g)
}

fn era_index_year(n: i64, rule: i64) -> R<(usize, i64)> {
    let g = era_index(n, rule)?;
    Ok((g, from_ord(n).0 - from_ord(ERAS[g - 1].start).0 + 1))
}

/// 元号の番号つきの年 `GYY`（例 `"504"` = 令和 4 年）から西暦の年。
///
/// 元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。rule は 0 法律どおり・1 年度で切り替え
/// （1 では平成 32 年がある・令和元年は無い）。半角数字 3 けた以外は PARSE、番号が 1〜5 の外・
/// 年が 00・その元号に無い年・rule が 0/1 以外は INVALID、1873〜2099 年の外は RANGE。
pub fn year_from_code(text: &str, rule: i64) -> R<i64> {
    year_from_code_body(text, rule)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_WAREKI_YEAR_FROM_CODE, &[&text, &rule]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn year_from_code_body(text: &str, rule: i64) -> R<i64> {
    let (g, yy) = split_code(text, 3)?;
    need_rule(rule)?;
    code_year(g, yy, rule)
}

/// 元号の番号つきの日付 `GYYMMDD`（例 `"5040401"` = 令和 4 年 4 月 1 日）を日付にする。
///
/// 年までは [`year_from_code`] と同じ決まり。存在しない日や、そのルールでその元号にならない日
/// （rule 0 の `"4310501"` = 平成 31 年 5 月 1 日 など）は INVALID。
pub fn from_code(text: &str, rule: i64) -> R<Date> {
    from_code_body(text, rule)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_WAREKI_FROM_CODE, &[&text, &rule]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn from_code_body(text: &str, rule: i64) -> R<Date> {
    let (g, yy) = split_code(text, 7)?;
    need_rule(rule)?;
    let gy = code_year(g, yy, rule)?;
    let (m, d) = (atoi(&text[3..5]), atoi(&text[5..7]));
    if !(1..=12).contains(&m) || d < 1 || d > dim(gy, m) {
        return Err(invalid("存在しない日です").with_code(com::NO_SUCH_DATE));
    }
    let n = to_ord(gy, m, d);
    if era_index(n, rule)? != g {
        return Err(invalid("その元号の期間にない日です").with_code(dec::OUTSIDE_ERA));
    }
    date_of(n)
}

/// 日付を元号の番号つきの 7 けた `GYYMMDD` にする（例 2022-04-01 → `"5040401"`）。
/// 1873-01-01〜2099-12-31 の外は RANGE（rule より先）
pub fn to_code(date: Date, rule: i64) -> R<String> {
    to_code_body(date, rule)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_WAREKI_TO_CODE, &[&Lit("日付"), &rule]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn to_code_body(date: Date, rule: i64) -> R<String> {
    let n = ord_of(date);
    era_of_ord(n)?; // 1873〜2099 年の外は RANGE（rule より先）
    need_rule(rule)?;
    let (g, yy) = era_index_year(n, rule)?;
    let (_, m, d) = from_ord(n);
    Ok(format!("{}{:02}{:02}{:02}", g, yy, m, d))
}

/// 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。
/// 決まりは from_code と同じ
pub fn code_to_ymd(text: &str, rule: i64) -> R<String> {
    code_to_ymd_body(text, rule)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_WAREKI_CODE_TO_YMD, &[&text, &rule]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn code_to_ymd_body(text: &str, rule: i64) -> R<String> {
    let (y, m, d) = from_ord(ord_of(from_code(text, rule)?));
    Ok(format!("{:04}{:02}{:02}", y, m, d))
}

/// 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
/// 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
pub fn ymd_to_code(text: &str, rule: i64) -> R<String> {
    ymd_to_code_body(text, rule)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_WAREKI_YMD_TO_CODE, &[&text, &rule]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn ymd_to_code_body(text: &str, rule: i64) -> R<String> {
    if text.len() != 8 || !text.bytes().all(|b| b.is_ascii_digit()) {
        return Err(parse_error("半角数字 8 けたで書いてください").with_code(ec::CODE_DIGITS));
    }
    let (y, m, d) = (atoi(&text[..4]), atoi(&text[4..6]), atoi(&text[6..]));
    if y < 1 || !(1..=12).contains(&m) || d < 1 || d > dim(y, m) {
        return Err(invalid("存在しない日です").with_code(com::NO_SUCH_DATE));
    }
    to_code(date_of(to_ord(y, m, d))?, rule)
}

/// 元号の切り替わりのルールを選んで和暦の文字列にする。style は `dates.wareki.format` と同じ
/// （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。rule 0 は `dates.wareki.format` と同じ答え。
/// 1 では 2020-01-15 が 平成32年1月15日、令和は 2 年 4 月 1 日から。
/// 1873-01-01〜2099-12-31 の外は RANGE（style・rule より先）。style・rule の範囲外は INVALID
pub fn format_with_rule(date: Date, style: i64, rule: i64) -> R<String> {
    format_with_rule_body(date, style, rule)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_WAREKI_FORMAT_WITH_RULE, &[&Lit("日付"), &style, &rule]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_with_rule_body(date: Date, style: i64, rule: i64) -> R<String> {
    let n = ord_of(date);
    era_of_ord(n)?; // 1873〜2099 年の外は RANGE（style・rule より先）
    if !(0..=3).contains(&style) {
        return Err(invalid("style は 0〜3 です").with_code(com::BAD_ENUM));
    }
    need_rule(rule)?;
    let (g, ey) = era_index_year(n, rule)?;
    let (_, m, d) = from_ord(n);
    let (kanji, letter) = (ERAS[g - 1].name, ERAS[g - 1].abbr);
    Ok(match style {
        0 => format!("{}{}年{}月{}日", kanji, if ey == 1 { "元".to_string() } else { ey.to_string() }, m, d),
        1 => format!("{}{}年{}月{}日", kanji, ey, m, d),
        2 => format!("{}{}.{}.{}", letter, ey, m, d),
        _ => format!("{}{:02}.{:02}.{:02}", letter, ey, m, d),
    })
}

fn eto(i: i64) -> String {
    format!("{}{}", STEMS[(i % 10) as usize], BRANCHES[(i % 12) as usize])
}

/// 年の干支（年の切り替わりは 1 月 1 日で、立春ではない）
pub fn eto_of_year(year: i64) -> R<String> {
    eto_of_year_body(year).map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_ETO_OF_YEAR, &[&year]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn eto_of_year_body(year: i64) -> R<String> {
    need_year(year)?;
    Ok(eto((year - 4).rem_euclid(60)))
}

/// 日の干支（60 日の周期。2000-01-01 は戊午）
pub fn eto_of_day(date: Date) -> R<String> {
    eto_of_day_body(date).map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_CALC_ETO_OF_DAY, &[&Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn eto_of_day_body(date: Date) -> R<String> {
    Ok(eto((ord_of(date) + 1_721_425 + 49).rem_euclid(60)))
}

/// 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）
pub fn school_grade(birth: Date, on: Date) -> R<i64> {
    school_grade_body(birth, on)
        .map_err(|e| e.look(crate::dates_calc::error_codes::LOOK_AGES_SCHOOL_GRADE, &[&Lit("日付"), &Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn school_grade_body(birth: Date, on: Date) -> R<i64> {
    let (b, o) = (ord_of(birth), ord_of(on));
    if o < b {
        return Err(invalid("基準日が生年月日より前です").with_code(dec::BASE_BEFORE_BIRTH));
    }
    let (by, bm, bd) = from_ord(b);
    let (oy, om, _) = from_ord(o);
    let school_year = if om >= 4 { oy } else { oy - 1 };
    let entry = if bm * 100 + bd <= 401 { by + 6 } else { by + 7 };
    let g = school_year - entry + 1;
    Ok(if g < 1 {
        0
    } else if g > 12 {
        13
    } else {
        g
    })
}

