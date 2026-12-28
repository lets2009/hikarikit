//! 数値の読み書き（numtext）: 数字のゆれを読む・漢数字を読む・固定小数・単位（千円・万円）・負の金額の書き方。
//!
//! - [`parse`] 数字のゆれ（全角・桁区切り・円・¥・▲△・かっこ・万 億 兆 千 百 十）を読んで金額・固定小数にする
//! - [`kanji`] 漢数字・大字を数にする・位取りの漢数字（二〇二六）にする
//! - [`format`] 固定小数の文字列・負の金額の書き方・3億5,000万 の形・千円などの単位の換算
//! - [`fixed`] 固定小数の桁数を変える
//!
//! 依存は bizcore だけ。金額（円）は絶対値 10^15 未満、固定小数は 10^18 未満。設計書 docs/numtext-design.md・説明書 docs/numtext.md、
//! 手本は Python 版 python/hikarikit/numtext/。

pub mod error_codes;
mod core;
pub mod fixed;
pub mod format;
pub mod kanji;
pub mod parse;
