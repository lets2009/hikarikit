//! 文字コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 置き換え表の書き方が不正です
pub const BAD_REPLACE_TABLE: &str = "HK-ENC-0001";

/// 表の項目が多すぎます
pub const TABLE_TOO_LARGE: &str = "HK-ENC-0002";

/// UTF-8 として読めないバイトがあります
pub const BAD_UTF8: &str = "HK-ENC-0003";

/// UTF-16 として読めないバイトがあります
pub const BAD_UTF16: &str = "HK-ENC-0004";

/// 先頭に BOM がありません
pub const NO_BOM: &str = "HK-ENC-0005";

/// 変換できない文字があります
pub const CHAR_NOT_CONVERTIBLE: &str = "HK-ENC-0006";

/// 読めないバイトがあります
pub const BAD_BYTES: &str = "HK-ENC-0007";

/// 変換表の書き方が不正です
pub const BAD_CONVERSION_TABLE: &str = "HK-ENC-0008";
