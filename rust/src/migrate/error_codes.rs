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

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_PARSE_BOOL: &str = "text|HK-MIG-0008=0";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_PARSE_NUMBER: &str = "text,mode=|HK-COM-0001=1 HK-MIG-0005=0 HK-MIG-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_SET_SCALE: &str = "number,scale=,mode=|HK-COM-0001=2 HK-MIG-0005=0 HK-MIG-0007=0 HK-MIG-0013=1";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_FIT_DECIMAL: &str = "number,precision=,scale=,mode=|HK-COM-0001=3 HK-MIG-0005=0 HK-MIG-0007=0 HK-MIG-0013=1.2";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_FIT_INT: &str = "number,bits=,signed=|HK-COM-0001=1 HK-MIG-0005=0 HK-MIG-0006=0 HK-MIG-0007=0 HK-MIG-0016=0";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_LENGTH: &str = "text,unit=|HK-COM-0001=1 HK-MIG-0009=0";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_FIT_TEXT: &str = "text,max=,unit=,mode=|HK-COM-0001=2.3 HK-MIG-0013=1 HK-MIG-0014=1 HK-MIG-0017=0";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_PAD: &str = "text,width=,fill,side=|HK-MIG-0013=1.2.3 HK-MIG-0014=1";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_SUBSTR: &str = "text,start=,length=|HK-MIG-0013=1.2 HK-MIG-0014=1.2";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_SPLIT_PART: &str = "text,delimiter,index=|HK-MIG-0013=1.2 HK-MIG-0014=2";
#[allow(dead_code)]
pub(crate) const LOOK_CONVERT_VALUE: &str = "text,kind,params|HK-MIG-0005=0 HK-MIG-0006=0 HK-MIG-0007=0 HK-MIG-0018=1.2";
#[allow(dead_code)]
pub(crate) const LOOK_CONVERT_APPLY: &str = "table,defs,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0018=1 HK-MIG-0021=1 HK-MIG-0022=1 HK-MIG-0023=1";
#[allow(dead_code)]
pub(crate) const LOOK_CONVERT_APPLY_COLUMN: &str = "table,col=,kind,params,options|HK-BIZ-0005=4 HK-BIZ-0017=4 HK-BIZ-0018=4 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0008=4 HK-MIG-0018=2.3";
#[allow(dead_code)]
pub(crate) const LOOK_CONVERT_ERRORS: &str = "table,defs,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0018=1 HK-MIG-0021=1 HK-MIG-0022=1 HK-MIG-0023=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CONVERT_CHECK_DEFS: &str = "defs,ncols=|HK-MIG-0013=1 HK-MIG-0018=0 HK-MIG-0021=0 HK-MIG-0022=0 HK-MIG-0023=0";
#[allow(dead_code)]
pub(crate) const LOOK_CONVERT_FIND_OVERFLOW: &str = "table,limits,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0024=1";
