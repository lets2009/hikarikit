//! 按分・単価のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 数量の小数点以下が 3 桁を超えています
pub const QTY_TOO_MANY_DECIMALS: &str = "HK-ALLOC-0001";

/// 負の値は使えません
pub const NEGATIVE_VALUE: &str = "HK-ALLOC-0002";

/// 数量が 0 以下です
pub const QTY_NOT_POSITIVE: &str = "HK-ALLOC-0003";

/// 金額が 0 以上の整数ではありません
pub const AMOUNT_NOT_NONNEG_INTEGER: &str = "HK-ALLOC-0004";

/// 表が空です
pub const TABLE_EMPTY: &str = "HK-ALLOC-0005";

/// 受払の行の形が正しくありません
pub const BAD_LEDGER_ROW: &str = "HK-ALLOC-0006";

/// 加重平均の件数・桁数が正しくありません
pub const WEIGHTED_ARGS_INVALID: &str = "HK-ALLOC-0007";

/// 数量の合計が 0 です
pub const QTY_TOTAL_ZERO: &str = "HK-ALLOC-0008";

/// 平均単価の桁数が 0〜6 の外です
pub const PRICE_SCALE_OUT_OF_RANGE: &str = "HK-ALLOC-0009";

/// 払出が在庫より多いです
pub const ISSUE_MORE_THAN_STOCK: &str = "HK-ALLOC-0010";

/// 払出数量が正しくありません
pub const ISSUE_QTY_INVALID: &str = "HK-ALLOC-0011";

/// 値引きの率が 100 を超えています
pub const DISCOUNT_RATE_OVER_100: &str = "HK-ALLOC-0012";

/// 値引きの額が正しくありません
pub const DISCOUNT_AMOUNT_INVALID: &str = "HK-ALLOC-0013";

/// 利益率（または桁数）が正しくありません
pub const MARGIN_INVALID: &str = "HK-ALLOC-0014";

/// 値入率（または桁数）が正しくありません
pub const MARKUP_INVALID: &str = "HK-ALLOC-0015";

/// 重みが正しくありません
pub const WEIGHTS_INVALID: &str = "HK-ALLOC-0016";

/// 人数が 1 より小さいです
pub const PEOPLE_LESS_THAN_1: &str = "HK-ALLOC-0017";

/// 明細・値引きが正しくありません
pub const LINES_DISCOUNT_INVALID: &str = "HK-ALLOC-0018";

/// 明細・税率が正しくありません
pub const LINES_TAX_INVALID: &str = "HK-ALLOC-0019";

/// 金額が扱える範囲の外です
pub const AMOUNT_OUT_OF_RANGE: &str = "HK-ALLOC-0020";

/// 結果が扱える範囲の外です
pub const RESULT_OUT_OF_RANGE: &str = "HK-ALLOC-0021";

/// 在庫の数量・金額が扱える範囲の外です
pub const STOCK_OUT_OF_RANGE: &str = "HK-ALLOC-0022";

/// 合計が扱える範囲の外です
pub const SUM_OUT_OF_RANGE: &str = "HK-ALLOC-0023";

/// 調整した値が負になります
pub const ADJUSTED_NEGATIVE: &str = "HK-ALLOC-0024";

/// 人数が多すぎます
pub const PEOPLE_TOO_MANY: &str = "HK-ALLOC-0025";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_SPLIT_BY_RATIO: &str = "total,weights,remainder=|HK-ALLOC-0016=1 HK-ALLOC-0020=0 HK-COM-0001=2 HK-COM-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_SPLIT_EQUAL: &str = "total,n=,remainder=|HK-ALLOC-0017=1 HK-ALLOC-0020=0 HK-ALLOC-0025=1 HK-COM-0001=2 HK-COM-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_SPLIT_DISCOUNT: &str = "amounts,discount,remainder=|HK-ALLOC-0018=0.1 HK-COM-0001=2 HK-COM-0005=1";
#[allow(dead_code)]
pub(crate) const LOOK_SPLIT_TAX_TO_LINES: &str = "nets,rate=,rounding=,remainder=|HK-ALLOC-0019=0.1 HK-COM-0001=2.3";
#[allow(dead_code)]
pub(crate) const LOOK_PRICE_LINE_TOTAL: &str = "unit_price,quantity,rounding=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-COM-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_PRICE_APPLY_RATE: &str = "amount,rate,rounding=|HK-ALLOC-0002=1 HK-ALLOC-0020=0 HK-BIZ-0008=1 HK-BIZ-0011=1 HK-COM-0001=2 HK-COM-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_PRICE_DISCOUNT: &str = "amount,kind=,value,rounding=|HK-ALLOC-0002=0.2 HK-ALLOC-0013=0.2 HK-ALLOC-0020=0 HK-BIZ-0008=2 HK-BIZ-0011=2 HK-COM-0001=1.3 HK-COM-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_PRICE_MARGIN_TO_MARKUP: &str = "margin,scale=,rounding=|HK-ALLOC-0014=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_PRICE_MARKUP_TO_MARGIN: &str = "markup,scale=,rounding=|HK-ALLOC-0015=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_PRICE_PRICE_FROM_COST: &str = "cost,kind=,percent,rounding=|HK-ALLOC-0002=0 HK-ALLOC-0020=0 HK-BIZ-0008=2 HK-BIZ-0011=2 HK-COM-0001=1.3 HK-COM-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_AVERAGE_WEIGHTED: &str = "prices,quantities,scale=,rounding=|HK-ALLOC-0002=0.1 HK-ALLOC-0007=0.1.2 HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-COM-0001=3";
#[allow(dead_code)]
pub(crate) const LOOK_AVERAGE_MOVING: &str = "rows,price_scale=,rounding=|HK-ALLOC-0002=0 HK-ALLOC-0004=0 HK-ALLOC-0005=0 HK-ALLOC-0006=0 HK-ALLOC-0009=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_AVERAGE_TOTAL: &str = "rows,issue_qty,price_scale=,rounding=|HK-ALLOC-0002=0 HK-ALLOC-0004=0 HK-ALLOC-0005=0 HK-ALLOC-0006=0 HK-ALLOC-0009=2 HK-ALLOC-0010=1 HK-ALLOC-0011=1 HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-COM-0001=3";
