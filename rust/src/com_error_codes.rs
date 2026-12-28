//! 共通のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 区分の番号が表にありません
pub const BAD_ENUM: &str = "HK-COM-0001";

/// 存在しない日付です
pub const NO_SUCH_DATE: &str = "HK-COM-0002";

/// 64 ビットの最小値は使えません
pub const INT64_MIN: &str = "HK-COM-0005";
