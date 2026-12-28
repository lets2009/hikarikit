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
