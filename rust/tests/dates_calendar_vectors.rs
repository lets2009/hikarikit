//! 会社のカレンダー・祝日の一覧・営業時間（dates_calendar）を、全言語共通の正解表
//! （dates_ext_calendar_*・holidays・hours）で、全関数・全件照合する。

mod ext_common;

use ext_common::*;
use hikarikit::dates_calendar::*;

fn ok(s: impl ToString) -> Result<String, TErr> {
    Ok(s.to_string())
}

/// カレンダーのエラーを、正解表の書き方（`!INVALID@場所`）にする
fn ce(e: CalendarError) -> TErr {
    match e.location() {
        Some(w) => TErr(format!("!{}@{}", e.kind().name(), w)),
        None => TErr(format!("!{}", e.kind().name())),
    }
}

#[test]
fn 全関数の正解表() {
    let tables = [
        "dates_ext_calendar_def.tsv",
        "dates_ext_calendar_move.tsv",
        "dates_ext_calendar_count.tsv",
        "dates_ext_holidays.tsv",
        "dates_ext_hours.tsv",
    ];
    let fns: Vec<(&str, Call)> = vec![
        ("dates.calendar.normalize", Box::new(|a| ok(normalize(&a[0]).map_err(ce)?))),
        ("dates.calendar.is_business_day", Box::new(|a| ok(is_business_day(d(&a[0])?, &a[1]).map_err(ce)?))),
        (
            "dates.calendar.closed_reason",
            Box::new(|a| ok(w_opt(closed_reason(d(&a[0])?, &a[1]).map_err(ce)?))),
        ),
        (
            "dates.calendar.next_business_day",
            Box::new(|a| ok(next_business_day(d(&a[0])?, &a[1]).map_err(ce)?)),
        ),
        (
            "dates.calendar.prev_business_day",
            Box::new(|a| ok(prev_business_day(d(&a[0])?, &a[1]).map_err(ce)?)),
        ),
        (
            "dates.calendar.add_business_days",
            Box::new(|a| ok(add_business_days(d(&a[0])?, i(&a[1]), &a[2]).map_err(ce)?)),
        ),
        ("dates.calendar.adjust", Box::new(|a| ok(adjust(d(&a[0])?, i(&a[1]), &a[2]).map_err(ce)?))),
        (
            "dates.calendar.count_business_days",
            Box::new(|a| ok(count_business_days(d(&a[0])?, d(&a[1])?, &a[2]).map_err(ce)?)),
        ),
        (
            "dates.calendar.list_business_days",
            Box::new(|a| ok(w_list(&list_business_days(d(&a[0])?, d(&a[1])?, &a[2]).map_err(ce)?))),
        ),
        (
            "dates.calendar.list_closed_days",
            Box::new(|a| ok(w_table(&list_closed_days(d(&a[0])?, d(&a[1])?, &a[2]).map_err(ce)?))),
        ),
        (
            "dates.calendar.business_days_in_month",
            Box::new(|a| ok(business_days_in_month(i(&a[0]), i(&a[1]), &a[2]).map_err(ce)?)),
        ),
        (
            "dates.calendar.nth_business_day",
            Box::new(|a| ok(nth_business_day(i(&a[0]), i(&a[1]), i(&a[2]), &a[3]).map_err(ce)?)),
        ),
        (
            "dates.calendar.last_business_day",
            Box::new(|a| ok(last_business_day(i(&a[0]), i(&a[1]), &a[2]).map_err(ce)?)),
        ),
        (
            "dates.calendar.add_business_minutes",
            Box::new(|a| ok(add_business_minutes(&a[0], i(&a[1]), &a[2], &a[3]).map_err(ce)?)),
        ),
        (
            "dates.calendar.business_minutes_between",
            Box::new(|a| ok(business_minutes_between(&a[0], &a[1], &a[2], &a[3]).map_err(ce)?)),
        ),
        ("dates.holidays.list_year", Box::new(|a| ok(w_table(&holidays_list_year(i(&a[0])).map_err(ce)?)))),
        (
            "dates.holidays.list_range",
            Box::new(|a| ok(w_table(&holidays_list_range(d(&a[0])?, d(&a[1])?).map_err(ce)?))),
        ),
        (
            "dates.holidays.next_holiday",
            Box::new(|a| ok(w_table(&[next_holiday(d(&a[0])?).map_err(ce)?]))),
        ),
    ];
    assert_eq!(18, fns.len());
    let n = run_functions(&tables, fns);
    assert!(n > 1500, "照合した行が少なすぎます: {}", n);
    println!("会社のカレンダー {} 件", n);
}

#[test]
fn 定義の誤りは場所つき() {
    use hikarikit::dates_calc::{Date, DateErrorKind};
    let e = normalize("base=std;yearly=12-29..01-03,13-01").unwrap_err();
    assert_eq!(DateErrorKind::Invalid, e.kind());
    assert_eq!(Some("yearly:2"), e.location());
    assert_eq!(Some("foo"), normalize("foo=1").unwrap_err().location());
    let d = Date::new(2026, 12, 25).unwrap();
    assert_eq!(Date::new(2026, 12, 30).unwrap(), add_business_days(d, 3, "base=std").unwrap());
    assert_eq!(None, closed_reason(Date::new(2026, 12, 10).unwrap(), "base=std").unwrap());
    assert_eq!(vec!["2027-01-01", "元日"], next_holiday(Date::new(2026, 12, 9).unwrap()).unwrap());
}
