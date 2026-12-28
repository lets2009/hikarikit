//! 文字コード（encoding）: UTF-8・UTF-16・BOM・CP932・EBCDIC（日本語）・利用者の変換表・外字の置き換え表。
//! 設計書 docs/encoding-design.md・説明書 docs/encoding.md。依存は bizcore だけ。
//!
//! CP932・EBCDIC の変換は埋め込んだ表（`tables`）だけで行い、言語・OS の変換機能は使わない（結果が環境で変わらない）。
//! 関数 id `encoding.utf8.encode` → [`utf8::encode`]。位置（`!INVALID@位置`）は文字の位置・バイトの位置（各関数の説明）。

pub mod error_codes;
pub mod bom;
mod codec;
pub mod convert;
pub mod cp932;
pub mod custom;
pub mod ebcdic;
mod tables;
pub mod utf16;
pub mod utf8;

use crate::bizcore::{invalid, invalid_w, Res};

/// 位置つきの INVALID
fn bad_at(code: &'static str, pos: usize) -> crate::bizcore::Error {
    invalid_w(&pos.to_string(), "").with_code(code)
}

fn check_range(v: i64, lo: i64, hi: i64, msg: &str) -> Res<i64> {
    if v < lo || v > hi {
        return Err(invalid(msg).with_code(crate::com_error_codes::BAD_ENUM));
    }
    Ok(v)
}
