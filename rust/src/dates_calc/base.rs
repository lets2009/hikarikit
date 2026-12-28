//! 日付の拡充（dates_calc・dates_text・dates_calendar・koyomi）の共通の部品。
//!
//! 日付は 0001-01-01 を 1 とする通日（整数）で計算する（先発グレゴリオ暦）。公開の関数は [`Date`] で受け渡し、
//! 境目（[`ord_of`]・[`date_of`]）だけで通日と変換する。

use crate::dates::error_codes as dec;
use crate::com_error_codes as com;
use crate::dates_calc::error_codes as ec;
use crate::dates::{Date, DateError};
use std::cell::RefCell;
use std::collections::HashMap;

/// 一覧の要素・営業日を探す日数の上限
pub const LIST_LIMIT: usize = 3700;
/// 祝日の範囲（年）
pub const HOL_MIN: i64 = 1955;
/// 祝日の範囲（年）
pub const HOL_MAX: i64 = 2099;
/// 和暦の範囲（年）
pub const WAREKI_MIN_YEAR: i64 = 1873;
/// 和暦の範囲（年）
pub const WAREKI_MAX_YEAR: i64 = 2099;
/// 0001-01-01 の通日
pub const MIN_ORD: i64 = 1;
/// 9999-12-31 の通日
pub const MAX_ORD: i64 = 3_652_059;

const CUM: [i64; 12] = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];

/// 範囲外（RANGE）。番号は日付の範囲外（`HK-DATE-0002`）
pub fn range_error(msg: &str) -> DateError {
    DateError::range(msg).with_code(dec::DATE_OUT_OF_RANGE)
}

/// 範囲外（RANGE）。番号を指定する
pub fn range_error_code(msg: &str, code: &'static str) -> DateError {
    DateError::range(msg).with_code(code)
}

/// 不正な値（INVALID）
pub fn invalid(msg: &str) -> DateError {
    DateError::invalid(msg)
}

/// 読み取れない（PARSE）
pub fn parse_error(msg: &str) -> DateError {
    DateError::parse(msg)
}

/// うるう年か
pub const fn is_leap(y: i64) -> bool {
    (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
}

/// 月の日数
pub const fn dim(y: i64, m: i64) -> i64 {
    match m {
        2 => {
            if is_leap(y) {
                29
            } else {
                28
            }
        }
        4 | 6 | 9 | 11 => 30,
        _ => 31,
    }
}

/// 年月日 → 通日（0001-01-01 = 1。年は 1 以上）
pub const fn to_ord(y: i64, m: i64, d: i64) -> i64 {
    let y1 = y - 1;
    let leap = if m > 2 && is_leap(y) { 1 } else { 0 };
    y1 * 365 + y1 / 4 - y1 / 100 + y1 / 400 + CUM[(m - 1) as usize] + leap + d
}

/// 通日 → (年, 月, 日)
pub fn from_ord(n: i64) -> (i64, i64, i64) {
    let n0 = n - 1;
    let q400 = n0.div_euclid(146_097);
    let mut r = n0.rem_euclid(146_097);
    let q100 = (r / 36_524).min(3);
    r -= q100 * 36_524;
    let q4 = r / 1461;
    r -= q4 * 1461;
    let q1 = (r / 365).min(3);
    r -= q1 * 365;
    let y = q400 * 400 + q100 * 100 + q4 * 4 + q1 + 1;
    let mut m = 1;
    while r >= dim(y, m) {
        r -= dim(y, m);
        m += 1;
    }
    (y, m, r + 1)
}

/// ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜
pub fn iso_wd(n: i64) -> i64 {
    (n - 1).rem_euclid(7) + 1
}

/// 通日が範囲の中か確かめる（外なら RANGE）
pub fn chk(n: i64) -> Result<i64, DateError> {
    if !(MIN_ORD..=MAX_ORD).contains(&n) {
        return Err(range_error("日付が範囲外です"));
    }
    Ok(n)
}

/// 日付 → 通日
pub fn ord_of(d: Date) -> i64 {
    to_ord(i64::from(d.year()), i64::from(d.month()), i64::from(d.day()))
}

/// 通日 → 日付（範囲外は RANGE）
pub fn date_of(n: i64) -> Result<Date, DateError> {
    chk(n)?;
    let (y, m, d) = from_ord(n);
    Date::new(y as i32, m as u32, d as u32)
}

/// 通日 → `YYYY-MM-DD`
pub fn fmt_date(n: i64) -> String {
    let (y, m, d) = from_ord(n);
    format!("{:04}-{:02}-{:02}", y, m, d)
}

/// 1 文字以上の半角数字だけか
pub fn is_dig(s: &str) -> bool {
    !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit())
}

/// 半角数字だけの文字列（`is_dig` 済み）を整数にする。長すぎる数は上限に丸める
pub fn atoi(s: &str) -> i64 {
    let mut n: i64 = 0;
    for b in s.bytes() {
        n = (n * 10 + i64::from(b - b'0')).min(1_000_000_000_000_000);
    }
    n
}

/// `YYYY-MM-DD`（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID
pub fn parse_iso(s: &str) -> Result<i64, DateError> {
    let b = s.as_bytes();
    if !s.is_ascii()
        || b.len() != 10
        || b[4] != b'-'
        || b[7] != b'-'
        || !is_dig(&s[..4])
        || !is_dig(&s[5..7])
        || !is_dig(&s[8..])
    {
        return Err(invalid("YYYY-MM-DD の形ではありません").with_code(ec::DATE_FORMAT));
    }
    let (y, m, d) = (atoi(&s[..4]), atoi(&s[5..7]), atoi(&s[8..]));
    if y < 1 || !(1..=12).contains(&m) || d < 1 || d > dim(y, m) {
        return Err(invalid("存在しない日付です").with_code(com::NO_SUCH_DATE));
    }
    Ok(to_ord(y, m, d))
}

/// `YYYY-MM` → (年, 月)。形の誤り・月が 1〜12 以外は INVALID、0000 年は RANGE
pub fn parse_ym(s: &str) -> Result<(i64, i64), DateError> {
    let b = s.as_bytes();
    if !s.is_ascii() || b.len() != 7 || b[4] != b'-' || !is_dig(&s[..4]) || !is_dig(&s[5..]) {
        return Err(invalid("YYYY-MM の形ではありません").with_code(ec::YEAR_MONTH_FORMAT));
    }
    let (y, m) = (atoi(&s[..4]), atoi(&s[5..]));
    if !(1..=12).contains(&m) {
        return Err(invalid("月は 1〜12 です").with_code(ec::BAD_MONTH));
    }
    if y < 1 {
        return Err(range_error("日付が範囲外です"));
    }
    Ok((y, m))
}

/// 年月 → `YYYY-MM`
pub fn fmt_ym(y: i64, m: i64) -> String {
    format!("{:04}-{:02}", y, m)
}

/// 年月に k か月を足す（結果の年が 1〜9999 の外なら RANGE）
pub fn ym_add(y: i64, m: i64, k: i64) -> Result<(i64, i64), DateError> {
    let t = y * 12 + (m - 1) + k;
    let (y2, m2) = (t.div_euclid(12), t.rem_euclid(12) + 1);
    if !(1..=9999).contains(&y2) {
        return Err(range_error("日付が範囲外です"));
    }
    Ok((y2, m2))
}

/// 年が 1〜9999 か（外なら RANGE）
pub fn need_year(y: i64) -> Result<(), DateError> {
    if !(1..=9999).contains(&y) {
        return Err(range_error_code("年は 1〜9999 です", dec::YEAR_OUT_OF_RANGE));
    }
    Ok(())
}

/// 月が 1〜12 か（外なら INVALID）
pub fn need_month(m: i64) -> Result<(), DateError> {
    if !(1..=12).contains(&m) {
        return Err(invalid("月は 1〜12 です").with_code(ec::BAD_MONTH));
    }
    Ok(())
}

/// 足し算であふれる恐れのある極端に大きな数を RANGE にする（有効な日付の範囲から確実に外れる大きさだけ）
pub fn guard(limit: i64, ns: &[i64]) -> Result<(), DateError> {
    guard_code(limit, ns, dec::DATE_OUT_OF_RANGE)
}

/// [`guard`] の、範囲外の番号を指定する版
pub fn guard_code(limit: i64, ns: &[i64], code: &'static str) -> Result<(), DateError> {
    for &n in ns {
        if n > limit || n < -limit {
            return Err(range_error_code("日付が範囲外です", code));
        }
    }
    Ok(())
}

/// 曜日の漢字（月曜から）
pub const WD_KANJI: [&str; 7] = ["月", "火", "水", "木", "金", "土", "日"];
/// 曜日の英語 3 文字（月曜から）
pub const WD_EN3: [&str; 7] = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
/// 曜日の英語（月曜から）
pub const WD_EN: [&str; 7] = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"];

/// 元号の 1 行
#[derive(Debug, Clone, Copy)]
pub struct EraRow {
    /// 令和
    pub name: &'static str,
    /// R
    pub abbr: &'static str,
    /// 令
    pub short: &'static str,
    /// 初日の通日
    pub start: i64,
    /// 末日の通日（令和は None）
    pub end: Option<i64>,
}

/// 元号の表（明治〜令和）
pub const ERAS: [EraRow; 5] = [
    EraRow { name: "明治", abbr: "M", short: "明", start: to_ord(1868, 1, 25), end: Some(to_ord(1912, 7, 29)) },
    EraRow { name: "大正", abbr: "T", short: "大", start: to_ord(1912, 7, 30), end: Some(to_ord(1926, 12, 24)) },
    EraRow { name: "昭和", abbr: "S", short: "昭", start: to_ord(1926, 12, 25), end: Some(to_ord(1989, 1, 7)) },
    EraRow { name: "平成", abbr: "H", short: "平", start: to_ord(1989, 1, 8), end: Some(to_ord(2019, 4, 30)) },
    EraRow { name: "令和", abbr: "R", short: "令", start: to_ord(2019, 5, 1), end: None },
];

/// 和暦の範囲の初日（1873-01-01）
pub const WAREKI_MIN_ORD: i64 = to_ord(WAREKI_MIN_YEAR, 1, 1);
/// 和暦の範囲の末日（2099-12-31）
pub const WAREKI_MAX_ORD: i64 = to_ord(WAREKI_MAX_YEAR, 12, 31);

/// 通日の元号の行の番号（`ERAS` の添字。1873-01-01〜2099-12-31 の外は RANGE）
pub fn era_of_ord(n: i64) -> Result<usize, DateError> {
    if !(WAREKI_MIN_ORD..=WAREKI_MAX_ORD).contains(&n) {
        return Err(range_error_code("和暦は 1873-01-01〜2099-12-31 だけです", dec::WAREKI_OUT_OF_RANGE));
    }
    for i in (0..ERAS.len()).rev() {
        if n >= ERAS[i].start {
            return Ok(i);
        }
    }
    Err(range_error_code("和暦は 1873-01-01〜2099-12-31 だけです", dec::WAREKI_OUT_OF_RANGE)) // 元号の表の更新に備えた守り
}

/// (元号の行の番号, 元号の年)
pub fn era_parts(n: i64) -> Result<(usize, i64), DateError> {
    let i = era_of_ord(n)?;
    Ok((i, from_ord(n).0 - from_ord(ERAS[i].start).0 + 1))
}

thread_local! {
    static HOL_CACHE: RefCell<HashMap<i64, Option<&'static str>>> = RefCell::new(HashMap::new());
}

/// 祝日の名前。祝日でなければ None。1955〜2099 年の外は RANGE
pub fn holiday_name(n: i64) -> Result<Option<&'static str>, DateError> {
    if let Some(v) = HOL_CACHE.with(|c| c.borrow().get(&n).copied()) {
        return Ok(v);
    }
    let (y, m, d) = from_ord(n);
    if !(HOL_MIN..=HOL_MAX).contains(&y) {
        return Err(range_error_code("祝日は 1955〜2099 年だけです", dec::HOLIDAY_YEAR_OUT_OF_RANGE));
    }
    let name = crate::dates::name_of(Date::new(y as i32, m as u32, d as u32)?)?;
    HOL_CACHE.with(|c| {
        let mut c = c.borrow_mut();
        if c.len() > 20_000 {
            c.clear();
        }
        c.insert(n, name);
    });
    Ok(name)
}
