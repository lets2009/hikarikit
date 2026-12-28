package com.mileagetechno.hikarikit.datestext

/** 日付の読み書きのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object DatesTextErrorCodes {
    /** 日付・年月の書き方が読み取れません */
    const val UNREADABLE = "HK-DTEXT-0001"

    /** 日付と曜日が合いません */
    const val WEEKDAY_MISMATCH = "HK-DTEXT-0002"

    /** 表示形式の引用符が閉じていません */
    const val UNCLOSED_QUOTE = "HK-DTEXT-0003"
}
