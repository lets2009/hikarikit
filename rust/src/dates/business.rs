use crate::com_error_detail::{Lit, Look};
use crate::dates::error_codes as ec;
use super::adjust::Adjust;
use super::date::{days_in_month, Date, Weekday};
use super::error::DateError;
use super::holidays;
use std::collections::BTreeSet;

/// 土曜
pub const OFF_SAT: u32 = 0x01;
/// 日曜
pub const OFF_SUN: u32 = 0x02;
/// 祝日・休日
pub const OFF_HOLIDAY: u32 = 0x04;
/// 12/29〜1/3（官公庁・多くの会社）
pub const OFF_YEAREND: u32 = 0x08;
/// 12/31〜1/3（銀行）
pub const OFF_BANK: u32 = 0x10;

/// 休みが続きすぎる設定で止まらないための上限
const MAX_CONSECUTIVE_OFF: i32 = 366;

/// 営業日のカレンダー。作ったあとは変わらない（`with_closed_days` は新しいカレンダーを返す）。
///
/// ```
/// use hikarikit::dates::{BusinessCalendar, Date};
/// let cal = BusinessCalendar::government()
///     .with_closed_days([Date::new(2026, 8, 13).unwrap()]);
/// let d = cal.add_business_days(Date::new(2026, 12, 25).unwrap(), 3).unwrap();
/// assert_eq!(d.to_string(), "2027-01-05");
/// ```
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BusinessCalendar {
    flags: u32,
    closed_days: BTreeSet<Date>,
}

impl BusinessCalendar {
    /// `OFF_*` の組み合わせから作る
    pub fn of(flags: u32) -> BusinessCalendar {
        BusinessCalendar {
            flags,
            closed_days: BTreeSet::new(),
        }
    }

    /// 土日祝休み
    pub fn standard() -> BusinessCalendar {
        Self::of(OFF_SAT | OFF_SUN | OFF_HOLIDAY)
    }

    /// 土日祝と 12/29〜1/3 が休み
    pub fn government() -> BusinessCalendar {
        Self::of(OFF_SAT | OFF_SUN | OFF_HOLIDAY | OFF_YEAREND)
    }

    /// 土日祝と 12/31〜1/3 が休み（銀行）
    pub fn bank() -> BusinessCalendar {
        Self::of(OFF_SAT | OFF_SUN | OFF_HOLIDAY | OFF_BANK)
    }

    /// 会社独自の休み（創立記念日・夏季休業など）を足したカレンダーを返す
    pub fn with_closed_days<I: IntoIterator<Item = Date>>(&self, days: I) -> BusinessCalendar {
        let mut s = self.closed_days.clone();
        s.extend(days);
        BusinessCalendar {
            flags: self.flags,
            closed_days: s,
        }
    }

    /// 休みの種類（`OFF_*` の組み合わせ）
    pub fn flags(&self) -> u32 {
        self.flags
    }

    /// 営業日なら true。祝日を見る設定で 1955〜2099 年の外は RANGE。
    pub fn is_business_day(&self, date: Date) -> Result<bool, DateError> {
        self.is_business_day_body(date)
            .map_err(|e| e.look(crate::dates::error_codes::LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY, &[&Lit("日付")]))
    }

    // 中身（エラーの文に「見る引数」を足す前）
    fn is_business_day_body(&self, date: Date) -> Result<bool, DateError> {
        let w = date.weekday();
        let m = date.month();
        let d = date.day();
        if self.flags & OFF_SAT != 0 && w == Weekday::Saturday {
            return Ok(false);
        }
        if self.flags & OFF_SUN != 0 && w == Weekday::Sunday {
            return Ok(false);
        }
        if self.flags & OFF_YEAREND != 0 && ((m == 12 && d >= 29) || (m == 1 && d <= 3)) {
            return Ok(false);
        }
        if self.flags & OFF_BANK != 0 && ((m == 12 && d == 31) || (m == 1 && d <= 3)) {
            return Ok(false);
        }
        if self.flags & OFF_HOLIDAY != 0 && holidays::is_holiday(date)? {
            return Ok(false);
        }
        Ok(!self.closed_days.contains(&date))
    }

    fn step(&self, date: Date, step: i64) -> Result<Date, DateError> {
        let mut d = date;
        for _ in 0..MAX_CONSECUTIVE_OFF {
            d = d.plus_days(step)?;
            if self.is_business_day(d)? {
                return Ok(d);
            }
        }
        Err(DateError::invalid(
            "営業日が見つかりません（休みが続きすぎます）",
        ).with_code(ec::NO_BUSINESS_DAY))
    }

    /// n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ）。
    pub fn add_business_days(&self, date: Date, n: i32) -> Result<Date, DateError> {
        self.add_business_days_body(date, n)
            .map_err(|e| e.look(crate::dates::error_codes::LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS, &[&Lit("日付"), &n]))
    }

    // 中身（エラーの文に「見る引数」を足す前）
    fn add_business_days_body(&self, date: Date, n: i32) -> Result<Date, DateError> {
        let s = if n >= 0 { 1 } else { -1 };
        let mut d = date;
        for _ in 0..i64::from(n).abs() {
            d = self.step(d, s)?;
        }
        Ok(d)
    }

    /// 休みの日を営業日に寄せる。営業日ならそのまま。
    pub fn adjust(&self, date: Date, mode: Adjust) -> Result<Date, DateError> {
        self.adjust_body(date, mode)
            .map_err(|e| e.look(crate::dates::error_codes::LOOK_BUSINESS_CALENDAR_ADJUST, &[&Lit("日付"), &mode]))
    }

    // 中身（エラーの文に「見る引数」を足す前）
    fn adjust_body(&self, date: Date, mode: Adjust) -> Result<Date, DateError> {
        if mode == Adjust::None || self.is_business_day(date)? {
            return Ok(date);
        }
        match mode {
            Adjust::Following | Adjust::None => self.step(date, 1), // None は上で返している
            Adjust::Preceding => self.step(date, -1),
            Adjust::ModifiedFollowing => {
                let f = self.step(date, 1)?;
                if f.month() == date.month() {
                    Ok(f)
                } else {
                    self.step(date, -1)
                }
            }
            Adjust::ModifiedPreceding => {
                let p = self.step(date, -1)?;
                if p.month() == date.month() {
                    Ok(p)
                } else {
                    self.step(date, 1)
                }
            }
        }
    }

    /// from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ）。
    pub fn count_business_days(&self, from: Date, to: Date) -> Result<i64, DateError> {
        self.count_business_days_body(from, to)
            .map_err(|e| e.look(crate::dates::error_codes::LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS, &[&Lit("日付"), &Lit("日付")]))
    }

    // 中身（エラーの文に「見る引数」を足す前）
    fn count_business_days_body(&self, from: Date, to: Date) -> Result<i64, DateError> {
        let (from, to, sign) = if from > to { (to, from, -1) } else { (from, to, 1) };
        let mut c = 0i64;
        let days = from.days_until(to);
        for i in 0..=days {
            if self.is_business_day(from.plus_days(i)?)? {
                c += 1;
            }
        }
        Ok(c * sign)
    }

    /// 締め日・支払日の計算（例: 20日締め翌月10日払い）。
    ///
    /// - `date` 取引日（納品日・請求日など）
    /// - `closing_day` 締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
    /// - `months_after` 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）
    /// - `pay_day` 支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
    /// - `mode` 支払日が休みのときの寄せ方
    pub fn payment_date(
        &self,
        date: Date,
        closing_day: i32,
        months_after: i32,
        pay_day: i32,
        mode: Adjust,
    ) -> Result<Date, DateError> {
        self.payment_date_body(date, closing_day, months_after, pay_day, mode)
            .map_err(|e| e.look(crate::dates::error_codes::LOOK_BUSINESS_CALENDAR_PAYMENT_DATE, &[&Lit("日付"), &closing_day, &months_after, &pay_day, &mode]))
    }

    // 中身（エラーの文に「見る引数」を足す前）
    fn payment_date_body(
        &self,
        date: Date,
        closing_day: i32,
        months_after: i32,
        pay_day: i32,
        mode: Adjust,
    ) -> Result<Date, DateError> {
        if closing_day < 0 || (closing_day > 31 && closing_day != 99) || pay_day < 0 || (pay_day > 31 && pay_day != 99) || !(0..=120).contains(&months_after) {
            return Err(DateError::invalid("締め日・支払日の指定が不正です").with_code(ec::BAD_PAYMENT_TERMS));
        }
        let mut y = date.year();
        let mut m = date.month();
        let len = days_in_month(y, m);
        let close = if closing_day == 0 || closing_day as u32 > len {
            len
        } else {
            closing_day as u32
        };
        let mut add = months_after as u32;
        if date.day() > close {
            add += 1;
        }
        let total = (m - 1) + add;
        y += (total / 12) as i32;
        m = total % 12 + 1;
        if y > 9999 {
            return Err(DateError::range("日付が範囲外になりました").with_code(ec::DATE_OUT_OF_RANGE));
        }
        let len = days_in_month(y, m);
        let pd = if pay_day == 0 || pay_day as u32 > len {
            len
        } else {
            pay_day as u32
        };
        self.adjust(Date::new(y, m, pd)?, mode)
    }

    /// その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
    /// n=0 や、その月の営業日の数を超える n は INVALID。
    pub fn nth_business_day_of_month(
        &self,
        year: i32,
        month: u32,
        n: i32,
    ) -> Result<Date, DateError> {
        self.nth_business_day_of_month_body(year, month, n)
            .map_err(|e| e.look(crate::dates::error_codes::LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH, &[&year, &month, &n]))
    }

    // 中身（エラーの文に「見る引数」を足す前）
    fn nth_business_day_of_month_body(
        &self,
        year: i32,
        month: u32,
        n: i32,
    ) -> Result<Date, DateError> {
        if n == 0 || !(1..=12).contains(&month) {
            return Err(DateError::invalid("n または月が不正です").with_code(ec::BAD_NTH_OR_MONTH));
        }
        let len = days_in_month(year, month);
        let mut count = 0;
        let target = i64::from(n).abs();
        for i in 1..=len {
            let day = if n > 0 { i } else { len + 1 - i };
            let d = Date::new(year, month, day)?;
            if self.is_business_day(d)? {
                count += 1;
                if count == target {
                    return Ok(d);
                }
            }
        }
        Err(DateError::invalid(format!(
            "{}年{}月の営業日は {} 日しかありません",
            year, month, count
        )).with_code(ec::NOT_ENOUGH_BUSINESS_DAYS))
    }

    /// その月の最初の営業日
    pub fn first_business_day_of_month(&self, year: i32, month: u32) -> Result<Date, DateError> {
        self.nth_business_day_of_month(year, month, 1)
    }

    /// その月の最後の営業日（月末の営業日）
    pub fn last_business_day_of_month(&self, year: i32, month: u32) -> Result<Date, DateError> {
        self.nth_business_day_of_month(year, month, -1)
    }
}
