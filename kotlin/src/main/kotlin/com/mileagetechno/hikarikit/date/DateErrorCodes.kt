package com.mileagetechno.hikarikit.date

/** 日付・暦のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object DateErrorCodes {
    /** 祝日の表にない年です */
    const val HOLIDAY_YEAR_OUT_OF_RANGE = "HK-DATE-0001"

    /** 日付が扱える範囲の外です */
    const val DATE_OUT_OF_RANGE = "HK-DATE-0002"

    /** 和暦で扱えない年です */
    const val WAREKI_OUT_OF_RANGE = "HK-DATE-0003"

    /** その元号の期間にない日です */
    const val OUTSIDE_ERA = "HK-DATE-0004"

    /** 和暦の年が不正です */
    const val BAD_ERA_YEAR = "HK-DATE-0005"

    /** 和暦として読めません */
    const val WAREKI_UNREADABLE = "HK-DATE-0006"

    /** 基準日が生年月日より前です */
    const val BASE_BEFORE_BIRTH = "HK-DATE-0007"

    /** 営業日が見つかりません */
    const val NO_BUSINESS_DAY = "HK-DATE-0008"

    /** 締め日・支払日の指定が不正です */
    const val BAD_PAYMENT_TERMS = "HK-DATE-0009"

    /** 何番目か、月の指定が不正です */
    const val BAD_NTH_OR_MONTH = "HK-DATE-0010"

    /** 年が 1〜9999 の外です */
    const val YEAR_OUT_OF_RANGE = "HK-DATE-0011"

    /** その月に、指定した番目の営業日はありません */
    const val NOT_ENOUGH_BUSINESS_DAYS = "HK-DATE-0012"
}
