//! 会社のカレンダー（関数 id `dates.calendar.*`・`dates.holidays.list_year` ほか）。

use crate::com_error_detail::{Lit, Look};
use crate::com_error_codes as com;
use crate::dates_calc::error_codes as cec;
use crate::dates_calendar::error_codes as ec;
use crate::dates::error_codes as dec;
use super::error::CalendarError;
use crate::dates_calc::base::{
    atoi, chk, date_of, dim, fmt_date, from_ord, holiday_name, is_dig, iso_wd, need_month, need_year, ord_of,
    parse_iso, range_error, range_error_code, to_ord, HOL_MAX, HOL_MIN, LIST_LIMIT, MAX_ORD, MIN_ORD, WD_KANJI,
};
use crate::dates_calc::Date;
use std::cell::RefCell;
use std::collections::{BTreeSet, HashMap};
use std::rc::Rc;

type R<T> = Result<T, CalendarError>;

/// adjust の寄せ方: そのまま
pub const ADJUST_NONE: i64 = 0;
/// adjust の寄せ方: 翌営業日
pub const ADJUST_NEXT: i64 = 1;
/// adjust の寄せ方: 前営業日
pub const ADJUST_PREV: i64 = 2;
/// adjust の寄せ方: 翌営業日（月をまたぐなら前営業日）
pub const ADJUST_NEXT_OR_PREV: i64 = 3;
/// adjust の寄せ方: 前営業日（月をまたぐなら翌営業日）
pub const ADJUST_PREV_OR_NEXT: i64 = 4;

const CAL_WD: [&str; 7] = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"];
const CAL_NAMES: [&str; 7] = ["base", "weekly", "nth", "yearly", "holiday", "dates", "work"];
const CAL_BASES: [&str; 4] = ["none", "std", "bank", "gov"];

fn bad(code: &'static str) -> CalendarError {
    CalendarError::invalid_at(None).with_code(code)
}

fn bad_at(code: &'static str, w: &str) -> CalendarError {
    CalendarError::invalid_at(Some(w)).with_code(code)
}

/// 読み込んだカレンダーの定義
pub(crate) struct Cal {
    base: String,
    weekly: BTreeSet<i64>,
    /// (n, 曜日)
    nth: Vec<(i64, i64)>,
    /// (始め, 終わり)。100 * 月 + 日
    yearly: Vec<(i64, i64)>,
    dates: Vec<(i64, i64)>,
    work: Vec<(i64, i64)>,
    text: String,
    uses_holiday: bool,
}

fn items(value: &str) -> Vec<&str> {
    if value.is_empty() {
        Vec::new()
    } else {
        value.split(',').collect()
    }
}

fn parse_md(t: &str, name: &str, idx: usize) -> R<i64> {
    let b = t.as_bytes();
    let w = format!("{}:{}", name, idx);
    if !t.is_ascii() || b.len() != 5 || b[2] != b'-' || !is_dig(&t[..2]) || !is_dig(&t[3..]) {
        return Err(bad_at(ec::BAD_YEARLY_ITEM, &w));
    }
    let (m, d) = (atoi(&t[..2]), atoi(&t[3..]));
    if !(1..=12).contains(&m) || d < 1 || d > dim(2000, m) {
        // 2/29 は書いてよい（うるう年だけ休み）
        return Err(bad_at(ec::BAD_YEARLY_ITEM, &w));
    }
    Ok(m * 100 + d)
}

fn parse_date_item(t: &str, name: &str, idx: usize) -> R<(i64, i64)> {
    let w = format!("{}:{}", name, idx);
    let parts: Vec<&str> = t.split("..").collect();
    if parts.len() > 2 {
        return Err(bad_at(ec::BAD_DATE_ITEM, &w));
    }
    let a = parse_iso(parts[0]).map_err(|_| bad_at(ec::BAD_DATE_ITEM, &w))?;
    let b = if parts.len() == 1 { a } else { parse_iso(parts[1]).map_err(|_| bad_at(ec::BAD_DATE_ITEM, &w))? };
    if a > b {
        return Err(bad_at(ec::BAD_DATE_ITEM, &w));
    }
    Ok((a, b))
}

fn fmt_md(v: i64) -> String {
    format!("{:02}-{:02}", v / 100, v % 100)
}

fn fmt_ranges(v: &[(i64, i64)], f: &dyn Fn(i64) -> String) -> String {
    v.iter()
        .map(|&(a, b)| if a == b { f(a) } else { format!("{}..{}", f(a), f(b)) })
        .collect::<Vec<_>>()
        .join(",")
}

/// カレンダーの定義を読む。決め: 空の区切り（末尾の `;` など）は無視。`名前` だけで `=` が無いものは INVALID@名前。
/// 値が空の `weekly=` などの並びは「なし」、`base=`・`holiday=` は INVALID@名前。
fn parse_calendar_uncached(text: &str) -> R<Cal> {
    let mut cal = Cal {
        base: "none".to_string(),
        weekly: BTreeSet::new(),
        nth: Vec::new(),
        yearly: Vec::new(),
        dates: Vec::new(),
        work: Vec::new(),
        text: String::new(),
        uses_holiday: false,
    };
    let mut holiday = "none".to_string();
    let s: String = text.chars().filter(|c| !matches!(c, ' ' | '\t' | '\r' | '\n' | '　')).collect();
    let mut seen: BTreeSet<&str> = BTreeSet::new();
    for seg in s.split(';') {
        if seg.is_empty() {
            continue;
        }
        let (name, value, has_eq) = match seg.find('=') {
            Some(i) => (&seg[..i], &seg[i + 1..], true),
            None => (seg, "", false),
        };
        let known = match CAL_NAMES.iter().find(|n| **n == name) {
            Some(k) => *k,
            None => return Err(bad_at(ec::UNKNOWN_OR_DUPLICATE_NAME, name)),
        };
        if !seen.insert(known) {
            return Err(bad_at(ec::UNKNOWN_OR_DUPLICATE_NAME, name));
        }
        if !has_eq {
            return Err(bad_at(ec::MISSING_EQUALS, name));
        }
        match known {
            "base" => {
                if !CAL_BASES.contains(&value) {
                    return Err(bad_at(ec::BAD_BASE_OR_HOLIDAY, name));
                }
                cal.base = value.to_string();
            }
            "holiday" => {
                if value != "jp" && value != "none" {
                    return Err(bad_at(ec::BAD_BASE_OR_HOLIDAY, name));
                }
                holiday = value.to_string();
            }
            "weekly" => {
                for (i, t) in items(value).iter().enumerate() {
                    match CAL_WD.iter().position(|w| w == t) {
                        Some(k) => {
                            cal.weekly.insert(k as i64 + 1);
                        }
                        None => return Err(bad_at(ec::BAD_WEEKLY_OR_NTH, &format!("weekly:{}", i + 1))),
                    }
                }
            }
            "nth" => {
                let mut got: BTreeSet<(i64, i64)> = BTreeSet::new();
                for (i, t) in items(value).iter().enumerate() {
                    let w = format!("nth:{}", i + 1);
                    let cs: Vec<char> = t.chars().collect();
                    let split = cs.len().saturating_sub(3);
                    let wd_s: String = cs[split..].iter().collect();
                    let head: String = cs[..split].iter().collect();
                    let k = CAL_WD.iter().position(|x| *x == wd_s).ok_or_else(|| bad_at(ec::BAD_WEEKLY_OR_NTH, &w))?;
                    if !["1", "2", "3", "4", "5", "-1", "-2", "-3", "-4", "-5"].contains(&head.as_str()) {
                        return Err(bad_at(ec::BAD_WEEKLY_OR_NTH, &w));
                    }
                    got.insert((head.parse::<i64>().unwrap_or(0), k as i64 + 1));
                }
                let mut v: Vec<(i64, i64)> = got.into_iter().collect();
                v.sort_by_key(|&(n, w)| (w, n));
                cal.nth = v;
            }
            "yearly" => {
                let mut got: BTreeSet<(i64, i64)> = BTreeSet::new();
                for (i, t) in items(value).iter().enumerate() {
                    let parts: Vec<&str> = t.split("..").collect();
                    if parts.len() > 2 {
                        return Err(bad_at(ec::BAD_YEARLY_ITEM, &format!("yearly:{}", i + 1)));
                    }
                    let a = parse_md(parts[0], "yearly", i + 1)?;
                    let b = if parts.len() == 1 { a } else { parse_md(parts[1], "yearly", i + 1)? };
                    got.insert((a, b));
                }
                cal.yearly = got.into_iter().collect();
            }
            _ => {
                // dates / work
                let mut got: BTreeSet<(i64, i64)> = BTreeSet::new();
                for (i, t) in items(value).iter().enumerate() {
                    got.insert(parse_date_item(t, known, i + 1)?);
                }
                let v: Vec<(i64, i64)> = got.into_iter().collect();
                if known == "dates" {
                    cal.dates = v;
                } else {
                    cal.work = v;
                }
            }
        }
    }
    cal.uses_holiday = cal.base != "none" || holiday == "jp";
    // 決まった形
    let mut parts: Vec<String> = Vec::new();
    if seen.contains("base") {
        parts.push(format!("base={}", cal.base));
    }
    if !cal.weekly.is_empty() {
        let w: Vec<&str> = cal.weekly.iter().map(|w| CAL_WD[(*w - 1) as usize]).collect();
        parts.push(format!("weekly={}", w.join(",")));
    }
    if !cal.nth.is_empty() {
        let n: Vec<String> = cal.nth.iter().map(|&(n, w)| format!("{}{}", n, CAL_WD[(w - 1) as usize])).collect();
        parts.push(format!("nth={}", n.join(",")));
    }
    if !cal.yearly.is_empty() {
        parts.push(format!("yearly={}", fmt_ranges(&cal.yearly, &fmt_md)));
    }
    if seen.contains("holiday") {
        parts.push(format!("holiday={}", holiday));
    }
    if !cal.dates.is_empty() {
        parts.push(format!("dates={}", fmt_ranges(&cal.dates, &fmt_date)));
    }
    if !cal.work.is_empty() {
        parts.push(format!("work={}", fmt_ranges(&cal.work, &fmt_date)));
    }
    cal.text = parts.join(";");
    Ok(cal)
}

thread_local! {
    static CAL_CACHE: RefCell<HashMap<String, Rc<Cal>>> = RefCell::new(HashMap::new());
}

/// 定義を読む（同じ定義の読み直しを避ける小さな入れ物つき）
pub(crate) fn parse_calendar(text: &str) -> R<Rc<Cal>> {
    if let Some(c) = CAL_CACHE.with(|c| c.borrow().get(text).cloned()) {
        return Ok(c);
    }
    let cal = Rc::new(parse_calendar_uncached(text)?);
    CAL_CACHE.with(|c| {
        let mut c = c.borrow_mut();
        if c.len() >= 256 {
            c.clear();
        }
        c.insert(text.to_string(), Rc::clone(&cal));
    });
    Ok(cal)
}

fn in_ranges(n: i64, rs: &[(i64, i64)]) -> bool {
    rs.iter().any(|&(a, b)| a <= n && n <= b)
}

impl Cal {
    /// 休みの理由。営業日なら None
    pub(crate) fn closed_reason(&self, n: i64) -> R<Option<String>> {
        if in_ranges(n, &self.work) {
            return Ok(None); // 決め: work に当たれば祝日の範囲も見ずに営業日
        }
        let (y, m, d) = from_ord(n);
        if self.uses_holiday && !(HOL_MIN..=HOL_MAX).contains(&y) {
            return Err(range_error_code("日付が範囲外です", dec::HOLIDAY_YEAR_OUT_OF_RANGE).into());
        }
        let w = iso_wd(n);
        if self.base != "none" {
            if w == 6 {
                return Ok(Some("土曜".to_string()));
            }
            if w == 7 {
                return Ok(Some("日曜".to_string()));
            }
        }
        if self.uses_holiday {
            if let Some(h) = holiday_name(n)? {
                return Ok(Some(h.to_string()));
            }
        }
        if self.base == "bank" && ((m == 12 && d == 31) || (m == 1 && d <= 3)) {
            return Ok(Some("年末年始".to_string()));
        }
        if self.base == "gov" && ((m == 12 && d >= 29) || (m == 1 && d <= 3)) {
            return Ok(Some("年末年始".to_string()));
        }
        if self.weekly.contains(&w) {
            return Ok(Some("毎週".to_string()));
        }
        if !self.nth.is_empty() {
            let k = (d - 1) / 7 + 1;
            let back = (dim(y, m) - d) / 7 + 1;
            for &(nn, ww) in &self.nth {
                if ww == w && (k == nn || back == -nn) {
                    let wk = WD_KANJI[(w - 1) as usize];
                    return Ok(Some(if nn > 0 {
                        format!("第{}{}曜", nn, wk)
                    } else if nn == -1 {
                        format!("最終{}曜", wk)
                    } else {
                        format!("後ろから第{}{}曜", -nn, wk)
                    }));
                }
            }
        }
        let md = m * 100 + d;
        for &(a, b) in &self.yearly {
            let hit = if a <= b { a <= md && md <= b } else { md >= a || md <= b };
            if hit {
                return Ok(Some("毎年".to_string()));
            }
        }
        if in_ranges(n, &self.dates) {
            return Ok(Some("指定日".to_string()));
        }
        Ok(None)
    }

    pub(crate) fn is_bd(&self, n: i64) -> R<bool> {
        Ok(self.closed_reason(n)?.is_none())
    }

    /// n の次（direction=1）か前（-1）の営業日。LIST_LIMIT 日探して無ければ RANGE
    pub(crate) fn step(&self, n: i64, direction: i64) -> R<i64> {
        let mut c = n;
        for _ in 0..LIST_LIMIT {
            c += direction;
            if !(MIN_ORD..=MAX_ORD).contains(&c) {
                return Err(range_error("日付が範囲外です").into());
            }
            if self.is_bd(c)? {
                return Ok(c);
            }
        }
        Err(range_error_code("営業日が見つかりません", ec::NO_BUSINESS_DAY_IN_LIMIT).into())
    }

    fn nth_bd(&self, y: i64, m: i64, k: i64) -> R<i64> {
        if k == 0 {
            return Err(bad(dec::BAD_NTH_OR_MONTH));
        }
        need_month(m)?;
        need_year(y)?;
        let first = to_ord(y, m, 1);
        let last = first + dim(y, m) - 1;
        let want = k.abs();
        let mut cnt = 0;
        let mut n = if k > 0 { first } else { last };
        while n >= first && n <= last {
            if self.is_bd(n)? {
                cnt += 1;
                if cnt == want {
                    return Ok(n);
                }
            }
            n += if k > 0 { 1 } else { -1 };
        }
        Err(bad(dec::NOT_ENOUGH_BUSINESS_DAYS))
    }
}

/// 定義を検査して決まった形に並べ直す。誤りは [`CalendarError`]（`location` に場所）
pub fn normalize(calendar: &str) -> R<String> {
    normalize_body(calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_NORMALIZE, &[&calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn normalize_body(calendar: &str) -> R<String> {
    Ok(parse_calendar(calendar)?.text.clone())
}

/// 営業日か
pub fn is_business_day(date: Date, calendar: &str) -> R<bool> {
    is_business_day_body(date, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_IS_BUSINESS_DAY, &[&Lit("日付"), &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_business_day_body(date: Date, calendar: &str) -> R<bool> {
    let n = ord_of(date);
    parse_calendar(calendar)?.is_bd(n)
}

/// 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら None
pub fn closed_reason(date: Date, calendar: &str) -> R<Option<String>> {
    closed_reason_body(date, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_CLOSED_REASON, &[&Lit("日付"), &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn closed_reason_body(date: Date, calendar: &str) -> R<Option<String>> {
    let n = ord_of(date);
    parse_calendar(calendar)?.closed_reason(n)
}

/// その日より後の最初の営業日
pub fn next_business_day(date: Date, calendar: &str) -> R<Date> {
    next_business_day_body(date, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_NEXT_BUSINESS_DAY, &[&Lit("日付"), &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn next_business_day_body(date: Date, calendar: &str) -> R<Date> {
    let n = ord_of(date);
    let c = parse_calendar(calendar)?;
    Ok(date_of(c.step(n, 1)?)?)
}

/// その日より前の最初の営業日
pub fn prev_business_day(date: Date, calendar: &str) -> R<Date> {
    prev_business_day_body(date, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_PREV_BUSINESS_DAY, &[&Lit("日付"), &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn prev_business_day_body(date: Date, calendar: &str) -> R<Date> {
    let n = ord_of(date);
    let c = parse_calendar(calendar)?;
    Ok(date_of(c.step(n, -1)?)?)
}

/// n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）
pub fn add_business_days(date: Date, n: i64, calendar: &str) -> R<Date> {
    add_business_days_body(date, n, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_ADD_BUSINESS_DAYS, &[&Lit("日付"), &n, &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn add_business_days_body(date: Date, n: i64, calendar: &str) -> R<Date> {
    let mut d = ord_of(date);
    let c = parse_calendar(calendar)?;
    let s = if n >= 0 { 1 } else { -1 };
    for _ in 0..n.unsigned_abs() {
        d = c.step(d, s)?;
    }
    Ok(date_of(d)?)
}

/// 営業日に寄せる（mode は `ADJUST_*`。外は INVALID）
pub fn adjust(date: Date, mode: i64, calendar: &str) -> R<Date> {
    adjust_body(date, mode, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_ADJUST, &[&Lit("日付"), &mode, &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn adjust_body(date: Date, mode: i64, calendar: &str) -> R<Date> {
    let n = ord_of(date);
    if !(0..=4).contains(&mode) {
        return Err(bad(com::BAD_ENUM)); // 列挙の番号の誤りは、定義の誤りより先
    }
    let c = parse_calendar(calendar)?;
    if mode == 0 || c.is_bd(n)? {
        return Ok(date_of(n)?);
    }
    if mode == 1 {
        return Ok(date_of(c.step(n, 1)?)?);
    }
    if mode == 2 {
        return Ok(date_of(c.step(n, -1)?)?);
    }
    let ym = |x: i64| {
        let (y, m, _) = from_ord(x);
        (y, m)
    };
    if mode == 3 {
        let f = c.step(n, 1)?;
        return Ok(date_of(if ym(f) == ym(n) { f } else { c.step(n, -1)? })?);
    }
    let p = c.step(n, -1)?;
    Ok(date_of(if ym(p) == ym(n) { p } else { c.step(n, 1)? })?)
}

/// 両端を含む営業日数。from が後なら負
pub fn count_business_days(from_date: Date, to_date: Date, calendar: &str) -> R<i64> {
    count_business_days_body(from_date, to_date, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_COUNT_BUSINESS_DAYS, &[&Lit("日付"), &Lit("日付"), &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn count_business_days_body(from_date: Date, to_date: Date, calendar: &str) -> R<i64> {
    let (mut a, mut b) = (ord_of(from_date), ord_of(to_date));
    let c = parse_calendar(calendar)?;
    let mut sign = 1;
    if a > b {
        std::mem::swap(&mut a, &mut b);
        sign = -1;
    }
    let mut cnt = 0;
    for n in a..=b {
        if c.is_bd(n)? {
            cnt += 1;
        }
    }
    Ok(cnt * sign)
}

/// 両端を含む営業日の一覧。3,700 個を超えると RANGE
pub fn list_business_days(from_date: Date, to_date: Date, calendar: &str) -> R<Vec<Date>> {
    list_business_days_body(from_date, to_date, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_LIST_BUSINESS_DAYS, &[&Lit("日付"), &Lit("日付"), &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn list_business_days_body(from_date: Date, to_date: Date, calendar: &str) -> R<Vec<Date>> {
    let (a, b) = (ord_of(from_date), ord_of(to_date));
    let c = parse_calendar(calendar)?;
    let mut out = Vec::new();
    for n in a..=b {
        if c.is_bd(n)? {
            out.push(date_of(n)?);
            if out.len() > LIST_LIMIT {
                return Err(range_error_code("一覧が 3,700 個を超えます", cec::LIST_TOO_LONG).into());
            }
        }
    }
    Ok(out)
}

/// 休みの日と理由の表 `[[YYYY-MM-DD, 理由], ...]`。3,700 行を超えると RANGE
pub fn list_closed_days(from_date: Date, to_date: Date, calendar: &str) -> R<Vec<Vec<String>>> {
    list_closed_days_body(from_date, to_date, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_LIST_CLOSED_DAYS, &[&Lit("日付"), &Lit("日付"), &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn list_closed_days_body(from_date: Date, to_date: Date, calendar: &str) -> R<Vec<Vec<String>>> {
    let (a, b) = (ord_of(from_date), ord_of(to_date));
    let c = parse_calendar(calendar)?;
    let mut out = Vec::new();
    for n in a..=b {
        if let Some(r) = c.closed_reason(n)? {
            out.push(vec![fmt_date(n), r]);
            if out.len() > LIST_LIMIT {
                return Err(range_error_code("一覧が 3,700 個を超えます", cec::LIST_TOO_LONG).into());
            }
        }
    }
    Ok(out)
}

/// その月の営業日数
pub fn business_days_in_month(year: i64, month: i64, calendar: &str) -> R<i64> {
    business_days_in_month_body(year, month, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH, &[&year, &month, &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn business_days_in_month_body(year: i64, month: i64, calendar: &str) -> R<i64> {
    let c = parse_calendar(calendar)?;
    need_month(month)?;
    need_year(year)?;
    let first = to_ord(year, month, 1);
    let mut cnt = 0;
    for n in first..first + dim(year, month) {
        if c.is_bd(n)? {
            cnt += 1;
        }
    }
    Ok(cnt)
}

/// 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID
pub fn nth_business_day(year: i64, month: i64, n: i64, calendar: &str) -> R<Date> {
    nth_business_day_body(year, month, n, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_NTH_BUSINESS_DAY, &[&year, &month, &n, &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn nth_business_day_body(year: i64, month: i64, n: i64, calendar: &str) -> R<Date> {
    let c = parse_calendar(calendar)?;
    Ok(date_of(c.nth_bd(year, month, n)?)?)
}

/// 月の最後の営業日
pub fn last_business_day(year: i64, month: i64, calendar: &str) -> R<Date> {
    last_business_day_body(year, month, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_LAST_BUSINESS_DAY, &[&year, &month, &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn last_business_day_body(year: i64, month: i64, calendar: &str) -> R<Date> {
    let c = parse_calendar(calendar)?;
    Ok(date_of(c.nth_bd(year, month, -1)?)?)
}

// ---- 祝日の一覧（1955〜2099 年だけ。外は RANGE）

fn hol_rows(a: i64, b: i64) -> R<Vec<Vec<String>>> {
    let mut rows = Vec::new();
    for n in a..=b {
        if let Some(h) = holiday_name(n)? {
            rows.push(vec![fmt_date(n), h.to_string()]);
            if rows.len() > LIST_LIMIT {
                return Err(range_error_code("一覧が 3,700 個を超えます", cec::LIST_TOO_LONG).into()); // 祝日の表の更新に備えた守り
            }
        }
    }
    Ok(rows)
}

/// その年の祝日の表 `[[YYYY-MM-DD, 名前], ...]`（振替休日・国民の休日を含む）
pub fn holidays_list_year(year: i64) -> R<Vec<Vec<String>>> {
    holidays_list_year_body(year)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_HOLIDAYS_LIST_YEAR, &[&year]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn holidays_list_year_body(year: i64) -> R<Vec<Vec<String>>> {
    if !(HOL_MIN..=HOL_MAX).contains(&year) {
        return Err(range_error_code("日付が範囲外です", dec::HOLIDAY_YEAR_OUT_OF_RANGE).into());
    }
    hol_rows(to_ord(year, 1, 1), to_ord(year, 12, 31))
}

/// 期間の祝日の表
pub fn holidays_list_range(from_date: Date, to_date: Date) -> R<Vec<Vec<String>>> {
    holidays_list_range_body(from_date, to_date)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_HOLIDAYS_LIST_RANGE, &[&Lit("日付"), &Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn holidays_list_range_body(from_date: Date, to_date: Date) -> R<Vec<Vec<String>>> {
    let (a, b) = (ord_of(from_date), ord_of(to_date));
    for n in [a, b] {
        if !(HOL_MIN..=HOL_MAX).contains(&from_ord(n).0) {
            return Err(range_error_code("日付が範囲外です", dec::HOLIDAY_YEAR_OUT_OF_RANGE).into());
        }
    }
    hol_rows(a, b)
}

/// その日より後の最初の祝日 `[YYYY-MM-DD, 名前]`。2099 年を超えるなら RANGE
pub fn next_holiday(date: Date) -> R<Vec<String>> {
    next_holiday_body(date)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_HOLIDAYS_NEXT_HOLIDAY, &[&Lit("日付")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn next_holiday_body(date: Date) -> R<Vec<String>> {
    let n = ord_of(date);
    if !(HOL_MIN..=HOL_MAX).contains(&from_ord(n).0) {
        return Err(range_error_code("日付が範囲外です", dec::HOLIDAY_YEAR_OUT_OF_RANGE).into());
    }
    let last = to_ord(HOL_MAX, 12, 31);
    for c in n + 1..=last {
        if let Some(h) = holiday_name(c)? {
            return Ok(vec![fmt_date(c), h.to_string()]);
        }
    }
    Err(range_error_code("日付が範囲外です", dec::HOLIDAY_YEAR_OUT_OF_RANGE).into())
}

// ---- 営業時間

/// 時刻 `HH:MM` → 0 時からの分
pub(crate) fn hm(t: &str, allow24: bool, code: &'static str) -> R<i64> {
    let b = t.as_bytes();
    if !t.is_ascii() || b.len() != 5 || b[2] != b':' || !is_dig(&t[..2]) || !is_dig(&t[3..]) {
        return Err(bad(code));
    }
    let (h, mi) = (atoi(&t[..2]), atoi(&t[3..]));
    if mi > 59 || h > 24 || (h == 24 && (mi != 0 || !allow24)) {
        return Err(bad(code));
    }
    Ok(h * 60 + mi)
}

/// 営業時間の定義 `09:00-12:00,13:00-18:00` → [(開始の分, 終了の分)]。誤りは INVALID。
/// 決め: 空白は許さない。時間帯が接している（09:00-12:00,12:00-13:00）のは可。
pub(crate) fn parse_hours(text: &str) -> R<Vec<(i64, i64)>> {
    if text.is_empty() {
        return Err(bad(ec::BAD_HOURS));
    }
    let mut out: Vec<(i64, i64)> = Vec::new();
    for part in text.split(',') {
        let b = part.as_bytes();
        if !part.is_ascii() || b.len() != 11 || b[5] != b'-' {
            return Err(bad(ec::BAD_HOURS));
        }
        let (a, e) = (hm(&part[..5], false, ec::BAD_HOURS)?, hm(&part[6..], true, ec::BAD_HOURS)?);
        if a >= e || out.last().is_some_and(|l| a < l.1) {
            return Err(bad(ec::BAD_HOURS));
        }
        out.push((a, e));
    }
    Ok(out)
}

/// `YYYY-MM-DD HH:MM` → (通日, 0 時からの分)。形の誤りは INVALID
pub(crate) fn parse_dt(s: &str) -> R<(i64, i64)> {
    // 文字数（コードポイント）で数える。ASCII 以外が混じっても、手本と同じ順で日付・時刻の誤りを出す
    let cs: Vec<char> = s.chars().collect();
    if cs.len() != 16 || cs[10] != ' ' {
        return Err(bad(ec::BAD_DATETIME));
    }
    let (date_part, time_part): (String, String) = (cs[..10].iter().collect(), cs[11..].iter().collect());
    let n = parse_iso(&date_part)?;
    Ok((n, hm(&time_part, false, ec::BAD_DATETIME)?))
}

pub(crate) fn fmt_dt(n: i64, t: i64) -> R<String> {
    let (mut n, mut t) = (n, t);
    if t >= 1440 {
        n += 1;
        t -= 1440;
        chk(n)?;
    }
    Ok(format!("{} {:02}:{:02}", fmt_date(n), t / 60, t % 60))
}

/// 営業時間だけを数えて minutes 分後の日時（`YYYY-MM-DD HH:MM`）。hours は `09:00-12:00,13:00-18:00` の形
pub fn add_business_minutes(datetime: &str, minutes: i64, hours: &str, calendar: &str) -> R<String> {
    add_business_minutes_body(datetime, minutes, hours, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_ADD_BUSINESS_MINUTES, &[&datetime, &minutes, &hours, &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn add_business_minutes_body(datetime: &str, minutes: i64, hours: &str, calendar: &str) -> R<String> {
    let (n, mut t) = parse_dt(datetime)?;
    if minutes < 0 {
        return Err(bad(ec::NEGATIVE_MINUTES));
    }
    let periods = parse_hours(hours)?;
    let c = parse_calendar(calendar)?;
    let mut day = n;
    if !c.is_bd(day)? {
        day = c.step(day, 1)?;
        t = 0;
    }
    let mut remaining = minutes;
    loop {
        for &(s, e) in &periods {
            if e <= t {
                continue; // もう終わった時間帯
            }
            let start = s.max(t);
            if remaining <= e - start {
                return fmt_dt(day, start + remaining);
            }
            remaining -= e - start;
        }
        day = c.step(day, 1)?;
        t = 0;
    }
}

/// 2 つの日時の間の営業時間（分）。from が後なら負
pub fn business_minutes_between(from_datetime: &str, to_datetime: &str, hours: &str, calendar: &str) -> R<i64> {
    business_minutes_between_body(from_datetime, to_datetime, hours, calendar)
        .map_err(|e| e.look(crate::dates_calendar::error_codes::LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN, &[&from_datetime, &to_datetime, &hours, &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn business_minutes_between_body(from_datetime: &str, to_datetime: &str, hours: &str, calendar: &str) -> R<i64> {
    let mut a = parse_dt(from_datetime)?;
    let mut b = parse_dt(to_datetime)?;
    let periods = parse_hours(hours)?;
    let c = parse_calendar(calendar)?;
    let mut sign = 1;
    if a > b {
        std::mem::swap(&mut a, &mut b);
        sign = -1;
    }
    let mut total = 0;
    for n in a.0..=b.0 {
        if !c.is_bd(n)? {
            continue;
        }
        let lo = if n == a.0 { a.1 } else { 0 };
        let hi = if n == b.0 { b.1 } else { 1440 };
        for &(s, e) in &periods {
            total += (e.min(hi) - s.max(lo)).max(0);
        }
    }
    Ok(total * sign)
}
