//! コード変換表のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// default が指定されていません
pub const MISSING_DEFAULT: &str = "HK-CMAP-0001";

/// 変換表の行が 2 列ありません
pub const SHORT_MAP_ROW: &str = "HK-CMAP-0002";

/// 変換表にないコードです
pub const CODE_NOT_FOUND: &str = "HK-CMAP-0003";

/// 同じコードに別のコードが対応しています
pub const CONFLICTING_MAPPING: &str = "HK-CMAP-0004";

/// 空のコードがあります
pub const BLANK_CODE_IN_MAP: &str = "HK-CMAP-0005";

/// つなぐ相手がありません
pub const UNMATCHED_MIDDLE: &str = "HK-CMAP-0006";

/// コードの一覧が多すぎます
pub const LIST_TOO_LONG: &str = "HK-CMAP-0007";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_MAP_NORMALIZE_KEY: &str = "code,fold=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_MAP_APPLY: &str = "code,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1 HK-CMAP-0003=0.1.2";
#[allow(dead_code)]
pub(crate) const LOOK_MAP_APPLY_ALL: &str = "codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1 HK-CMAP-0003=2 HK-CMAP-0004=1";
#[allow(dead_code)]
pub(crate) const LOOK_MAP_APPLY_COLUMN: &str = "table,col=,map,options|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-CMAP-0002=2 HK-CMAP-0003=3 HK-MIG-0003=1 HK-MIG-0004=1";
#[allow(dead_code)]
pub(crate) const LOOK_MAP_CHECK: &str = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_MAP_FIND_CYCLES: &str = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_MAP_MANY_TO_ONE: &str = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_MAP_ONE_TO_MANY: &str = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_MAP_INVERT: &str = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0 HK-CMAP-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_MAP_UNMAPPED: &str = "codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1";
#[allow(dead_code)]
pub(crate) const LOOK_MAP_UNUSED: &str = "codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1";
#[allow(dead_code)]
pub(crate) const LOOK_MAP_COMPOSE: &str = "a,b,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=0.1 HK-CMAP-0006=0";
