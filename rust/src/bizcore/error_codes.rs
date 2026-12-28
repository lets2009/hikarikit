//! 共通の部品のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 答えが 64 ビットの整数に入りません
pub const INT64_OVERFLOW: &str = "HK-BIZ-0001";

/// 割る数が 0 以下です
pub const BAD_DIVISOR: &str = "HK-BIZ-0002";

/// 答えが扱える範囲の外です
pub const ANSWER_OUT_OF_RANGE: &str = "HK-BIZ-0003";

/// 負の数の平方根は求められません
pub const NEGATIVE_SQRT: &str = "HK-BIZ-0004";

/// 整数として読めません
pub const NOT_INTEGER: &str = "HK-BIZ-0005";

/// 整数が決められた範囲の外です
pub const INTEGER_NOT_ALLOWED: &str = "HK-BIZ-0006";

/// 整数が大きすぎます
pub const INTEGER_TOO_LARGE: &str = "HK-BIZ-0007";

/// 小数として読めません
pub const NOT_DECIMAL: &str = "HK-BIZ-0008";

/// 小数点以下の桁が多すぎます
pub const TOO_MANY_DECIMALS: &str = "HK-BIZ-0009";

/// 整数部の桁が多すぎます
pub const TOO_MANY_INT_DIGITS: &str = "HK-BIZ-0010";

/// 小数の桁が多すぎます
pub const DECIMAL_TOO_LONG: &str = "HK-BIZ-0011";

/// spec の小数の指定が不正です
pub const BAD_DECIMAL_SPEC: &str = "HK-BIZ-0012";

/// 値が大きすぎます
pub const VALUE_TOO_LARGE: &str = "HK-BIZ-0013";

/// 件数が多すぎます
pub const TOO_MANY_ITEMS: &str = "HK-BIZ-0014";

/// 表の行が多すぎます
pub const TOO_MANY_ROWS: &str = "HK-BIZ-0015";

/// 小数点以下の桁数の指定が 0〜9 の外です
pub const BAD_DIGITS: &str = "HK-BIZ-0016";

/// spec の書き方が不正です
pub const SPEC_SYNTAX: &str = "HK-BIZ-0017";

/// spec の名前が不正です
pub const SPEC_UNKNOWN_NAME: &str = "HK-BIZ-0018";

/// spec に必要な名前がありません
pub const SPEC_MISSING_NAME: &str = "HK-BIZ-0019";
