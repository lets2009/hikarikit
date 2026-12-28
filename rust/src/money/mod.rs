//! 金額モジュール: 端数処理（[`Rounding`]）と消費税・インボイス（[`tax`]）、
//! 漢数字・大字・領収書の金額・3 桁区切り（[`kanji`]）。
//!
//! 金額は円の整数（`i64`）で、途中の積は `i128` で計算する。浮動小数点は使わない。
//! 失敗は [`MoneyError`]。

pub mod error_codes;
mod error;
pub mod kanji;
mod rounding;
pub mod tax;

pub use error::MoneyError;
pub use rounding::Rounding;
