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

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_RANK_RANK: &str = "values,order=,ties=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1.2";
#[allow(dead_code)]
pub(crate) const LOOK_RANK_RANK_TABLE: &str = "table,order=,ties=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1.2 HK-RANK-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_RANK_TOP_N: &str = "table,n=,order=,with_ties=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2 HK-RANK-0001=0 HK-RANK-0002=1 HK-RANK-0009=1";
#[allow(dead_code)]
pub(crate) const LOOK_RANK_PERCENT_RANK: &str = "values,value,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=2 HK-COM-0001=3";
#[allow(dead_code)]
pub(crate) const LOOK_RANK_DEVIATION_SCORE: &str = "values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_ABC_CLASSIFY: &str = "table,spec|HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0012=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-RANK-0001=0 HK-RANK-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_ABC_SUMMARY: &str = "result,digits=,mode=|HK-BIZ-0002=0 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2 HK-RANK-0001=0 HK-RANK-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_ABC_PARETO_COUNT: &str = "values,pct|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-RANK-0005=0 HK-RANK-0008=1";
