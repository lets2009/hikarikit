//! 入力の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// マスクの指定が不正です
pub const BAD_MASK: &str = "HK-VALID-0001";

/// DECIMAL の桁数の指定が不正です
pub const BAD_DECIMAL_SPEC: &str = "HK-VALID-0002";

/// 文字の種類の指定が不正です
pub const BAD_CHARSET_CLASSES: &str = "HK-VALID-0003";

/// 検査の種類がありません
pub const UNKNOWN_RULE: &str = "HK-VALID-0004";

/// 検査の引数が不正です
pub const BAD_RULE_PARAM: &str = "HK-VALID-0005";

/// 規則の行が多すぎます
pub const TOO_MANY_RULES: &str = "HK-VALID-0006";

/// 規則の行の形が不正です
pub const BAD_RULE_ROW: &str = "HK-VALID-0007";

/// キーの列の指定が不正です
pub const BAD_KEY_COLUMNS: &str = "HK-VALID-0008";

/// キーの列の数が合いません
pub const KEY_COLUMN_COUNT_MISMATCH: &str = "HK-VALID-0009";

/// 誤りの一覧の番号が数字ではありません
pub const BAD_ERROR_LIST: &str = "HK-VALID-0010";

/// 合計の突き合わせの列の指定が不正です
pub const BAD_SUM_COLUMN: &str = "HK-VALID-0011";
