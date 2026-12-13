//! 日付の拡充・旧暦（dates_calc・dates_text・dates_calendar・koyomi）の正解表を、関数ごとに引く補助。
//!
//! 正解表（見出し `fn`・`a`〜`e`・`expected` の tsv）の行を、関数の id で選んで全件照合する。
//! 依存は `dates_calc` だけ（calendar のエラーの変換は、calendar のテスト側にある）。
#![allow(dead_code)]

use hikarikit::dates_calc::base::{date_of, parse_iso};
use hikarikit::dates_calc::{Date, DateError};

#[path = "../common/mod.rs"]
mod common;


/// 関数が返したエラーを、正解表の書き方（`!RANGE` `!INVALID@yearly:2` など）にしたもの
#[derive(Debug)]
pub struct TErr(pub String);

impl From<DateError> for TErr {
    fn from(e: DateError) -> TErr {
        TErr(format!("!{}", e.kind().name()))
    }
}

/// 引数 a〜e を受けて、戻り値を実行役の書き方の文字列にして返す関数
pub type Call = Box<dyn Fn(&[String]) -> Result<String, TErr>>;

/// 日付の引数。形は YYYY-MM-DD だが存在しない日（2100-02-29 など）は INVALID
pub fn d(s: &str) -> Result<Date, TErr> {
    Ok(date_of(parse_iso(s)?)?)
}

/// 整数の引数
pub fn i(s: &str) -> i64 {
    s.parse().unwrap_or_else(|_| panic!("整数ではありません: {:?}", s))
}

/// 真偽の引数
pub fn b(s: &str) -> bool {
    s == "true"
}

fn cell_escape(s: &str) -> String {
    s.replace('\\', "\\\\")
        .replace(';', "\\;")
        .replace('|', "\\|")
        .replace('\t', "\\t")
        .replace('\n', "\\n")
}

/// 表（行 × 文字列の列）の書き方（行を `;`、列を `|` でつなぐ）
pub fn w_table(rows: &[Vec<String>]) -> String {
    rows.iter()
        .map(|r| r.iter().map(|c| cell_escape(c)).collect::<Vec<_>>().join("|"))
        .collect::<Vec<_>>()
        .join(";")
}

/// 一覧の書き方（`|` でつなぐ）
pub fn w_list<T: ToString>(items: &[T]) -> String {
    items.iter().map(|x| x.to_string()).collect::<Vec<_>>().join("|")
}

/// 値なし
pub fn w_opt<T: ToString>(v: Option<T>) -> String {
    v.map_or_else(|| "!NULL".to_string(), |x| x.to_string())
}

/// 関数の表（id と呼び出し）を、正解表 `tables` の行で全件照合する。どの関数にも 1 行以上あること、不一致が無いことを確かめ、
/// 照合した行数を返す。
pub fn run_functions(tables: &[&str], fns: Vec<(&str, Call)>) -> usize {
    let mut rows: Vec<Vec<String>> = Vec::new();
    for t in tables {
        rows.extend(common::read_tsv(t));
    }
    let mut count = 0;
    let mut ng = common::Ng::new();
    for (id, call) in &fns {
        let mine: Vec<&Vec<String>> = rows.iter().filter(|r| r[0] == *id).collect();
        assert!(!mine.is_empty(), "正解表に行がありません: {}", id);
        for r in &mine {
            let mut cols: Vec<String> = r.iter().skip(1).cloned().collect();
            cols.resize(6, String::new());
            let got = match call(&cols[..5]) {
                Ok(s) => s,
                Err(TErr(s)) => s,
            };
            ng.check(&cols[5], &got, &format!("{} {:?}", id, &cols[..5]));
        }
        count += mine.len();
    }
    ng.finish();
    count
}
