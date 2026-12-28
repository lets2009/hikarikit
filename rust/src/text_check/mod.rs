//! 文字の検査（[`kind`]）と文字の整え（[`clean`]）（text_check モジュール。docs/text-check.md）。既存の text とは別のモジュール。
//!
//! 文字の位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）。言語の文字クラス・地域設定・浮動小数点は使わない。
//! 依存は bizcore・encoding（CP932 の表。検査の 3 関数だけ）。手本は Python 版 python/hikarikit/text_check/。

pub mod error_codes;
pub mod clean;
pub mod kind;

use crate::text_check::error_codes as ec;
use crate::bizcore::{invalid, Res};

const SPACE_FULL: u32 = 0x3000;
const SPACE_HALF: u32 = 0x20;

fn flags_ok(flags: i64, mx: i64) -> Res<i64> {
    if flags < 0 || flags > mx {
        return Err(invalid("flags が不正です").with_code(ec::BAD_FLAGS));
    }
    Ok(flags)
}
