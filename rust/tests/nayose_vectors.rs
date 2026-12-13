//! 名寄せモジュールを、全言語共通の正解表（tests/vectors/nayose_*.tsv）で照合する。

mod common;

use common::{read_tsv, Ng};
use hikarikit::nayose::{self, NayoseError};

/// 成功なら結果、NayoseError なら "!INVALID"
fn run(r: Result<String, NayoseError>) -> String {
    r.unwrap_or_else(|_| "!INVALID".to_string())
}

fn n(s: &str) -> i32 {
    s.parse().unwrap()
}

#[test]
fn 定数() {
    assert_eq!(63, nayose::STANDARD);
    assert_eq!(255, nayose::LOOSE);
    assert_eq!(
        nayose::WIDTH | nayose::COMPAT | nayose::KANJI | nayose::SPACE | nayose::CASE | nayose::HYPHEN,
        nayose::STANDARD
    );
    assert_eq!(nayose::STANDARD | nayose::SYMBOL | nayose::KANA_LOOSE, nayose::LOOSE);
}

#[test]
fn テキストのそろえ() {
    let mut ng = Ng::new();
    let mut count = 0;
    for file in ["nayose_text.tsv", "nayose_text_table.tsv"] {
        for r in read_tsv(file) {
            count += 1;
            ng.check(&r[2], &run(nayose::normalize_text(&r[0], n(&r[1]))), &format!("{} [{}] flags={}", file, r[0], r[1]));
        }
    }
    println!("nayose_text*.tsv {} 件", count);
    assert!(count > 0);
    ng.finish();
}

#[test]
fn 標準の漢字() {
    let mut ng = Ng::new();
    let rows = read_tsv("nayose_kanji.tsv");
    for r in &rows {
        ng.check(&r[1], &nayose::standard_kanji(&r[0]), &format!("kanji [{}]", r[0]));
    }
    println!("nayose_kanji.tsv {} 件", rows.len());
    assert!(!rows.is_empty());
    ng.finish();
}

#[test]
fn 会社名() {
    let mut ng = Ng::new();
    let rows = read_tsv("nayose_company.tsv");
    for r in &rows {
        ng.check(
            &r[3],
            &run(nayose::normalize_company(&r[0], n(&r[1]), n(&r[2]))),
            &format!("company [{}] flags={} mode={}", r[0], r[1], r[2]),
        );
    }
    println!("nayose_company.tsv {} 件", rows.len());
    assert!(!rows.is_empty());
    ng.finish();
}

#[test]
fn 法人格の分解() {
    let mut ng = Ng::new();
    let rows = read_tsv("nayose_company_parts.tsv");
    for r in &rows {
        let p = nayose::company_parts(&r[0]);
        ng.check(
            &format!("{}\t{}\t{}", r[1], r[2], r[3]),
            &format!("{}\t{}\t{}", p.kind, p.position, p.body),
            &format!("parts [{}]", r[0]),
        );
    }
    println!("nayose_company_parts.tsv {} 件", rows.len());
    assert!(!rows.is_empty());
    ng.finish();
}

#[test]
fn 氏名() {
    let mut ng = Ng::new();
    let rows = read_tsv("nayose_person.tsv");
    for r in &rows {
        ng.check(&r[2], &run(nayose::normalize_person(&r[0], n(&r[1]))), &format!("person [{}] flags={}", r[0], r[1]));
    }
    println!("nayose_person.tsv {} 件", rows.len());
    assert!(!rows.is_empty());
    ng.finish();
}

#[test]
fn 読みのカナ() {
    let mut ng = Ng::new();
    let rows = read_tsv("nayose_kana.tsv");
    for r in &rows {
        ng.check(&r[2], &run(nayose::normalize_kana(&r[0], n(&r[1]))), &format!("kana [{}] flags={}", r[0], r[1]));
    }
    println!("nayose_kana.tsv {} 件", rows.len());
    assert!(!rows.is_empty());
    ng.finish();
}

#[test]
fn 住所() {
    let mut ng = Ng::new();
    let rows = read_tsv("nayose_address.tsv");
    for r in &rows {
        ng.check(&r[2], &run(nayose::normalize_address(&r[0], n(&r[1]))), &format!("address [{}] flags={}", r[0], r[1]));
    }
    println!("nayose_address.tsv {} 件", rows.len());
    assert!(!rows.is_empty());
    ng.finish();
}

#[test]
fn 範囲外はエラー() {
    assert!(nayose::normalize_text("a", -1).is_err());
    assert!(nayose::normalize_text("a", 256).is_err());
    assert!(nayose::normalize_company("a", 0, 3).is_err());
    assert!(nayose::normalize_company("a", 0, -1).is_err());
    assert!(nayose::normalize_person("a", 256).is_err());
    assert!(nayose::normalize_kana("a", -1).is_err());
    assert!(nayose::normalize_address("a", 256).is_err());
    assert_eq!("", nayose::normalize_text("", 255).unwrap());
}

#[test]
fn タブと改行も空白として取り除く() {
    assert_eq!("山田太郎花子", nayose::normalize_text("山田\t太郎\n花子", nayose::SPACE).unwrap());
    assert_eq!("山田 太郎", nayose::normalize_person("\t山田 太郎\r\n", 0).unwrap());
}
