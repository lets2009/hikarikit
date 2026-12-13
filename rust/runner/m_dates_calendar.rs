//! 会社のカレンダー・祝日の一覧・営業時間（hikarikit::dates_calendar）の関数の表。定義の誤りは !INVALID@場所。

use crate::m_dates::{date, fmt_date};
use crate::proto::{escape, format_table, Entry, E, NULL};
use hikarikit::dates_calendar as k;
use hikarikit::dates_calendar::CalendarError;

impl From<CalendarError> for E {
    fn from(e: CalendarError) -> E {
        let code = match e.location() {
            Some(w) => format!("!{}@{}", e.kind().name(), w),
            None => format!("!{}", e.kind().name()),
        };
        E::code(code, e.message().to_string())
    }
}

fn dates(v: Vec<hikarikit::dates_calc::Date>) -> String {
    v.into_iter().map(fmt_date).collect::<Vec<_>>().join("|")
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("dates.calendar.normalize", "string", |a| Ok(escape(&k::normalize(a[0].str())?))),
        e("dates.calendar.is_business_day", "date string", |a| {
            Ok(k::is_business_day(date(&a[0])?, a[1].str())?.to_string())
        }),
        e("dates.calendar.closed_reason", "date string", |a| {
            Ok(k::closed_reason(date(&a[0])?, a[1].str())?.map_or_else(|| NULL.to_string(), |s| escape(&s)))
        }),
        e("dates.calendar.next_business_day", "date string", |a| {
            Ok(fmt_date(k::next_business_day(date(&a[0])?, a[1].str())?))
        }),
        e("dates.calendar.prev_business_day", "date string", |a| {
            Ok(fmt_date(k::prev_business_day(date(&a[0])?, a[1].str())?))
        }),
        e("dates.calendar.add_business_days", "date int string", |a| {
            Ok(fmt_date(k::add_business_days(date(&a[0])?, a[1].int(), a[2].str())?))
        }),
        e("dates.calendar.adjust", "date enum string", |a| {
            Ok(fmt_date(k::adjust(date(&a[0])?, a[1].int(), a[2].str())?))
        }),
        e("dates.calendar.count_business_days", "date date string", |a| {
            Ok(k::count_business_days(date(&a[0])?, date(&a[1])?, a[2].str())?.to_string())
        }),
        e("dates.calendar.list_business_days", "date date string", |a| {
            Ok(dates(k::list_business_days(date(&a[0])?, date(&a[1])?, a[2].str())?))
        }),
        e("dates.calendar.list_closed_days", "date date string", |a| {
            Ok(format_table(&k::list_closed_days(date(&a[0])?, date(&a[1])?, a[2].str())?))
        }),
        e("dates.calendar.business_days_in_month", "int int string", |a| {
            Ok(k::business_days_in_month(a[0].int(), a[1].int(), a[2].str())?.to_string())
        }),
        e("dates.calendar.nth_business_day", "int int int string", |a| {
            Ok(fmt_date(k::nth_business_day(a[0].int(), a[1].int(), a[2].int(), a[3].str())?))
        }),
        e("dates.calendar.last_business_day", "int int string", |a| {
            Ok(fmt_date(k::last_business_day(a[0].int(), a[1].int(), a[2].str())?))
        }),
        e("dates.calendar.add_business_minutes", "string int string string", |a| {
            Ok(escape(&k::add_business_minutes(a[0].str(), a[1].int(), a[2].str(), a[3].str())?))
        }),
        e("dates.calendar.business_minutes_between", "string string string string", |a| {
            Ok(k::business_minutes_between(a[0].str(), a[1].str(), a[2].str(), a[3].str())?.to_string())
        }),
        e("dates.holidays.list_year", "int", |a| Ok(format_table(&k::holidays_list_year(a[0].int())?))),
        e("dates.holidays.list_range", "date date", |a| {
            Ok(format_table(&k::holidays_list_range(date(&a[0])?, date(&a[1])?)?))
        }),
        e("dates.holidays.next_holiday", "date", |a| {
            Ok(format_table(&[k::next_holiday(date(&a[0])?)?]))
        }),
    ]
}
