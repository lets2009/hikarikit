//! 番号のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 検査用数字の元の桁が不正です
pub const BAD_DIGITS: &str = "HK-NUM-0001";

/// GTIN の桁数が不正です
pub const BAD_GTIN_LENGTH: &str = "HK-NUM-0002";

/// 公的コードの元の桁が不正です
pub const BAD_PUBLIC_CODE_BODY: &str = "HK-NUM-0003";

/// 電話番号として整形できません
pub const CANNOT_FORMAT_PHONE: &str = "HK-NUM-0004";

/// 郵便番号として整形できません
pub const CANNOT_FORMAT_POSTAL: &str = "HK-NUM-0005";
