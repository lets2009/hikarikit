package com.mileagetechno.hikarikit.datescalendar

import com.mileagetechno.hikarikit.date.HikariKitDateException
import com.mileagetechno.hikarikit.datescalc.HikariKitCalcException

/**
 * カレンダーの定義の誤り。[where] に場所（`yearly:2` や `weekly` など）が入る（無ければ null）。
 * kind は INVALID。実行役の取り決めでは `!INVALID@yearly:2` と書く。
 */
class HikariKitCalendarException internal constructor(
    message: String,
    errorCode: String?,
    /** 誤りの場所（名前か 名前:何番目）。無ければ null（空文字と区別する） */
    override val where: String?,
) : HikariKitCalcException(HikariKitDateException.Kind.INVALID, message, errorCode)
