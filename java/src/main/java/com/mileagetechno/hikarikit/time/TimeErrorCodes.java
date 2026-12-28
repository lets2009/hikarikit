package com.mileagetechno.hikarikit.time;

/** 時刻のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class TimeErrorCodes {
    private TimeErrorCodes() {
    }

    /** 時刻が HH:MM の形ではありません */
    public static final String CLOCK_FORMAT = "HK-TIME-0001";

    /** 分・秒が 00〜59 の外です */
    public static final String MINUTE_OVER_59 = "HK-TIME-0002";

    /** 時が 00〜47 の外です */
    public static final String CLOCK_HOUR_OUT_OF_RANGE = "HK-TIME-0003";

    /** 時刻・時間の書き方が読み取れません */
    public static final String UNREADABLE = "HK-TIME-0004";

    /** 午前・午後の時が 0〜11 の外です */
    public static final String BAD_AMPM_HOUR = "HK-TIME-0005";

    /** 24 時以上は午前・午後で表せません */
    public static final String AMPM_NOT_ALLOWED = "HK-TIME-0006";

    /** 小数点以下の桁数が 0〜4 の外です */
    public static final String BAD_DECIMAL_DIGITS = "HK-TIME-0007";

    /** 丸める単位が 1〜1440 分の外です */
    public static final String BAD_ROUND_UNIT = "HK-TIME-0008";

    /** 分・結果が 00:00〜47:59 の外です */
    public static final String CLOCK_RESULT_OUT_OF_RANGE = "HK-TIME-0009";

    /** 足す分の絶対値が大きすぎます */
    public static final String ADD_MINUTES_TOO_LARGE = "HK-TIME-0010";

    /** 終了が開始より前です */
    public static final String TIME_PERIOD_REVERSED = "HK-TIME-0011";

    /** 時間が 99999 時間 59 分の外です */
    public static final String DURATION_OUT_OF_RANGE = "HK-TIME-0012";

    /** 小数の時間が分で割り切れません */
    public static final String NOT_WHOLE_MINUTE = "HK-TIME-0013";

    /** 日時が YYYY-MM-DD HH:MM の形ではありません */
    public static final String DATETIME_FORMAT = "HK-TIME-0014";

    /** 日時の時刻が不正です */
    public static final String BAD_DATETIME_TIME = "HK-TIME-0015";

    /** 日時が範囲の外です */
    public static final String DATETIME_OUT_OF_RANGE = "HK-TIME-0016";
}
