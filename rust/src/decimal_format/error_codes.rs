//! 10 進の形式（パック・ゾーン）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 桁数が 1〜18 の外です
pub const BAD_DIGIT_COUNT: &str = "HK-DEC-0001";

/// 値が桁数に入りません
pub const DIGITS_OVERFLOW: &str = "HK-DEC-0002";

/// データが空です
pub const EMPTY_DATA: &str = "HK-DEC-0003";

/// 桁の部分が読めません
pub const BAD_DIGIT_BYTE: &str = "HK-DEC-0004";

/// 符号が読めません
pub const BAD_SIGN: &str = "HK-DEC-0005";

/// バイト数が多すぎます
pub const TOO_MANY_BYTES: &str = "HK-DEC-0006";

/// 18 桁を超えます
pub const VALUE_TOO_MANY_DIGITS: &str = "HK-DEC-0007";

/// バイト数が桁数と合いません
pub const BYTE_LENGTH_MISMATCH: &str = "HK-DEC-0008";

/// 値が PICTURE の桁数に収まりません
pub const PICTURE_OVERFLOW: &str = "HK-DEC-0009";
