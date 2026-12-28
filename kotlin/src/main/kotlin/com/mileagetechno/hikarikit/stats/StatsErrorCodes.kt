package com.mileagetechno.hikarikit.stats

/** 統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object StatsErrorCodes {
    /** 分位の位置が正しくありません */
    const val BAD_QUANTILE_POSITION = "HK-STATS-0001"

    /** 2 つの一覧の件数が違います */
    const val COUNT_MISMATCH = "HK-STATS-0002"

    /** 重みが負です */
    const val NEGATIVE_WEIGHT = "HK-STATS-0003"
}
