//! 番号モジュールを、全言語共通の正解表（tests/vectors の number_*.tsv・code_*.tsv）で照合する。

mod common;

use common::{read_tsv, Ng};
use hikarikit::number::check_digits as cd;
use hikarikit::number::phone;
use hikarikit::number::public_codes as pc;
use hikarikit::number::NumberError;

fn valid(kind: &str, s: &str) -> bool {
    match kind {
        "mynumber" => cd::is_valid_my_number(s),
        "corporate" => cd::is_valid_corporate_number(s),
        "invoice" => cd::is_valid_invoice_number(s),
        "gtin" => cd::is_valid_gtin(s),
        "luhn" => cd::is_valid_luhn(s),
        _ => panic!("kind {}", kind),
    }
}

fn check(kind: &str, body: &str) -> String {
    let r = match kind {
        "mynumber" => cd::my_number_check_digit(body),
        "corporate" => cd::corporate_number_check_digit(body),
        "gtin" => cd::gtin_check_digit(body),
        "luhn" => cd::luhn_check_digit(body),
        _ => panic!("kind {}", kind),
    };
    run_num(r)
}

fn run_num(r: Result<u32, NumberError>) -> String {
    r.map_or("!INVALID".to_string(), |v| v.to_string())
}

fn run_str(r: Result<String, NumberError>) -> String {
    r.unwrap_or_else(|_| "!INVALID".to_string())
}

fn b(v: bool) -> &'static str {
    if v {
        "1"
    } else {
        "0"
    }
}

#[test]
fn 番号の検査() {
    let mut ng = Ng::new();
    let mut n = 0;
    for r in read_tsv("number_valid.tsv") {
        ng.check(&r[2], b(valid(&r[0], &r[1])), &format!("{} [{}]", r[0], r[1]));
        n += 1;
    }
    println!("番号の検査 {} 件", n);
    ng.finish();
}

#[test]
fn 検査用数字の計算() {
    let mut ng = Ng::new();
    for r in read_tsv("number_check.tsv") {
        ng.check(&r[2], &check(&r[0], &r[1]), &format!("{} [{}]", r[0], r[1]));
    }
    ng.finish();
}

#[test]
fn 正規化() {
    let mut ng = Ng::new();
    for r in read_tsv("number_normalize.tsv") {
        ng.check(&r[1], &cd::normalize(&r[0]), &format!("[{}]", r[0]));
    }
    ng.finish();
}

#[test]
fn 電話番号() {
    let mut ng = Ng::new();
    let mut n = 0;
    for r in read_tsv("number_phone.tsv") {
        ng.check(&r[1], &run_str(phone::format_phone(&r[0])), &format!("[{}]", r[0]));
        if phone::is_valid_phone(&r[0]) == r[1].starts_with('!') {
            ng.push(format!("is_valid_phone [{}]", r[0]));
        }
        n += 1;
    }
    assert!(n > 400);
    println!("電話番号 {} 件", n);
    ng.finish();
}

#[test]
fn 郵便番号() {
    let mut ng = Ng::new();
    for r in read_tsv("number_postal.tsv") {
        ng.check(&r[1], &run_str(phone::format_postal_code(&r[0])), &format!("[{}]", r[0]));
    }
    ng.finish();
}

#[test]
fn 空文字は偽() {
    assert!(!cd::is_valid_my_number("") && !cd::is_valid_corporate_number("")
        && !cd::is_valid_invoice_number("") && !cd::is_valid_gtin("") && !cd::is_valid_luhn(""));
    assert!(!phone::is_valid_phone(""));
    assert!(cd::is_valid_invoice_number(&cd::normalize("Ｔ７０００－０１２０－５０００２")));
    // 非 ASCII が混ざっても落ちない
    assert!(!cd::is_valid_my_number("１２３４５６７８９０１８"));
    assert!(!cd::is_valid_invoice_number("Tあああああああああああああ"));
    assert!(!pc::is_valid_school_code("Ａ１０１１１０００００１２"));
}

#[test]
fn 地方公共団体コード() {
    let mut ng = Ng::new();
    let mut n = 0;
    for r in read_tsv("code_lg.tsv") {
        ng.check(&r[1], b(pc::is_valid_local_government_code(&r[0])), &format!("lg [{}]", r[0]));
        n += 1;
    }
    for r in read_tsv("code_lg_check.tsv") {
        ng.check(&r[1], &run_num(pc::local_government_code_check_digit(&r[0])), &format!("lg cd [{}]", r[0]));
    }
    assert!(n > 1900);
    println!("地方公共団体コード {} 件", n);
    ng.finish();
}

#[test]
fn 学校コード() {
    let mut ng = Ng::new();
    for r in read_tsv("code_school.tsv") {
        ng.check(&r[1], b(pc::is_valid_school_code(&r[0])), &format!("school strict [{}]", r[0]));
        ng.check(&r[2], b(pc::is_valid_school_code_lenient(&r[0], true)), &format!("school lenient [{}]", r[0]));
    }
    for r in read_tsv("code_school_check.tsv") {
        ng.check(&r[1], &run_num(pc::school_code_check_digit(&r[0])), &format!("school cd [{}]", r[0]));
    }
    ng.finish();
}

#[test]
fn 保険者番号と都道府県() {
    let mut ng = Ng::new();
    for r in read_tsv("code_insurer.tsv") {
        ng.check(&r[1], b(pc::is_valid_insurer_number(&r[0])), &format!("insurer [{}]", r[0]));
    }
    for r in read_tsv("code_prefecture.tsv") {
        ng.check(&r[1], pc::prefecture_name(&r[0]).unwrap_or("!INVALID"), &format!("pref [{}]", r[0]));
    }
    ng.check("!INVALID", &run_num(pc::insurer_number_check_digit("011300")), "insurer cd 6");
    ng.check("2", &run_num(pc::insurer_number_check_digit("0113001")), "insurer cd");
    ng.finish();
}
