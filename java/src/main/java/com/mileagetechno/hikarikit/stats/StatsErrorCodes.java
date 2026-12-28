package com.mileagetechno.hikarikit.stats;

/** 統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class StatsErrorCodes {
    private StatsErrorCodes() {
    }

    /** 分位の位置が正しくありません */
    public static final String BAD_QUANTILE_POSITION = "HK-STATS-0001";

    /** 2 つの一覧の件数が違います */
    public static final String COUNT_MISMATCH = "HK-STATS-0002";

    /** 重みが負です */
    public static final String NEGATIVE_WEIGHT = "HK-STATS-0003";
}
