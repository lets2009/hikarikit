//! 金額モジュールを、全言語共通の正解表（tests/vectors/money_*.tsv）で照合する。

mod common;

use common::{read_tsv, Ng};
use hikarikit::money::kanji;
use hikarikit::money::tax::{self, Line};
use hikarikit::money::{MoneyError, Rounding};

/// 成功なら結果、MoneyError なら "!INVALID"
fn run<T: ToString>(r: Result<T, MoneyError>) -> String {
    r.map_or_else(|_| "!INVALID".to_string(), |v| v.to_string())
}

fn modes() -> Vec<Rounding> {
    (0..4).map(|m| Rounding::of_code(m).unwrap()).collect()
}

#[test]
fn 端数処理() {
    let mut ng = Ng::new();
    for r in read_tsv("money_round.tsv") {
        let (a, b): (i64, i64) = (r[0].parse().unwrap(), r[1].parse().unwrap());
        for (m, mode) in modes().into_iter().enumerate() {
            ng.check(&r[2 + m], &run(tax::round(a, b, mode)), &format!("round {}/{} {:?}", a, b, mode));
        }
    }
    ng.finish();
}

#[test]
fn 外税() {
    let mut ng = Ng::new();
    for r in read_tsv("money_tax.tsv") {
        let net: i64 = r[0].parse().unwrap();
        let rate: i32 = r[1].parse().unwrap();
        for (m, mode) in modes().into_iter().enumerate() {
            ng.check(&r[2 + m], &run(tax::tax_of_net(net, rate, mode)), &format!("tax {} {}% {:?}", net, rate, mode));
            if !r[2 + m].starts_with('!') {
                let want = net + r[2 + m].parse::<i64>().unwrap();
                ng.check(&want.to_string(), &run(tax::gross_of_net(net, rate, mode)), &format!("gross {}", net));
            }
        }
    }
    ng.finish();
}

#[test]
fn 内税() {
    let mut ng = Ng::new();
    for r in read_tsv("money_tax_included.tsv") {
        let gross: i64 = r[0].parse().unwrap();
        let rate: i32 = r[1].parse().unwrap();
        for (m, mode) in modes().into_iter().enumerate() {
            ng.check(&r[2 + m], &run(tax::tax_in_gross(gross, rate, mode)), &format!("taxIn {} {}% {:?}", gross, rate, mode));
            if !r[2 + m].starts_with('!') {
                let want = gross - r[2 + m].parse::<i64>().unwrap();
                ng.check(&want.to_string(), &run(tax::net_of_gross(gross, rate, mode)), &format!("net {}", gross));
            }
        }
    }
    ng.finish();
}

#[test]
fn インボイス() {
    let mut ng = Ng::new();
    for r in read_tsv("money_invoice.tsv") {
        let lines: Vec<Line> = r[0]
            .split(';')
            .filter(|p| !p.is_empty())
            .map(|p| {
                let x: Vec<&str> = p.split(':').collect();
                Line::new(x[0].parse().unwrap(), x[1].parse().unwrap())
            })
            .collect();
        let mode = Rounding::of_code(r[2].parse().unwrap()).unwrap();
        let got = tax::invoice(&lines, r[1] == "1", mode).map(|v| {
            v.iter()
                .map(|t| format!("{}:{}:{}:{}", t.rate, t.net, t.tax, t.gross))
                .collect::<Vec<_>>()
                .join(";")
        });
        ng.check(&r[3], &run(got), &format!("invoice [{}] inclusive={} mode={}", r[0], r[1], r[2]));
    }
    ng.finish();
}

#[test]
fn 漢数字と大字() {
    let mut ng = Ng::new();
    for r in read_tsv("money_kanji.tsv") {
        let n: i64 = r[0].parse().unwrap();
        ng.check(&r[1], &run(kanji::to_kanji(n)), &format!("kanji {}", n));
        ng.check(&r[2], &run(kanji::to_daiji(n)), &format!("daiji {}", n));
        ng.check(&r[3], &run(kanji::receipt_amount(n)), &format!("receipt {}", n));
    }
    for r in read_tsv("money_commas.tsv") {
        ng.check(&r[1], &run(kanji::with_commas(r[0].parse().unwrap())), &format!("commas {}", r[0]));
    }
    ng.finish();
}

#[test]
fn その他() {
    assert!(Rounding::of_code(4).is_err());
    assert!(Rounding::of_code(-1).is_err());
    assert_eq!(Rounding::HalfEven.code(), 3);
    assert!(tax::round(1, 0, Rounding::Down).is_err());
    assert_eq!(tax::round(-3, 2, Rounding::HalfUp), Ok(-2));
    // 端数処理の境目: 大きな数でも桁あふれしない
    assert_eq!(tax::round(i64::MAX, 2, Rounding::HalfUp), Ok(i64::MAX / 2 + 1));
    assert!(kanji::with_commas(i64::MIN).is_err());
}

#[test]
fn エラーの説明文と表示() {
    // 正解表は「エラーかどうか」しか見ないので、型の説明文・表示をここで確かめる
    let e = Rounding::of_code(9).unwrap_err();
    assert_eq!(e.message(), "[HK-COM-0001] 端数処理の番号が不正です: 9");
    assert_eq!(e.to_string(), e.message());
    assert_eq!(MoneyError::new("m").to_string(), "m");
}
