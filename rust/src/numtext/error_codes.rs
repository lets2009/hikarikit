//! 数の書き方のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 文字列が長すぎます
pub const TEXT_TOO_LONG: &str = "HK-NTEXT-0001";

/// 「¥」と「円」が両方あります
pub const CURRENCY_MARK_CONFLICT: &str = "HK-NTEXT-0002";

/// 符号が 2 つ以上あります
pub const TOO_MANY_SIGNS: &str = "HK-NTEXT-0003";

/// 数字として読めません
pub const NOT_A_NUMBER: &str = "HK-NTEXT-0004";

/// 単位の順序が不正です
pub const BAD_UNIT_ORDER: &str = "HK-NTEXT-0005";

/// 桁数が多すぎます
pub const TOO_MANY_DIGITS: &str = "HK-NTEXT-0006";

/// 値が扱える範囲の外です
pub const VALUE_OUT_OF_RANGE: &str = "HK-NTEXT-0007";

/// 小数点以下の桁数が 0〜18 の外です
pub const SCALE_OUT_OF_RANGE: &str = "HK-NTEXT-0008";
