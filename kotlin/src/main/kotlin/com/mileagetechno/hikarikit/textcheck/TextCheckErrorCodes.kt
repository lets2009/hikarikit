package com.mileagetechno.hikarikit.textcheck

/** 文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object TextCheckErrorCodes {
    /** flags の値が範囲の外です */
    const val BAD_FLAGS = "HK-TCHK-0001"

    /** 1 文字ではありません */
    const val NOT_ONE_CHAR = "HK-TCHK-0002"

    /** 水準が 1・2 以外です */
    const val BAD_LEVEL = "HK-TCHK-0003"

    /** 郵便番号の形ではありません */
    const val BAD_POSTAL_FORMAT = "HK-TCHK-0004"
}
