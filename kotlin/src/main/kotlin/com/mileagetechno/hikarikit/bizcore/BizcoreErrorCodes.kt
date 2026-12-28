package com.mileagetechno.hikarikit.bizcore

/** 共通の部品のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object BizcoreErrorCodes {
    /** 答えが 64 ビットの整数に入りません */
    const val INT64_OVERFLOW = "HK-BIZ-0001"

    /** 割る数が 0 以下です */
    const val BAD_DIVISOR = "HK-BIZ-0002"

    /** 答えが扱える範囲の外です */
    const val ANSWER_OUT_OF_RANGE = "HK-BIZ-0003"

    /** 負の数の平方根は求められません */
    const val NEGATIVE_SQRT = "HK-BIZ-0004"

    /** 整数として読めません */
    const val NOT_INTEGER = "HK-BIZ-0005"

    /** 整数が決められた範囲の外です */
    const val INTEGER_NOT_ALLOWED = "HK-BIZ-0006"

    /** 整数が大きすぎます */
    const val INTEGER_TOO_LARGE = "HK-BIZ-0007"

    /** 小数として読めません */
    const val NOT_DECIMAL = "HK-BIZ-0008"

    /** 小数点以下の桁が多すぎます */
    const val TOO_MANY_DECIMALS = "HK-BIZ-0009"

    /** 整数部の桁が多すぎます */
    const val TOO_MANY_INT_DIGITS = "HK-BIZ-0010"

    /** 小数の桁が多すぎます */
    const val DECIMAL_TOO_LONG = "HK-BIZ-0011"

    /** spec の小数の指定が不正です */
    const val BAD_DECIMAL_SPEC = "HK-BIZ-0012"

    /** 値が大きすぎます */
    const val VALUE_TOO_LARGE = "HK-BIZ-0013"

    /** 件数が多すぎます */
    const val TOO_MANY_ITEMS = "HK-BIZ-0014"

    /** 表の行が多すぎます */
    const val TOO_MANY_ROWS = "HK-BIZ-0015"

    /** 小数点以下の桁数の指定が 0〜9 の外です */
    const val BAD_DIGITS = "HK-BIZ-0016"

    /** spec の書き方が不正です */
    const val SPEC_SYNTAX = "HK-BIZ-0017"

    /** spec の名前が不正です */
    const val SPEC_UNKNOWN_NAME = "HK-BIZ-0018"

    /** spec に必要な名前がありません */
    const val SPEC_MISSING_NAME = "HK-BIZ-0019"
}
