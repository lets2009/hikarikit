//! 文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// flags の値が範囲の外です
pub const BAD_FLAGS: &str = "HK-TCHK-0001";

/// 1 文字ではありません
pub const NOT_ONE_CHAR: &str = "HK-TCHK-0002";

/// 水準が 1・2 以外です
pub const BAD_LEVEL: &str = "HK-TCHK-0003";

/// 郵便番号の形ではありません
pub const BAD_POSTAL_FORMAT: &str = "HK-TCHK-0004";
