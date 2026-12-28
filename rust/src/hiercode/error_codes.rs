//! 階層コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 段の桁数の指定が不正です
pub const BAD_WIDTHS: &str = "HK-HCODE-0001";

/// 区切り文字の指定が不正です
pub const BAD_SEP: &str = "HK-HCODE-0002";

/// 使う文字の指定が不正です
pub const BAD_CHARS: &str = "HK-HCODE-0003";

/// コードが空です
pub const CODE_EMPTY: &str = "HK-HCODE-0004";

/// コードの長さが不正です
pub const BAD_CODE_LENGTH: &str = "HK-HCODE-0005";

/// 段の数が不正です
pub const BAD_LEVEL_COUNT: &str = "HK-HCODE-0006";

/// 段の書き方が不正です
pub const BAD_SEGMENT: &str = "HK-HCODE-0007";

/// 段が 0 です
pub const ZERO_SEGMENT: &str = "HK-HCODE-0008";

/// 段の数が多すぎます
pub const TOO_MANY_LEVELS: &str = "HK-HCODE-0009";

/// 段の桁数に入りません
pub const SEGMENT_OVERFLOW: &str = "HK-HCODE-0010";
