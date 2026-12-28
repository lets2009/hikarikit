package com.mileagetechno.hikarikit.migrate

/** データ移行の変換のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object MigrateErrorCodes {
    /** 列番号の指定が不正です */
    const val BAD_COLUMN_LIST = "HK-MIG-0001"

    /** 表の行が多すぎます */
    const val TOO_MANY_ROWS = "HK-MIG-0002"

    /** 列番号が 1 未満です */
    const val BAD_COLUMN_NUMBER = "HK-MIG-0003"

    /** 列番号が大きすぎます */
    const val COLUMN_TOO_LARGE = "HK-MIG-0004"

    /** 数として読めません */
    const val NUMBER_UNREADABLE = "HK-MIG-0005"

    /** 整数にできません */
    const val NOT_WHOLE_NUMBER = "HK-MIG-0006"

    /** 数の桁が多すぎます */
    const val NUMBER_TOO_LONG = "HK-MIG-0007"

    /** 真偽として読めません */
    const val BAD_BOOL = "HK-MIG-0008"

    /** CP932 で表せない文字があります */
    const val CHAR_NOT_CP932 = "HK-MIG-0009"

    /** 文字列に不正な文字が含まれています */
    const val SURROGATE_CHAR = "HK-MIG-0010"

    /** 小数点以下の桁数が多すぎます */
    const val SCALE_TOO_LARGE = "HK-MIG-0011"

    /** 合計が範囲の外です */
    const val SUM_OUT_OF_RANGE = "HK-MIG-0012"

    /** 引数の指定が不正です */
    const val BAD_ARGUMENT = "HK-MIG-0013"

    /** 指定の値が大きすぎます */
    const val VALUE_TOO_LARGE = "HK-MIG-0014"

    /** DECIMAL に収まりません */
    const val DECIMAL_OVERFLOW = "HK-MIG-0015"

    /** 整数の型に収まりません */
    const val INT_OVERFLOW = "HK-MIG-0016"

    /** 文字列が上限の長さを超えます */
    const val TEXT_TOO_LONG = "HK-MIG-0017"

    /** 変換の引数が不正です */
    const val BAD_PARAM = "HK-MIG-0018"

    /** concat は表の変換だけで使えます */
    const val CONCAT_NEEDS_TABLE = "HK-MIG-0019"

    /** 定義の行が多すぎます */
    const val TOO_MANY_RULES = "HK-MIG-0020"

    /** 定義の表が空です */
    const val EMPTY_DEFS = "HK-MIG-0021"

    /** 定義の行の形が不正です */
    const val BAD_DEF_ROW = "HK-MIG-0022"

    /** 定義の元の列が不正です */
    const val BAD_DEF_SOURCE = "HK-MIG-0023"

    /** 桁あふれの定義の行が不正です */
    const val BAD_LIMIT_ROW = "HK-MIG-0024"

    /** セルの値が読み取れません */
    const val CELL_UNREADABLE = "HK-MIG-0025"
}
