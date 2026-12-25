//! 日付の計算モジュール（hikarikit::dates_calc）の関数の表。

use crate::m_dates::{date, fmt_date};
use crate::proto::{escape, Entry, Val, E};
use hikarikit::dates_calc as c;

fn list(items: &[impl ToString]) -> String {
    items.iter().map(|x| x.to_string()).collect::<Vec<_>>().join("|")
}

fn dates(v: Vec<hikarikit::dates_calc::Date>) -> String {
    v.into_iter().map(fmt_date).collect::<Vec<_>>().join("|")
}

fn d(v: &Val) -> Result<hikarikit::dates_calc::Date, E> {
    date(v)
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("dates.calc.weekday", "date enum", |a| Ok(c::weekday(d(&a[0])?, a[1].int())?.to_string())),
        e("dates.calc.weekday_name", "date enum", |a| Ok(escape(&c::weekday_name(d(&a[0])?, a[1].int())?))),
        e("dates.calc.is_weekend", "date", |a| Ok(c::is_weekend(d(&a[0])?)?.to_string())),
        e("dates.calc.next_weekday", "date enum bool", |a| {
            Ok(fmt_date(c::next_weekday(d(&a[0])?, a[1].int(), a[2].bool())?))
        }),
        e("dates.calc.prev_weekday", "date enum bool", |a| {
            Ok(fmt_date(c::prev_weekday(d(&a[0])?, a[1].int(), a[2].bool())?))
        }),
        e("dates.calc.nth_weekday", "int int int enum", |a| {
            Ok(fmt_date(c::nth_weekday(a[0].int(), a[1].int(), a[2].int(), a[3].int())?))
        }),
        e("dates.calc.add_days", "date int", |a| Ok(fmt_date(c::add_days(d(&a[0])?, a[1].int())?))),
        e("dates.calc.add_weeks", "date int", |a| Ok(fmt_date(c::add_weeks(d(&a[0])?, a[1].int())?))),
        e("dates.calc.add_months", "date int enum", |a| {
            Ok(fmt_date(c::add_months(d(&a[0])?, a[1].int(), a[2].int())?))
        }),
        e("dates.calc.add_years", "date int enum", |a| {
            Ok(fmt_date(c::add_years(d(&a[0])?, a[1].int(), a[2].int())?))
        }),
        e("dates.calc.add_ymd", "date int int int enum", |a| {
            Ok(fmt_date(c::add_ymd(d(&a[0])?, a[1].int(), a[2].int(), a[3].int(), a[4].int())?))
        }),
        e("dates.calc.diff_days", "date date", |a| Ok(c::diff_days(d(&a[0])?, d(&a[1])?)?.to_string())),
        e("dates.calc.diff_weeks", "date date", |a| Ok(c::diff_weeks(d(&a[0])?, d(&a[1])?)?.to_string())),
        e("dates.calc.diff_months", "date date", |a| Ok(c::diff_months(d(&a[0])?, d(&a[1])?)?.to_string())),
        e("dates.calc.diff_years", "date date", |a| Ok(c::diff_years(d(&a[0])?, d(&a[1])?)?.to_string())),
        e("dates.calc.diff_ymd", "date date", |a| Ok(list(&c::diff_ymd(d(&a[0])?, d(&a[1])?)?))),
        e("dates.calc.first_of_month", "date", |a| Ok(fmt_date(c::first_of_month(d(&a[0])?)?))),
        e("dates.calc.end_of_month", "date", |a| Ok(fmt_date(c::end_of_month(d(&a[0])?)?))),
        e("dates.calc.days_in_month", "int int", |a| Ok(c::days_in_month(a[0].int(), a[1].int())?.to_string())),
        e("dates.calc.is_leap_year", "int", |a| Ok(c::is_leap_year(a[0].int())?.to_string())),
        e("dates.calc.day_of_year", "date", |a| Ok(c::day_of_year(d(&a[0])?)?.to_string())),
        e("dates.calc.add_year_month", "string int", |a| Ok(escape(&c::add_year_month(a[0].str(), a[1].int())?))),
        e("dates.calc.diff_year_month", "string string", |a| {
            Ok(c::diff_year_month(a[0].str(), a[1].str())?.to_string())
        }),
        e("dates.calc.list_year_months", "string string", |a| {
            Ok(list(&c::list_year_months(a[0].str(), a[1].str())?))
        }),
        e("dates.calc.week_start", "date enum", |a| Ok(fmt_date(c::week_start(d(&a[0])?, a[1].int())?))),
        e("dates.calc.week_end", "date enum", |a| Ok(fmt_date(c::week_end(d(&a[0])?, a[1].int())?))),
        e("dates.calc.iso_week", "date", |a| Ok(c::iso_week(d(&a[0])?)?.to_string())),
        e("dates.calc.iso_week_year", "date", |a| Ok(c::iso_week_year(d(&a[0])?)?.to_string())),
        e("dates.calc.week_of_month", "date enum", |a| Ok(c::week_of_month(d(&a[0])?, a[1].int())?.to_string())),
        e("dates.calc.fiscal_year", "date int", |a| Ok(c::fiscal_year(d(&a[0])?, a[1].int())?.to_string())),
        e("dates.calc.fiscal_year_start", "int int", |a| {
            Ok(fmt_date(c::fiscal_year_start(a[0].int(), a[1].int())?))
        }),
        e("dates.calc.fiscal_year_end", "int int", |a| {
            Ok(fmt_date(c::fiscal_year_end(a[0].int(), a[1].int())?))
        }),
        e("dates.calc.fiscal_quarter", "date int", |a| Ok(c::fiscal_quarter(d(&a[0])?, a[1].int())?.to_string())),
        e("dates.calc.quarter_start", "date int", |a| Ok(fmt_date(c::quarter_start(d(&a[0])?, a[1].int())?))),
        e("dates.calc.quarter_end", "date int", |a| Ok(fmt_date(c::quarter_end(d(&a[0])?, a[1].int())?))),
        e("dates.calc.fiscal_half", "date int", |a| Ok(c::fiscal_half(d(&a[0])?, a[1].int())?.to_string())),
        e("dates.calc.overlaps", "date date date date", |a| {
            Ok(c::overlaps(d(&a[0])?, d(&a[1])?, d(&a[2])?, d(&a[3])?)?.to_string())
        }),
        e("dates.calc.overlap_days", "date date date date", |a| {
            Ok(c::overlap_days(d(&a[0])?, d(&a[1])?, d(&a[2])?, d(&a[3])?)?.to_string())
        }),
        e("dates.calc.list_days", "date date int", |a| {
            Ok(dates(c::list_days(d(&a[0])?, d(&a[1])?, a[2].int())?))
        }),
        e("dates.calc.is_valid_date", "string", |a| Ok(c::is_valid_date(a[0].str()).to_string())),
        e("dates.wareki.era_of", "date", |a| Ok(escape(c::era_of(d(&a[0])?)?))),
        e("dates.wareki.era_year", "date", |a| Ok(c::era_year(d(&a[0])?)?.to_string())),
        e("dates.wareki.eras", "", |_| Ok(crate::proto::format_table(&c::eras()))),
        e("dates.wareki.to_seireki", "string int", |a| Ok(c::to_seireki(a[0].str(), a[1].int())?.to_string())),
        e("dates.wareki.year_from_code", "string enum", |a| Ok(c::year_from_code(a[0].str(), a[1].int())?.to_string())),
        e("dates.wareki.from_code", "string enum", |a| Ok(fmt_date(c::from_code(a[0].str(), a[1].int())?))),
        e("dates.wareki.to_code", "date enum", |a| Ok(escape(&c::to_code(d(&a[0])?, a[1].int())?))),
        e("dates.wareki.code_to_ymd", "string enum", |a| Ok(escape(&c::code_to_ymd(a[0].str(), a[1].int())?))),
        e("dates.wareki.ymd_to_code", "string enum", |a| Ok(escape(&c::ymd_to_code(a[0].str(), a[1].int())?))),
        e("dates.wareki.format_with_rule", "date enum enum", |a| {
            Ok(escape(&c::format_with_rule(d(&a[0])?, a[1].int(), a[2].int())?))
        }),
        e("dates.calc.eto_of_year", "int", |a| Ok(escape(&c::eto_of_year(a[0].int())?))),
        e("dates.calc.eto_of_day", "date", |a| Ok(escape(&c::eto_of_day(d(&a[0])?)?))),
        e("dates.ages.school_grade", "date date", |a| Ok(c::school_grade(d(&a[0])?, d(&a[1])?)?.to_string())),
    ]
}
