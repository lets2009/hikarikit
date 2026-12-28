//! 移行の照合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 空のセルがあります
pub const BLANK_NUMBER: &str = "HK-RECON-0001";

/// コントロールトータルの指定が不正です
pub const BAD_CONTROL_SPEC: &str = "HK-RECON-0002";

/// 行の列数が多すぎます
pub const ROW_TOO_WIDE: &str = "HK-RECON-0003";

/// コントロールトータルの列が数字ではありません
pub const BAD_TOTAL_COLUMN: &str = "HK-RECON-0004";

/// 区間の行数が 1 未満です
pub const BAD_BLOCK_SIZE: &str = "HK-RECON-0005";

/// 区間の行数が多すぎます
pub const BLOCK_SIZE_TOO_LARGE: &str = "HK-RECON-0006";
