//! 日付の読み書きモジュール（dates_text）を、全言語共通の正解表（dates_ext_text_*.tsv）で、全関数・全件照合する。

mod ext_common;

use ext_common::*;
use hikarikit::dates_text::*;

fn ok(s: impl ToString) -> Result<String, TErr> {
    Ok(s.to_string())
}

#[test]
fn 全関数の正解表() {
    let tables = ["dates_ext_text_parse.tsv", "dates_ext_text_format.tsv"];
    let fns: Vec<(&str, Call)> = vec![
        ("dates.text.parse_date", Box::new(|a| ok(parse_date(&a[0])?))),
        ("dates.text.format_date", Box::new(|a| ok(format_date(d(&a[0])?, &a[1])?))),
        ("dates.text.format_range", Box::new(|a| ok(format_range(d(&a[0])?, d(&a[1])?, i(&a[2]))?))),
        ("dates.text.parse_year_month", Box::new(|a| ok(parse_year_month(&a[0])?))),
        ("dates.text.format_year_month", Box::new(|a| ok(format_year_month(&a[0], i(&a[1]))?))),
    ];
    assert_eq!(5, fns.len());
    let n = run_functions(&tables, fns);
    assert!(n > 1000, "照合した行が少なすぎます: {}", n);
    println!("日付の読み書き {} 件", n);
}

#[test]
fn いくつかの値() {
    use hikarikit::dates_calc::{Date, DateErrorKind};
    assert_eq!(Date::new(2026, 12, 10).unwrap(), parse_date("令和8年12月10日（木）").unwrap());
    let d = Date::new(2026, 12, 10).unwrap();
    assert_eq!("令和8年12月10日(木)", format_date(d, "ggge年m月d日(aaa)").unwrap());
    assert_eq!(DateErrorKind::Invalid, parse_date("２０２６年２月３０日").unwrap_err().kind());
    assert_eq!(DateErrorKind::Parse, parse_date("あした").unwrap_err().kind());
}
