//! 順位・ABC 分析のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 表の行の列が足りません
pub const ROW_TOO_SHORT: &str = "HK-RANK-0001";

/// 上位の件数が負です
pub const TOP_N_NEGATIVE: &str = "HK-RANK-0002";

/// 百分率の小数点以下が 2 桁を超えています
pub const PERCENT_TOO_MANY_DECIMALS: &str = "HK-RANK-0003";

/// ABC 分析の境目が正しくありません
pub const BAD_ABC_BOUNDARY: &str = "HK-RANK-0004";

/// 金額が負です
pub const NEGATIVE_AMOUNT: &str = "HK-RANK-0005";

/// 金額の合計が 0 です
pub const TOTAL_ZERO: &str = "HK-RANK-0006";

/// ABC 分析の結果の形ではありません
pub const BAD_CLASSIFY_RESULT: &str = "HK-RANK-0007";

/// 累積構成比が正しくありません
pub const BAD_PARETO_PERCENT: &str = "HK-RANK-0008";

/// 上位の件数が多すぎます
pub const TOP_N_TOO_LARGE: &str = "HK-RANK-0009";
