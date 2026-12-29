package com.mileagetechno.hikarikit.allocate

/** 按分・単価のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object AllocateErrorCodes {
    /** 数量の小数点以下が 3 桁を超えています */
    const val QTY_TOO_MANY_DECIMALS = "HK-ALLOC-0001"

    /** 負の値は使えません */
    const val NEGATIVE_VALUE = "HK-ALLOC-0002"

    /** 数量が 0 以下です */
    const val QTY_NOT_POSITIVE = "HK-ALLOC-0003"

    /** 金額が 0 以上の整数ではありません */
    const val AMOUNT_NOT_NONNEG_INTEGER = "HK-ALLOC-0004"

    /** 表が空です */
    const val TABLE_EMPTY = "HK-ALLOC-0005"

    /** 受払の行の形が正しくありません */
    const val BAD_LEDGER_ROW = "HK-ALLOC-0006"

    /** 加重平均の件数・桁数が正しくありません */
    const val WEIGHTED_ARGS_INVALID = "HK-ALLOC-0007"

    /** 数量の合計が 0 です */
    const val QTY_TOTAL_ZERO = "HK-ALLOC-0008"

    /** 平均単価の桁数が 0〜6 の外です */
    const val PRICE_SCALE_OUT_OF_RANGE = "HK-ALLOC-0009"

    /** 払出が在庫より多いです */
    const val ISSUE_MORE_THAN_STOCK = "HK-ALLOC-0010"

    /** 払出数量が正しくありません */
    const val ISSUE_QTY_INVALID = "HK-ALLOC-0011"

    /** 値引きの率が 100 を超えています */
    const val DISCOUNT_RATE_OVER_100 = "HK-ALLOC-0012"

    /** 値引きの額が正しくありません */
    const val DISCOUNT_AMOUNT_INVALID = "HK-ALLOC-0013"

    /** 利益率（または桁数）が正しくありません */
    const val MARGIN_INVALID = "HK-ALLOC-0014"

    /** 値入率（または桁数）が正しくありません */
    const val MARKUP_INVALID = "HK-ALLOC-0015"

    /** 重みが正しくありません */
    const val WEIGHTS_INVALID = "HK-ALLOC-0016"

    /** 人数が 1 より小さいです */
    const val PEOPLE_LESS_THAN_1 = "HK-ALLOC-0017"

    /** 明細・値引きが正しくありません */
    const val LINES_DISCOUNT_INVALID = "HK-ALLOC-0018"

    /** 明細・税率が正しくありません */
    const val LINES_TAX_INVALID = "HK-ALLOC-0019"

    /** 金額が扱える範囲の外です */
    const val AMOUNT_OUT_OF_RANGE = "HK-ALLOC-0020"

    /** 結果が扱える範囲の外です */
    const val RESULT_OUT_OF_RANGE = "HK-ALLOC-0021"

    /** 在庫の数量・金額が扱える範囲の外です */
    const val STOCK_OUT_OF_RANGE = "HK-ALLOC-0022"

    /** 合計が扱える範囲の外です */
    const val SUM_OUT_OF_RANGE = "HK-ALLOC-0023"

    /** 調整した値が負になります */
    const val ADJUSTED_NEGATIVE = "HK-ALLOC-0024"

    /** 人数が多すぎます */
    const val PEOPLE_TOO_MANY = "HK-ALLOC-0025"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.look に渡す。公開しない）
    internal const val LOOK_SPLIT_BY_RATIO = "total,weights,remainder=|HK-ALLOC-0016=1 HK-ALLOC-0020=0 HK-COM-0001=2 HK-COM-0005=0"
    internal const val LOOK_SPLIT_EQUAL = "total,n=,remainder=|HK-ALLOC-0017=1 HK-ALLOC-0020=0 HK-ALLOC-0025=1 HK-COM-0001=2 HK-COM-0005=0"
    internal const val LOOK_SPLIT_DISCOUNT = "amounts,discount,remainder=|HK-ALLOC-0018=0.1 HK-COM-0001=2 HK-COM-0005=1"
    internal const val LOOK_SPLIT_TAX_TO_LINES = "nets,rate=,rounding=,remainder=|HK-ALLOC-0019=0.1 HK-COM-0001=2.3"
    internal const val LOOK_PRICE_LINE_TOTAL = "unit_price,quantity,rounding=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-COM-0001=2"
    internal const val LOOK_PRICE_APPLY_RATE = "amount,rate,rounding=|HK-ALLOC-0002=1 HK-ALLOC-0020=0 HK-BIZ-0008=1 HK-BIZ-0011=1 HK-COM-0001=2 HK-COM-0005=0"
    internal const val LOOK_PRICE_DISCOUNT = "amount,kind=,value,rounding=|HK-ALLOC-0002=0.2 HK-ALLOC-0013=0.2 HK-ALLOC-0020=0 HK-BIZ-0008=2 HK-BIZ-0011=2 HK-COM-0001=1.3 HK-COM-0005=0"
    internal const val LOOK_PRICE_MARGIN_TO_MARKUP = "margin,scale=,rounding=|HK-ALLOC-0014=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2"
    internal const val LOOK_PRICE_MARKUP_TO_MARGIN = "markup,scale=,rounding=|HK-ALLOC-0015=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2"
    internal const val LOOK_PRICE_PRICE_FROM_COST = "cost,kind=,percent,rounding=|HK-ALLOC-0002=0 HK-ALLOC-0020=0 HK-BIZ-0008=2 HK-BIZ-0011=2 HK-COM-0001=1.3 HK-COM-0005=0"
    internal const val LOOK_AVERAGE_WEIGHTED = "prices,quantities,scale=,rounding=|HK-ALLOC-0002=0.1 HK-ALLOC-0007=0.1.2 HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-COM-0001=3"
    internal const val LOOK_AVERAGE_MOVING = "rows,price_scale=,rounding=|HK-ALLOC-0002=0 HK-ALLOC-0004=0 HK-ALLOC-0005=0 HK-ALLOC-0006=0 HK-ALLOC-0009=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2"
    internal const val LOOK_AVERAGE_TOTAL = "rows,issue_qty,price_scale=,rounding=|HK-ALLOC-0002=0 HK-ALLOC-0004=0 HK-ALLOC-0005=0 HK-ALLOC-0006=0 HK-ALLOC-0009=2 HK-ALLOC-0010=1 HK-ALLOC-0011=1 HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-COM-0001=3"
}
