//! 日付モジュールを、全言語共通の正解表（tests/vectors の CSV）で照合する。

mod common;

use common::{read_csv, Ng};
use std::collections::HashMap;
use hikarikit::dates::*;

fn date(s: &str) -> Date {
    Date::parse_iso(s).unwrap()
}

fn calendar(flags: &str, extra: &str) -> BusinessCalendar {
    let days: Vec<Date> = if extra.is_empty() {
        Vec::new()
    } else {
        extra.split(';').map(date).collect()
    };
    BusinessCalendar::of(flags.parse().unwrap()).with_closed_days(days)
}

fn code(s: &str) -> Adjust {
    Adjust::of_code(s.parse().unwrap()).unwrap()
}

fn kind_or<T: ToString>(r: Result<T, DateError>) -> String {
    match r {
        Ok(v) => v.to_string(),
        Err(e) => e.kind().name().to_string(),
    }
}

#[test]
fn 和暦の書式() {
    let mut ng = Ng::new();
    let styles = [Style::Kanji, Style::KanjiNum, Style::Alpha, Style::AlphaPad];
    let mut n = 0;
    for r in read_csv("wareki.csv") {
        let d = date(&r[0]);
        for (i, st) in styles.iter().enumerate() {
            ng.check(&r[1 + i], &kind_or(format_style(d, *st)), &format!("{} {:?}", r[0], st));
            n += 1;
        }
    }
    println!("和暦の書式 {} 件", n);
    ng.finish();
}

#[test]
fn 和暦の読み取り() {
    let mut ng = Ng::new();
    let mut n = 0;
    for r in read_csv("wareki_parse.csv") {
        ng.check(&r[1], &kind_or(parse(&r[0])), &format!("[{}]", r[0]));
        n += 1;
    }
    println!("和暦の読み取り {} 件", n);
    ng.finish();
}

#[test]
fn 元号と年() {
    assert_eq!(era_of(Date::new(2019, 5, 1).unwrap()).unwrap(), Era::Reiwa);
    assert_eq!(era_year(Date::new(2019, 5, 1).unwrap()).unwrap(), 1);
    assert_eq!(
        to_date(Era::Showa, 64, 1, 7).unwrap(),
        Date::new(1989, 1, 7).unwrap()
    );
    assert_eq!(
        to_date(Era::Showa, 64, 1, 8).unwrap_err().kind(),
        DateErrorKind::Invalid
    );
    assert_eq!(
        era_of(Date::new(1872, 12, 31).unwrap()).unwrap_err().kind(),
        DateErrorKind::Range
    );
    assert_eq!(format(Date::new(2026, 12, 8).unwrap()).unwrap(), "令和8年12月8日");
    assert_eq!(Era::Reiwa.code(), 5);
    assert_eq!(parse("").unwrap_err().kind(), DateErrorKind::Parse);
}

#[test]
fn 日付の型() {
    let d = Date::new(2024, 2, 29).unwrap();
    assert_eq!(d.to_string(), "2024-02-29");
    assert_eq!(d.plus_days(1).unwrap().to_string(), "2024-03-01");
    assert_eq!(d.plus_days(-60).unwrap().to_string(), "2023-12-31");
    assert_eq!(d.weekday(), Weekday::Thursday);
    assert_eq!(Date::new(1970, 1, 1).unwrap().to_days(), 0);
    assert_eq!(Date::new(2023, 2, 29).unwrap_err().kind(), DateErrorKind::Invalid);
    assert_eq!(Date::new(10000, 1, 1).unwrap_err().kind(), DateErrorKind::Range);
    assert_eq!(Date::parse_iso("2026/12/09").unwrap_err().kind(), DateErrorKind::Parse);
    // 日数との往復が全期間で合う
    let mut x = Date::new(1, 1, 1).unwrap();
    let mut days = x.to_days();
    while x.year() < 9999 || x.month() < 12 || x.day() < 31 {
        let next = x.plus_days(1).unwrap();
        assert!(next > x);
        days += 1;
        assert_eq!(next.to_days(), days);
        x = next;
    }
}

#[test]
fn 内閣府の表と全日一致する() {
    let mut expect: HashMap<Date, String> = HashMap::new();
    let mut max_year = 0;
    for r in read_csv("holidays.csv") {
        let d = date(&r[0]);
        max_year = max_year.max(d.year());
        expect.insert(d, r[1].clone());
    }
    let mut ng = Ng::new();
    let mut days = 0;
    let mut d = Date::new(MIN_YEAR, 1, 1).unwrap();
    while d.year() <= max_year {
        let e = expect.get(&d).map(String::as_str);
        let g = name_of(d).unwrap();
        if e != g {
            ng.push(format!("{} 期待={:?} 結果={:?}", d, e, g));
        }
        if is_holiday(d).unwrap() != e.is_some() {
            ng.push(format!("{} is_holiday", d));
        }
        days += 1;
        d = d.plus_days(1).unwrap();
    }
    assert!(days > 26000);
    println!("祝日 {} 日を照合", days);
    ng.finish();
}

#[test]
fn 祝日の範囲外はrange() {
    assert_eq!(
        name_of(Date::new(1954, 12, 31).unwrap()).unwrap_err().kind(),
        DateErrorKind::Range
    );
    assert!(is_holiday(Date::new(2100, 1, 1).unwrap()).is_err());
}

#[test]
fn 公表前の年は予測として妥当な数() {
    for y in 2028..=MAX_YEAR {
        let mut cnt = 0;
        let mut d = Date::new(y, 1, 1).unwrap();
        while d.year() == y {
            if is_holiday(d).unwrap() {
                cnt += 1;
            }
            d = d.plus_days(1).unwrap();
        }
        assert!((16..=22).contains(&cnt), "{} 年 {}", y, cnt);
    }
    assert_eq!(name_of(Date::new(2028, 1, 10).unwrap()).unwrap(), Some("成人の日"));
    assert_eq!(name_of(Date::new(2032, 9, 21).unwrap()).unwrap(), Some("休日"));
}

#[test]
fn 営業日の判定() {
    let mut ng = Ng::new();
    for r in read_csv("bd_is.csv") {
        // 範囲の外はエラーの種類名（RANGE など）
        let got = calendar(&r[1], &r[2]).is_business_day(date(&r[0])).map(|b| if b { "1" } else { "0" });
        ng.check(&r[3], &kind_or(got), &format!("is {} flags={}", r[0], r[1]));
    }
    ng.finish();
}

#[test]
fn n営業日後() {
    let mut ng = Ng::new();
    for r in read_csv("bd_add.csv") {
        let got = calendar(&r[2], &r[3]).add_business_days(date(&r[0]), r[1].parse().unwrap());
        ng.check(&r[4], &kind_or(got), &format!("add {} n={} flags={}", r[0], r[1], r[2]));
    }
    ng.finish();
}

#[test]
fn 寄せ() {
    let mut ng = Ng::new();
    for r in read_csv("bd_adjust.csv") {
        let got = calendar(&r[2], &r[3]).adjust(date(&r[0]), code(&r[1]));
        ng.check(&r[4], &kind_or(got), &format!("adjust {} mode={}", r[0], r[1]));
    }
    ng.finish();
}

#[test]
fn 営業日数() {
    let mut ng = Ng::new();
    for r in read_csv("bd_count.csv") {
        let got = calendar(&r[2], &r[3]).count_business_days(date(&r[0]), date(&r[1]));
        ng.check(&r[4], &kind_or(got), &format!("count {}〜{}", r[0], r[1]));
    }
    ng.finish();
}

#[test]
fn 締め日と支払日() {
    let mut ng = Ng::new();
    for r in read_csv("payment.csv") {
        let got = calendar(&r[5], &r[6]).payment_date(
            date(&r[0]),
            r[1].parse().unwrap(),
            r[2].parse().unwrap(),
            r[3].parse().unwrap(),
            code(&r[4]),
        );
        ng.check(&r[7], &kind_or(got), &format!("payment {}", r.join(",")));
    }
    ng.finish();
}

#[test]
fn 月のn番目の営業日() {
    let mut ng = Ng::new();
    for r in read_csv("bd_nth.csv") {
        let got = calendar(&r[3], &r[4]).nth_business_day_of_month(
            r[0].parse().unwrap(),
            r[1].parse().unwrap(),
            r[2].parse().unwrap(),
        );
        ng.check(&r[5], &kind_or(got), &format!("nth {}-{} n={} flags={}", r[0], r[1], r[2], r[3]));
    }
    ng.finish();
    assert_eq!(
        BusinessCalendar::government().last_business_day_of_month(2026, 12).unwrap(),
        Date::new(2026, 12, 28).unwrap()
    );
    assert_eq!(
        BusinessCalendar::government().first_business_day_of_month(2027, 1).unwrap(),
        Date::new(2027, 1, 4).unwrap()
    );
}

#[test]
fn 営業日のエラー() {
    let d = |y, m, dd| Date::new(y, m, dd).unwrap();
    assert_eq!(
        BusinessCalendar::standard().is_business_day(d(2100, 1, 4)).unwrap_err().kind(),
        DateErrorKind::Range
    );
    assert!(BusinessCalendar::of(0).is_business_day(d(2100, 1, 4)).unwrap());
    assert!(BusinessCalendar::standard().add_business_days(d(2099, 12, 30), 5).is_err());
    assert_eq!(Adjust::of_code(9).unwrap_err().kind(), DateErrorKind::Invalid);
    assert!(BusinessCalendar::standard()
        .payment_date(d(2026, 1, 1), -1, 1, 0, Adjust::None)
        .is_err());
    // 毎日休み → 無限ループせず INVALID
    let mut all = Vec::new();
    let mut x = d(2026, 1, 1);
    while x.year() == 2026 {
        all.push(x);
        x = x.plus_days(1).unwrap();
    }
    all.push(d(2027, 1, 1));
    let e = BusinessCalendar::of(0)
        .with_closed_days(all)
        .add_business_days(d(2025, 12, 31), 1)
        .unwrap_err();
    assert_eq!(e.kind(), DateErrorKind::Invalid);
}

#[test]
fn 満年齢() {
    let mut ng = Ng::new();
    for r in read_csv("age.csv") {
        ng.check(&r[2], &kind_or(age(date(&r[0]), date(&r[1]))), &format!("{} {}", r[0], r[1]));
    }
    ng.finish();
    assert!(age(Date::new(2026, 12, 9).unwrap(), Date::new(2026, 12, 8).unwrap()).is_err());
}

#[test]
fn 入学年() {
    let mut ng = Ng::new();
    for r in read_csv("school_entry.csv") {
        ng.check(&r[1], &school_entry_year(date(&r[0])).to_string(), &r[0]);
    }
    ng.finish();
}
