//! 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 行の形が不正です
pub const BAD_ROW: &str = "HK-TREE-0001";

/// id の重複か循環があります
pub const DUP_OR_CYCLE: &str = "HK-TREE-0002";

/// 表に無い id です
pub const UNKNOWN_ID: &str = "HK-TREE-0003";

/// 番号が長すぎます
pub const OUTLINE_TOO_LONG: &str = "HK-TREE-0004";
