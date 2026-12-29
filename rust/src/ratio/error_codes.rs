//! 比率・伸び率のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 負の値は使えません
pub const NEGATIVE_VALUE: &str = "HK-RATIO-0001";

/// 2 つの一覧の件数が違います
pub const COUNT_MISMATCH: &str = "HK-RATIO-0002";

/// 表の行の列が足りません
pub const ROW_TOO_SHORT: &str = "HK-RATIO-0003";

/// 期の書き方が正しくありません
pub const BAD_PERIOD_TEXT: &str = "HK-RATIO-0004";

/// 期の月が 1〜12 の外です
pub const BAD_PERIOD_MONTH: &str = "HK-RATIO-0005";

/// 期の書き方がそろっていません
pub const PERIOD_STYLE_MIXED: &str = "HK-RATIO-0006";

/// 同じ期が 2 回あります
pub const DUPLICATE_PERIOD: &str = "HK-RATIO-0007";

/// 遡る期数が 1〜1200 の外です
pub const BAD_LAG: &str = "HK-RATIO-0008";

/// 移動平均の窓が 1〜100000 の外です
pub const BAD_WINDOW: &str = "HK-RATIO-0009";

/// 基準の位置が正しくありません
pub const BAD_BASE_POSITION: &str = "HK-RATIO-0010";

/// 0000 年は扱えません
pub const YEAR_ZERO: &str = "HK-RATIO-0011";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_RATE_PERCENT: &str = "numer,denom,unit=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4";
#[allow(dead_code)]
pub(crate) const LOOK_RATE_SHARE: &str = "values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_RATE_SHARE_FIT: &str = "values,digits=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-RATIO-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_RATE_GROWTH: &str = "current,previous,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=2 HK-COM-0001=3";
#[allow(dead_code)]
pub(crate) const LOOK_RATE_ACHIEVEMENT: &str = "actual,target,cap,digits=,mode=|HK-BIZ-0008=0.1.2 HK-BIZ-0011=0.1.2 HK-BIZ-0016=3 HK-COM-0001=4 HK-RATIO-0001=0.1.2";
#[allow(dead_code)]
pub(crate) const LOOK_RATE_CONTRIBUTION: &str = "current,previous,kind=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-RATIO-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_RATE_SERIES_CHANGE: &str = "table,lag=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=3 HK-RATIO-0003=0 HK-RATIO-0004=0 HK-RATIO-0007=0 HK-RATIO-0008=1";
#[allow(dead_code)]
pub(crate) const LOOK_SERIES_MOVING_AVERAGE: &str = "values,window=,partial=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-RATIO-0009=1";
#[allow(dead_code)]
pub(crate) const LOOK_SERIES_CUMULATIVE: &str = "values|HK-BIZ-0008=0 HK-BIZ-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_SERIES_CUMULATIVE_SHARE: &str = "values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_SERIES_INDEX: &str = "values,base_pos=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=3 HK-RATIO-0010=0.1";
