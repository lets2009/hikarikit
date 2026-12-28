package com.mileagetechno.hikarikit.money

/** 金額のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object MoneyErrorCodes {
    /** 金額が扱える範囲の外です */
    const val AMOUNT_OUT_OF_RANGE = "HK-MONEY-0001"

    /** 税率が 0〜100 の外です */
    const val RATE_OUT_OF_RANGE = "HK-MONEY-0002"

    /** 割る数が 0 以下です */
    const val DENOMINATOR_NOT_POSITIVE = "HK-MONEY-0003"

    /** 漢数字・大字にできる範囲の外です */
    const val KANJI_OUT_OF_RANGE = "HK-MONEY-0004"

    /** 領収書の金額が扱える範囲の外です */
    const val RECEIPT_AMOUNT_OUT_OF_RANGE = "HK-MONEY-0005"

    /** 表の欄が整数ではありません */
    const val CELL_NOT_INTEGER = "HK-MONEY-0006"
}
