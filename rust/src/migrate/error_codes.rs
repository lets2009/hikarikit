//! データ移行の変換のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 列番号の指定が不正です
pub const BAD_COLUMN_LIST: &str = "HK-MIG-0001";

/// 表の行が多すぎます
pub const TOO_MANY_ROWS: &str = "HK-MIG-0002";

/// 列番号が 1 未満です
pub const BAD_COLUMN_NUMBER: &str = "HK-MIG-0003";

/// 列番号が大きすぎます
pub const COLUMN_TOO_LARGE: &str = "HK-MIG-0004";

/// 数として読めません
pub const NUMBER_UNREADABLE: &str = "HK-MIG-0005";

/// 整数にできません
pub const NOT_WHOLE_NUMBER: &str = "HK-MIG-0006";

/// 数の桁が多すぎます
pub const NUMBER_TOO_LONG: &str = "HK-MIG-0007";

/// 真偽として読めません
pub const BAD_BOOL: &str = "HK-MIG-0008";

/// CP932 で表せない文字があります
pub const CHAR_NOT_CP932: &str = "HK-MIG-0009";

/// 小数点以下の桁数が多すぎます
pub const SCALE_TOO_LARGE: &str = "HK-MIG-0011";

/// 合計が範囲の外です
pub const SUM_OUT_OF_RANGE: &str = "HK-MIG-0012";

/// 引数の指定が不正です
pub const BAD_ARGUMENT: &str = "HK-MIG-0013";

/// 指定の値が大きすぎます
pub const VALUE_TOO_LARGE: &str = "HK-MIG-0014";

/// DECIMAL に収まりません
pub const DECIMAL_OVERFLOW: &str = "HK-MIG-0015";

/// 整数の型に収まりません
pub const INT_OVERFLOW: &str = "HK-MIG-0016";

/// 文字列が上限の長さを超えます
pub const TEXT_TOO_LONG: &str = "HK-MIG-0017";

/// 変換の引数が不正です
pub const BAD_PARAM: &str = "HK-MIG-0018";

/// concat は表の変換だけで使えます
pub const CONCAT_NEEDS_TABLE: &str = "HK-MIG-0019";

/// 定義の行が多すぎます
pub const TOO_MANY_RULES: &str = "HK-MIG-0020";

/// 定義の表が空です
pub const EMPTY_DEFS: &str = "HK-MIG-0021";

/// 定義の行の形が不正です
pub const BAD_DEF_ROW: &str = "HK-MIG-0022";

/// 定義の元の列が不正です
pub const BAD_DEF_SOURCE: &str = "HK-MIG-0023";

/// 桁あふれの定義の行が不正です
pub const BAD_LIMIT_ROW: &str = "HK-MIG-0024";

/// セルの値が読み取れません
pub const CELL_UNREADABLE: &str = "HK-MIG-0025";
