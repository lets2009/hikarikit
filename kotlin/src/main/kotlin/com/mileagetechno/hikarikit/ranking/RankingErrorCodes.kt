package com.mileagetechno.hikarikit.ranking

/** 順位・ABC 分析のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object RankingErrorCodes {
    /** 表の行の列が足りません */
    const val ROW_TOO_SHORT = "HK-RANK-0001"

    /** 上位の件数が負です */
    const val TOP_N_NEGATIVE = "HK-RANK-0002"

    /** 百分率の小数点以下が 2 桁を超えています */
    const val PERCENT_TOO_MANY_DECIMALS = "HK-RANK-0003"

    /** ABC 分析の境目が正しくありません */
    const val BAD_ABC_BOUNDARY = "HK-RANK-0004"

    /** 金額が負です */
    const val NEGATIVE_AMOUNT = "HK-RANK-0005"

    /** 金額の合計が 0 です */
    const val TOTAL_ZERO = "HK-RANK-0006"

    /** ABC 分析の結果の形ではありません */
    const val BAD_CLASSIFY_RESULT = "HK-RANK-0007"

    /** 累積構成比が正しくありません */
    const val BAD_PARETO_PERCENT = "HK-RANK-0008"

    /** 上位の件数が多すぎます */
    const val TOP_N_TOO_LARGE = "HK-RANK-0009"
}
