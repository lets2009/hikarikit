//! 統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 分位の位置が正しくありません
pub const BAD_QUANTILE_POSITION: &str = "HK-STATS-0001";

/// 2 つの一覧の件数が違います
pub const COUNT_MISMATCH: &str = "HK-STATS-0002";

/// 重みが負です
pub const NEGATIVE_WEIGHT: &str = "HK-STATS-0003";
