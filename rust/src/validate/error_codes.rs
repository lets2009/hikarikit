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

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_IS_DECIMAL: &str = "text,precision=,scale=|HK-VALID-0002=1.2";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_IS_DATE: &str = "text,mode=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_IS_TIME: &str = "text,mode=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_IS_POSTAL: &str = "text,mode=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_IS_EMAIL: &str = "text,mode=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_IS_CHARSET: &str = "text,classes=|HK-VALID-0003=1";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_MATCHES_MASK: &str = "text,mask|HK-VALID-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_VALUE_COMPARE_DECIMAL: &str = "a,b|HK-MIG-0005=0.1 HK-MIG-0007=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_RULE_CHECK_VALUE: &str = "text,kind,params|HK-MIG-0005=2 HK-MIG-0007=2 HK-VALID-0004=1 HK-VALID-0005=2";
#[allow(dead_code)]
pub(crate) const LOOK_RULE_CHECK_RULES: &str = "rules|HK-VALID-0004=0 HK-VALID-0005=0 HK-VALID-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_TABLE_CHECK: &str = "table,rules,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0004=1 HK-VALID-0005=1 HK-VALID-0007=1";
#[allow(dead_code)]
pub(crate) const LOOK_TABLE_SUMMARY: &str = "errors|HK-VALID-0010=0";
#[allow(dead_code)]
pub(crate) const LOOK_TABLE_FIND_DUPLICATES: &str = "table,keys,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0008=1";
#[allow(dead_code)]
pub(crate) const LOOK_TABLE_CHECK_REF: &str = "table,cols,ref,refcols,options|HK-BIZ-0005=4 HK-BIZ-0017=4 HK-BIZ-0018=4 HK-VALID-0008=1.3";
#[allow(dead_code)]
pub(crate) const LOOK_TABLE_CHECK_ROWS: &str = "table,rules,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0007=1";
#[allow(dead_code)]
pub(crate) const LOOK_TABLE_CHECK_SUM: &str = "detail,totals,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-VALID-0011=2";
