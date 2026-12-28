package com.mileagetechno.hikarikit

/** 共通のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object ComErrorCodes {
    /** 区分の番号が表にありません */
    const val BAD_ENUM = "HK-COM-0001"

    /** 存在しない日付です */
    const val NO_SUCH_DATE = "HK-COM-0002"

    /** 64 ビットの最小値は使えません */
    const val INT64_MIN = "HK-COM-0005"
}
