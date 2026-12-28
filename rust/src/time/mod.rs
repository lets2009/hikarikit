//! 時刻（time）: 時刻（HH:MM。00:00〜47:59）の読み書き・時間（分）の換算・日時の足し引き。
//!
//! 共通部品（bizcore）と日付の計算（dates_calc）に依存する。仕様は docs/time.md・docs/time-design.md、手本は Python 版 python/hikarikit/time/。
//! 関数 id `time.clock.parse` → [`clock::parse`]。

pub mod error_codes;
pub mod clock;
pub mod datetime;
pub mod duration;

use crate::bizcore::{fullwidth_ascii_to_half, is_ascii_digits, Error, Res};
use crate::dates_calc::DateError;

/// 日付の部品のエラーを、種類を変えずに bizcore のエラーにする
pub(crate) fn de(e: DateError) -> Error {
    Error::from_kind_name(e.kind().name(), e.message(), None)
}

/// 人が書いた文字を読む前の整形: 全角英数を半角にして、前後の空白を取る（NFKC は使わない）
fn read_text(text: &str) -> String {
    fullwidth_ascii_to_half(text).trim_matches(&[' ', '\t', '\r', '\n'][..]).to_string()
}

/// ASCII の 0〜9 だけか（空は偽）
fn digits(s: &str) -> bool {
    is_ascii_digits(s)
}

/// digits な文字列を整数にする（長い文字列は呼ぶ側が先に制限する）
fn atoi(s: &str) -> i64 {
    s.bytes().fold(0i64, |n, b| n * 10 + (b - b'0') as i64)
}

/// Python の str.partition（最初の sep で 3 つに分ける。無ければ s, "", ""）
fn partition<'a>(s: &'a str, sep: &str) -> (&'a str, &'a str, &'a str) {
    match s.find(sep) {
        Some(i) => (&s[..i], &s[i..i + sep.len()], &s[i + sep.len()..]),
        None => (s, "", ""),
    }
}
