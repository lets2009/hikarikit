//! 日付の計算モジュール（dates_calc）を、全言語共通の正解表（dates_ext_calc_*.tsv）で、全関数・全件照合する。

mod ext_common;

use ext_common::*;
use hikarikit::dates_calc::*;

fn ok(s: impl ToString) -> Result<String, TErr> {
    Ok(s.to_string())
}

#[test]
fn 全関数の正解表() {
    let tables = [
        "dates_ext_calc_weekday.tsv",
        "dates_ext_calc_add.tsv",
        "dates_ext_calc_diff.tsv",
        "dates_ext_calc_month.tsv",
        "dates_ext_calc_week.tsv",
        "dates_ext_calc_fiscal.tsv",
        "dates_ext_calc_period.tsv",
        "dates_ext_calc_era.tsv",
    ];
    let fns: Vec<(&str, Call)> = vec![
        ("dates.calc.weekday", Box::new(|a| ok(weekday(d(&a[0])?, i(&a[1]))?))),
        ("dates.calc.weekday_name", Box::new(|a| ok(weekday_name(d(&a[0])?, i(&a[1]))?))),
        ("dates.calc.is_weekend", Box::new(|a| ok(is_weekend(d(&a[0])?)?))),
        ("dates.calc.next_weekday", Box::new(|a| ok(next_weekday(d(&a[0])?, i(&a[1]), b(&a[2]))?))),
        ("dates.calc.prev_weekday", Box::new(|a| ok(prev_weekday(d(&a[0])?, i(&a[1]), b(&a[2]))?))),
        ("dates.calc.nth_weekday", Box::new(|a| ok(nth_weekday(i(&a[0]), i(&a[1]), i(&a[2]), i(&a[3]))?))),
        ("dates.calc.add_days", Box::new(|a| ok(add_days(d(&a[0])?, i(&a[1]))?))),
        ("dates.calc.add_weeks", Box::new(|a| ok(add_weeks(d(&a[0])?, i(&a[1]))?))),
        ("dates.calc.add_months", Box::new(|a| ok(add_months(d(&a[0])?, i(&a[1]), i(&a[2]))?))),
        ("dates.calc.add_years", Box::new(|a| ok(add_years(d(&a[0])?, i(&a[1]), i(&a[2]))?))),
        (
            "dates.calc.add_ymd",
            Box::new(|a| ok(add_ymd(d(&a[0])?, i(&a[1]), i(&a[2]), i(&a[3]), i(&a[4]))?)),
        ),
        ("dates.calc.diff_days", Box::new(|a| ok(diff_days(d(&a[0])?, d(&a[1])?)?))),
        ("dates.calc.diff_weeks", Box::new(|a| ok(diff_weeks(d(&a[0])?, d(&a[1])?)?))),
        ("dates.calc.diff_months", Box::new(|a| ok(diff_months(d(&a[0])?, d(&a[1])?)?))),
        ("dates.calc.diff_years", Box::new(|a| ok(diff_years(d(&a[0])?, d(&a[1])?)?))),
        ("dates.calc.diff_ymd", Box::new(|a| ok(w_list(&diff_ymd(d(&a[0])?, d(&a[1])?)?)))),
        ("dates.calc.first_of_month", Box::new(|a| ok(first_of_month(d(&a[0])?)?))),
        ("dates.calc.end_of_month", Box::new(|a| ok(end_of_month(d(&a[0])?)?))),
        ("dates.calc.days_in_month", Box::new(|a| ok(days_in_month(i(&a[0]), i(&a[1]))?))),
        ("dates.calc.is_leap_year", Box::new(|a| ok(is_leap_year(i(&a[0]))?))),
        ("dates.calc.day_of_year", Box::new(|a| ok(day_of_year(d(&a[0])?)?))),
        ("dates.calc.add_year_month", Box::new(|a| ok(add_year_month(&a[0], i(&a[1]))?))),
        ("dates.calc.diff_year_month", Box::new(|a| ok(diff_year_month(&a[0], &a[1])?))),
        ("dates.calc.list_year_months", Box::new(|a| ok(w_list(&list_year_months(&a[0], &a[1])?)))),
        ("dates.calc.week_start", Box::new(|a| ok(week_start(d(&a[0])?, i(&a[1]))?))),
        ("dates.calc.week_end", Box::new(|a| ok(week_end(d(&a[0])?, i(&a[1]))?))),
        ("dates.calc.iso_week", Box::new(|a| ok(iso_week(d(&a[0])?)?))),
        ("dates.calc.iso_week_year", Box::new(|a| ok(iso_week_year(d(&a[0])?)?))),
        ("dates.calc.week_of_month", Box::new(|a| ok(week_of_month(d(&a[0])?, i(&a[1]))?))),
        ("dates.calc.fiscal_year", Box::new(|a| ok(fiscal_year(d(&a[0])?, i(&a[1]))?))),
        ("dates.calc.fiscal_year_start", Box::new(|a| ok(fiscal_year_start(i(&a[0]), i(&a[1]))?))),
        ("dates.calc.fiscal_year_end", Box::new(|a| ok(fiscal_year_end(i(&a[0]), i(&a[1]))?))),
        ("dates.calc.fiscal_quarter", Box::new(|a| ok(fiscal_quarter(d(&a[0])?, i(&a[1]))?))),
        ("dates.calc.quarter_start", Box::new(|a| ok(quarter_start(d(&a[0])?, i(&a[1]))?))),
        ("dates.calc.quarter_end", Box::new(|a| ok(quarter_end(d(&a[0])?, i(&a[1]))?))),
        ("dates.calc.fiscal_half", Box::new(|a| ok(fiscal_half(d(&a[0])?, i(&a[1]))?))),
        (
            "dates.calc.overlaps",
            Box::new(|a| ok(overlaps(d(&a[0])?, d(&a[1])?, d(&a[2])?, d(&a[3])?)?)),
        ),
        (
            "dates.calc.overlap_days",
            Box::new(|a| ok(overlap_days(d(&a[0])?, d(&a[1])?, d(&a[2])?, d(&a[3])?)?)),
        ),
        ("dates.calc.list_days", Box::new(|a| ok(w_list(&list_days(d(&a[0])?, d(&a[1])?, i(&a[2]))?)))),
        ("dates.calc.is_valid_date", Box::new(|a| ok(is_valid_date(&a[0])))),
        ("dates.wareki.era_of", Box::new(|a| ok(era_of(d(&a[0])?)?))),
        ("dates.wareki.era_year", Box::new(|a| ok(era_year(d(&a[0])?)?))),
        ("dates.wareki.eras", Box::new(|_| ok(w_table(&eras())))),
        ("dates.wareki.to_seireki", Box::new(|a| ok(to_seireki(&a[0], i(&a[1]))?))),
        ("dates.wareki.year_from_code", Box::new(|a| ok(year_from_code(&a[0], i(&a[1]))?))),
        ("dates.wareki.from_code", Box::new(|a| ok(from_code(&a[0], i(&a[1]))?))),
        ("dates.wareki.to_code", Box::new(|a| ok(to_code(d(&a[0])?, i(&a[1]))?))),
        ("dates.wareki.code_to_ymd", Box::new(|a| ok(code_to_ymd(&a[0], i(&a[1]))?))),
        ("dates.wareki.ymd_to_code", Box::new(|a| ok(ymd_to_code(&a[0], i(&a[1]))?))),
        ("dates.wareki.format_with_rule", Box::new(|a| ok(format_with_rule(d(&a[0])?, i(&a[1]), i(&a[2]))?))),
        ("dates.calc.eto_of_year", Box::new(|a| ok(eto_of_year(i(&a[0]))?))),
        ("dates.calc.eto_of_day", Box::new(|a| ok(eto_of_day(d(&a[0])?)?))),
        ("dates.ages.school_grade", Box::new(|a| ok(school_grade(d(&a[0])?, d(&a[1])?)?))),
    ];
    assert_eq!(53, fns.len());
    let n = run_functions(&tables, fns);
    assert!(n > 3000, "照合した行が少なすぎます: {}", n);
    println!("日付の計算 {} 件", n);
}

fn date(y: i32, m: u32, dd: u32) -> Date {
    Date::new(y, m, dd).unwrap()
}

#[test]
fn いくつかの値と種類() {
    assert_eq!(date(2026, 2, 28), add_months(date(2026, 1, 31), 1, END_CLAMP).unwrap());
    assert_eq!(date(2026, 3, 3), add_months(date(2026, 1, 31), 1, END_OVERFLOW).unwrap());
    assert_eq!(vec![1, 1, 1], diff_ymd(date(2026, 1, 31), date(2027, 3, 1)).unwrap());
    assert_eq!("令和", era_of(date(2026, 12, 10)).unwrap());
    assert_eq!(DateErrorKind::Range, add_days(date(9999, 12, 31), 1).unwrap_err().kind());
    assert_eq!(DateErrorKind::Invalid, nth_weekday(2026, 2, 5, 1).unwrap_err().kind());
    assert_eq!(DateErrorKind::Range, era_of(date(1872, 12, 31)).unwrap_err().kind());
    assert_eq!(3653, list_days(date(2026, 1, 1), date(2036, 1, 1), 127).unwrap().len());
    assert!(list_days(date(2000, 1, 1), date(2020, 1, 1), 127).is_err());
}
