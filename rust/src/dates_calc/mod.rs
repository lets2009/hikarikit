//! 日付の計算モジュール: 曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
//!
//! 日付は [`Date`]（年月日だけ。時刻・タイムゾーンは持たない）で受け渡し、範囲は 0001-01-01〜9999-12-31（外は RANGE）。
//! 内部では 0001-01-01 を 1 とする通日の整数で計算する（浮動小数点は使わない）。
//! エラーは日付モジュールと同じ [`DateError`]（種類は RANGE・INVALID・PARSE）。列挙の番号（曜日の番号・月末の扱いなど）の
//! 誤りは INVALID。仕様は `docs/dates-ext.md`。
//!
//! [`base`] は、`dates_text`・`dates_calendar`・`koyomi` が通日の計算・エラー・元号・祝日の引き口として使う部品
//! （これらは `dates` を直接使わず、このモジュールを通す）。

pub mod error_codes;
pub mod base;
mod calc;

pub use crate::dates::{Date, DateError, DateErrorKind};
pub use calc::*;
