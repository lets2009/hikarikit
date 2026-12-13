//! 日付の読み書きモジュール（hikarikit::dates_text）の関数の表。

use crate::m_dates::{date, fmt_date};
use crate::proto::{escape, Entry};
use hikarikit::dates_text as t;

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("dates.text.parse_date", "string", |a| Ok(fmt_date(t::parse_date(a[0].str())?))),
        e("dates.text.format_date", "date string", |a| {
            Ok(escape(&t::format_date(date(&a[0])?, a[1].str())?))
        }),
        e("dates.text.format_range", "date date enum", |a| {
            Ok(escape(&t::format_range(date(&a[0])?, date(&a[1])?, a[2].int())?))
        }),
        e("dates.text.parse_year_month", "string", |a| Ok(escape(&t::parse_year_month(a[0].str())?))),
        e("dates.text.format_year_month", "string enum", |a| {
            Ok(escape(&t::format_year_month(a[0].str(), a[1].int())?))
        }),
    ]
}
