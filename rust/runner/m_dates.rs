//! 日付モジュール（hikarikit::dates）の関数の表。

use crate::proto::{escape, Entry, Val, E, NULL};
use hikarikit::dates::{self, Adjust, BusinessCalendar, Date, DateError, Style};

impl From<DateError> for E {
    fn from(e: DateError) -> E {
        E::code(format!("!{}", e.kind().name()), e.message().to_string())
    }
}

/// 日付の引数（年月日）を hikarikit の日付にする
pub fn date(v: &Val) -> Result<Date, E> {
    let (y, m, d) = v.ymd();
    Ok(Date::new(y, m, d)?)
}

pub fn fmt_date(d: Date) -> String {
    d.to_string()
}

fn dates_of(v: &Val) -> Result<Vec<Date>, E> {
    v.list().iter().map(date).collect()
}

fn cal(flags: &Val, closed: &Val) -> Result<BusinessCalendar, E> {
    Ok(BusinessCalendar::of(flags.flags()).with_closed_days(dates_of(closed)?))
}

fn adjust(v: &Val) -> Result<Adjust, E> {
    Ok(Adjust::of_code(v.i32()?)?)
}

fn style(v: &Val) -> Result<Style, E> {
    match v.int() {
        0 => Ok(Style::Kanji),
        1 => Ok(Style::KanjiNum),
        2 => Ok(Style::Alpha),
        3 => Ok(Style::AlphaPad),
        n => Err(E::invalid_code(hikarikit::com_error_codes::BAD_ENUM, format!("書式の番号が不正です: {}", n))),
    }
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("dates.wareki.format", "date enum", |a| {
            Ok(escape(&dates::format_style(date(&a[0])?, style(&a[1])?)?))
        }),
        e("dates.wareki.parse", "string", |a| Ok(fmt_date(dates::parse(a[0].str())?))),
        e("dates.holidays.name_of", "date", |a| {
            Ok(dates::name_of(date(&a[0])?)?.map_or_else(|| NULL.to_string(), escape))
        }),
        e("dates.holidays.is_holiday", "date", |a| Ok(dates::is_holiday(date(&a[0])?)?.to_string())),
        e("dates.business_calendar.is_business_day", "date int list:date", |a| {
            Ok(cal(&a[1], &a[2])?.is_business_day(date(&a[0])?)?.to_string())
        }),
        e("dates.business_calendar.add_business_days", "date int int list:date", |a| {
            Ok(fmt_date(cal(&a[2], &a[3])?.add_business_days(date(&a[0])?, a[1].i32()?)?))
        }),
        e("dates.business_calendar.adjust", "date enum int list:date", |a| {
            let c = cal(&a[2], &a[3])?;
            Ok(fmt_date(c.adjust(date(&a[0])?, adjust(&a[1])?)?))
        }),
        e("dates.business_calendar.count_business_days", "date date int list:date", |a| {
            Ok(cal(&a[2], &a[3])?.count_business_days(date(&a[0])?, date(&a[1])?)?.to_string())
        }),
        e("dates.business_calendar.payment_date", "date int int int enum int list:date", |a| {
            let c = cal(&a[5], &a[6])?;
            Ok(fmt_date(c.payment_date(
                date(&a[0])?,
                a[1].i32()?,
                a[2].i32()?,
                a[3].i32()?,
                adjust(&a[4])?,
            )?))
        }),
        e("dates.business_calendar.nth_business_day_of_month", "int int int int list:date", |a| {
            let c = cal(&a[3], &a[4])?;
            // 月が u32 に入らない値は、製品が「月が不正」と判定できるよう 0 にして渡す（手本は月の誤りを年の誤りより先に出す）
            Ok(fmt_date(c.nth_business_day_of_month(a[0].i32()?, a[1].u32().unwrap_or(0), a[2].i32()?)?))
        }),
        e("dates.ages.age", "date date", |a| Ok(dates::age(date(&a[0])?, date(&a[1])?)?.to_string())),
        e("dates.ages.school_entry_year", "date", |a| {
            Ok(dates::school_entry_year(date(&a[0])?).to_string())
        }),
    ]
}
