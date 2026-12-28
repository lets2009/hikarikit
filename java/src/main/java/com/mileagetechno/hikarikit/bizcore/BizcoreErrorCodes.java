package com.mileagetechno.hikarikit.bizcore;

/** 共通の部品のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class BizcoreErrorCodes {
    private BizcoreErrorCodes() {
    }

    /** 答えが 64 ビットの整数に入りません */
    public static final String INT64_OVERFLOW = "HK-BIZ-0001";

    /** 割る数が 0 以下です */
    public static final String BAD_DIVISOR = "HK-BIZ-0002";

    /** 答えが扱える範囲の外です */
    public static final String ANSWER_OUT_OF_RANGE = "HK-BIZ-0003";

    /** 負の数の平方根は求められません */
    public static final String NEGATIVE_SQRT = "HK-BIZ-0004";

    /** 整数として読めません */
    public static final String NOT_INTEGER = "HK-BIZ-0005";

    /** 整数が決められた範囲の外です */
    public static final String INTEGER_NOT_ALLOWED = "HK-BIZ-0006";

    /** 整数が大きすぎます */
    public static final String INTEGER_TOO_LARGE = "HK-BIZ-0007";

    /** 小数として読めません */
    public static final String NOT_DECIMAL = "HK-BIZ-0008";

    /** 小数点以下の桁が多すぎます */
    public static final String TOO_MANY_DECIMALS = "HK-BIZ-0009";

    /** 整数部の桁が多すぎます */
    public static final String TOO_MANY_INT_DIGITS = "HK-BIZ-0010";

    /** 小数の桁が多すぎます */
    public static final String DECIMAL_TOO_LONG = "HK-BIZ-0011";

    /** spec の小数の指定が不正です */
    public static final String BAD_DECIMAL_SPEC = "HK-BIZ-0012";

    /** 値が大きすぎます */
    public static final String VALUE_TOO_LARGE = "HK-BIZ-0013";

    /** 件数が多すぎます */
    public static final String TOO_MANY_ITEMS = "HK-BIZ-0014";

    /** 表の行が多すぎます */
    public static final String TOO_MANY_ROWS = "HK-BIZ-0015";

    /** 小数点以下の桁数の指定が 0〜9 の外です */
    public static final String BAD_DIGITS = "HK-BIZ-0016";

    /** spec の書き方が不正です */
    public static final String SPEC_SYNTAX = "HK-BIZ-0017";

    /** spec の名前が不正です */
    public static final String SPEC_UNKNOWN_NAME = "HK-BIZ-0018";

    /** spec に必要な名前がありません */
    public static final String SPEC_MISSING_NAME = "HK-BIZ-0019";
}
