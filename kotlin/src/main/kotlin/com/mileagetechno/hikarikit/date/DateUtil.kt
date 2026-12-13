package com.mileagetechno.hikarikit.date

/** 内部用 */
internal object DateUtil {
    fun isLeapYear(y: Int): Boolean = java.time.Year.isLeap(y.toLong())

    fun daysInMonth(y: Int, m: Int): Int = when (m) {
        2 -> if (isLeapYear(y)) 29 else 28
        4, 6, 9, 11 -> 30
        else -> 31
    }
}
