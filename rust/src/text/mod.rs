//! 文字モジュール: 全角⇔半角・ひらがな⇔カタカナ（[`kana`]）、
//! 全銀フォーマット用の半角カナと口座名義の略語（[`zengin`]）、
//! CP932（Windows の Shift_JIS）で表せない文字の検出（[`cp932`]）。
//!
//! 失敗は [`TextError`]。変換できなかった文字の位置（コードポイント単位・0 始まり）は
//! [`TextError::index`] で分かる。

pub mod error_codes;
pub mod cp932;
mod cp932_table;
mod error;
pub mod kana;
pub mod zengin;

pub use error::TextError;
