use crate::com_error_codes as com;
use crate::dates::error_codes as ec;
use super::error::DateError;
use std::fmt;

/// 曜日
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Weekday {
    /// 月曜
    Monday,
    /// 火曜
    Tuesday,
    /// 水曜
    Wednesday,
    /// 木曜
    Thursday,
    /// 金曜
    Friday,
    /// 土曜
    Saturday,
    /// 日曜
    Sunday,
}

/// 年月日だけを持つ日付（グレゴリオ暦・年は 1〜9999）。時刻やタイムゾーンは持たない。
///
/// 大小比較は日付の前後と一致する。
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Date {
    year: i32,
    month: u8,
    day: u8,
}

/// うるう年か
pub(crate) fn is_leap_year(y: i32) -> bool {
    (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
}

/// 月の日数（月は 1〜12）
pub(crate) fn days_in_month(y: i32, m: u32) -> u32 {
    match m {
        2 => {
            if is_leap_year(y) {
                29
            } else {
                28
            }
        }
        4 | 6 | 9 | 11 => 30,
        _ => 31,
    }
}

impl Date {
    /// 扱える最初の年
    pub const MIN_YEAR: i32 = 1;
    /// 扱える最後の年
    pub const MAX_YEAR: i32 = 9999;

    /// 年月日から日付を作る。存在しない日付は INVALID、年が 1〜9999 の外なら RANGE。
    pub fn new(year: i32, month: u32, day: u32) -> Result<Date, DateError> {
        if !(Self::MIN_YEAR..=Self::MAX_YEAR).contains(&year) {
            return Err(DateError::range(format!("年は 1〜9999 だけ扱えます: {}", year)).with_code(ec::YEAR_OUT_OF_RANGE));
        }
        if !(1..=12).contains(&month) || day < 1 || day > days_in_month(year, month) {
            return Err(DateError::invalid(format!(
                "存在しない日付です: {}-{}-{}",
                year, month, day
            )).with_code(com::NO_SUCH_DATE));
        }
        Ok(Date {
            year,
            month: month as u8,
            day: day as u8,
        })
    }

    /// 定数の日付を作る（正しい日付だけを渡すこと）
    pub(crate) const fn ymd(year: i32, month: u32, day: u32) -> Date {
        Date {
            year,
            month: month as u8,
            day: day as u8,
        }
    }

    /// `YYYY-MM-DD` の文字列から読む（正解表用）。読めなければ PARSE。
    pub fn parse_iso(s: &str) -> Result<Date, DateError> {
        let bad = || DateError::parse(format!("YYYY-MM-DD として読めません: {}", s));
        let parts: Vec<&str> = s.split('-').collect();
        if parts.len() != 3 || parts[0].len() != 4 || parts[1].len() != 2 || parts[2].len() != 2 {
            return Err(bad());
        }
        let mut n = [0u32; 3];
        for (i, p) in parts.iter().enumerate() {
            if !p.bytes().all(|b| b.is_ascii_digit()) {
                return Err(bad());
            }
            n[i] = p.parse().map_err(|_| bad())?;
        }
        Date::new(n[0] as i32, n[1], n[2])
    }

    /// 年
    pub fn year(self) -> i32 {
        self.year
    }

    /// 月（1〜12）
    pub fn month(self) -> u32 {
        self.month as u32
    }

    /// 日（1〜31）
    pub fn day(self) -> u32 {
        self.day as u32
    }

    /// 1970-01-01 からの日数
    pub fn to_days(self) -> i64 {
        let y = i64::from(self.year) - if self.month <= 2 { 1 } else { 0 };
        let era = y.div_euclid(400);
        let yoe = y - era * 400;
        let m = i64::from(self.month);
        let mp = (m + 9) % 12;
        let doy = (153 * mp + 2) / 5 + i64::from(self.day) - 1;
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
        era * 146_097 + doe - 719_468
    }

    /// 1970-01-01 からの日数から日付を作る。年が 1〜9999 の外なら RANGE。
    pub fn from_days(days: i64) -> Result<Date, DateError> {
        let z = days + 719_468;
        let era = z.div_euclid(146_097);
        let doe = z - era * 146_097;
        let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
        let mp = (5 * doy + 2) / 153;
        let d = doy - (153 * mp + 2) / 5 + 1;
        let m = if mp < 10 { mp + 3 } else { mp - 9 };
        let y = yoe + era * 400 + if m <= 2 { 1 } else { 0 };
        if !(1..=9999).contains(&y) {
            return Err(DateError::range("日付が範囲外になりました").with_code(ec::DATE_OUT_OF_RANGE));
        }
        Ok(Date {
            year: y as i32,
            month: m as u8,
            day: d as u8,
        })
    }

    /// n 日後（負なら前）。年が 1〜9999 の外になれば RANGE。
    pub fn plus_days(self, n: i64) -> Result<Date, DateError> {
        Date::from_days(self.to_days() + n)
    }

    /// 曜日
    pub fn weekday(self) -> Weekday {
        match (self.to_days() + 3).rem_euclid(7) {
            0 => Weekday::Monday,
            1 => Weekday::Tuesday,
            2 => Weekday::Wednesday,
            3 => Weekday::Thursday,
            4 => Weekday::Friday,
            5 => Weekday::Saturday,
            _ => Weekday::Sunday,
        }
    }

    /// その月の日数
    pub fn days_in_month(self) -> u32 {
        days_in_month(self.year, self.month as u32)
    }

    /// 2 つの日付の間の日数（`other - self`）
    pub fn days_until(self, other: Date) -> i64 {
        other.to_days() - self.to_days()
    }
}

impl fmt::Display for Date {
    /// `YYYY-MM-DD`
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{:04}-{:02}-{:02}", self.year, self.month, self.day)
    }
}
