package com.mileagetechno.hikarikit.datescalc

import com.mileagetechno.hikarikit.date.HikariKitDateException

/**
 * 日付の拡充（dates_calc・dates_text・dates_calendar・koyomi）の例外。
 * 日付モジュールの [HikariKitDateException] の子で、`kind` が RANGE・INVALID・PARSE を表す。
 * 拡充の各モジュールは、日付モジュールを直接使わず、この例外を通して使う。
 */
open class HikariKitCalcException(kind: HikariKitDateException.Kind, message: String, errorCode: String? = null) :
    HikariKitDateException(kind, message, errorCode)
