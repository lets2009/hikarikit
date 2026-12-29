//! 統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 分位の位置が正しくありません
pub const BAD_QUANTILE_POSITION: &str = "HK-STATS-0001";

/// 2 つの一覧の件数が違います
pub const COUNT_MISMATCH: &str = "HK-STATS-0002";

/// 重みが負です
pub const NEGATIVE_WEIGHT: &str = "HK-STATS-0003";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_COUNT: &str = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_SUM: &str = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_MIN: &str = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_MAX: &str = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_RANGE: &str = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_MEAN: &str = "values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_MEDIAN: &str = "values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_MODE: &str = "values,tie=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_MODES: &str = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_QUANTILE: &str = "values,p,method=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-STATS-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_IQR: &str = "values,method=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_VARIANCE: &str = "values,kind=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_STDDEV: &str = "values,kind=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_COVARIANCE: &str = "xs,ys,kind=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-STATS-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_WEIGHTED_MEAN: &str = "values,weights,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=2 HK-COM-0001=3 HK-STATS-0002=0.1 HK-STATS-0003=1";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_SQRT: &str = "value,digits=,mode=|HK-BIZ-0004=0 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_BASIC_ROUND: &str = "value,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2";
