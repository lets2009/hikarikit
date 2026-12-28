//! 番号モジュール: 検査用数字（[`check_digits`]）、電話番号・郵便番号の整形（[`phone`]）、
//! 公的コード（全国地方公共団体コード・学校コード・保険者番号・都道府県コード。[`public_codes`]）。
//!
//! 失敗は [`NumberError`]。

pub mod error_codes;
pub mod check_digits;
mod error;
pub mod phone;
mod phone_area_table;
pub mod public_codes;

pub use error::NumberError;

/// 半角数字だけで、`len` 桁（`len` が `None` なら 1 桁以上）
pub(crate) fn is_digits(s: &str, len: Option<usize>) -> bool {
    if s.is_empty() || len.is_some_and(|n| s.len() != n) {
        return false;
    }
    s.bytes().all(|b| b.is_ascii_digit())
}
