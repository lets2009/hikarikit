package com.mileagetechno.hikarikit.encoding

/** 文字コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object EncodingErrorCodes {
    /** 置き換え表の書き方が不正です */
    const val BAD_REPLACE_TABLE = "HK-ENC-0001"

    /** 表の項目が多すぎます */
    const val TABLE_TOO_LARGE = "HK-ENC-0002"

    /** UTF-8 として読めないバイトがあります */
    const val BAD_UTF8 = "HK-ENC-0003"

    /** UTF-16 として読めないバイトがあります */
    const val BAD_UTF16 = "HK-ENC-0004"

    /** 先頭に BOM がありません */
    const val NO_BOM = "HK-ENC-0005"

    /** 変換できない文字があります */
    const val CHAR_NOT_CONVERTIBLE = "HK-ENC-0006"

    /** 読めないバイトがあります */
    const val BAD_BYTES = "HK-ENC-0007"

    /** 変換表の書き方が不正です */
    const val BAD_CONVERSION_TABLE = "HK-ENC-0008"
}
