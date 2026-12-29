package com.mileagetechno.hikarikit.datescalendar

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.date.DateErrorCodes
import com.mileagetechno.hikarikit.datescalc.DateCore.HOL_MAX
import com.mileagetechno.hikarikit.datescalc.DateCore.HOL_MIN
import com.mileagetechno.hikarikit.datescalc.DateCore.LIST_LIMIT
import com.mileagetechno.hikarikit.datescalc.DateCore.fmtDate
import com.mileagetechno.hikarikit.datescalc.DateCore.fromOrd
import com.mileagetechno.hikarikit.datescalc.DateCore.holidayName
import com.mileagetechno.hikarikit.datescalc.DateCore.ordOf
import com.mileagetechno.hikarikit.datescalc.DateCore.rangeError
import com.mileagetechno.hikarikit.datescalc.DateCore.toOrd
import com.mileagetechno.hikarikit.datescalc.DatesCalcErrorCodes
import java.time.LocalDate

/** 祝日の一覧（関数 id `dates.holidays.list_year` ほか）。1955〜2099 年だけ（外は RANGE）。 */
object HolidayList {
    private fun rows(a: Int, b: Int): List<List<String>> {
        val rows = ArrayList<List<String>>()
        for (n in a..b) {
            val h = holidayName(n)
            if (h != null) {
                rows.add(listOf(fmtDate(n), h))
                if (rows.size > LIST_LIMIT) throw rangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.LIST_TOO_LONG)
            }
        }
        return rows
    }

    /** その年の祝日の表 `[[YYYY-MM-DD, 名前], ...]`（振替休日・国民の休日を含む）。 */
    @JvmStatic
    fun listYear(year: Int): List<List<String>> {
        try {
            return listYearImpl(year)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_HOLIDAYS_LIST_YEAR, arrayOf<Any?>(year))
        }
    }

    private fun listYearImpl(year: Int): List<List<String>> {
        if (year < HOL_MIN || year > HOL_MAX) throw rangeError("祝日は 1955〜2099 年だけです", DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE)
        return rows(toOrd(year, 1, 1), toOrd(year, 12, 31))
    }

    /** 期間（両端を含む）の祝日の表。両端とも 1955〜2099 年の中。 */
    @JvmStatic
    fun listRange(from: LocalDate, to: LocalDate): List<List<String>> {
        try {
            return listRangeImpl(from, to)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_HOLIDAYS_LIST_RANGE, arrayOf<Any?>(from, to))
        }
    }

    private fun listRangeImpl(from: LocalDate, to: LocalDate): List<List<String>> {
        val a = ordOf(from)
        val b = ordOf(to)
        for (n in intArrayOf(a, b)) {
            val y = fromOrd(n)[0]
            if (y < HOL_MIN || y > HOL_MAX) throw rangeError("祝日は 1955〜2099 年だけです", DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE)
        }
        return rows(a, b)
    }

    /** その日より後の最初の祝日（`[YYYY-MM-DD, 名前]`）。2099 年を超えるなら RANGE。 */
    @JvmStatic
    fun nextHoliday(date: LocalDate): List<String> {
        try {
            return nextHolidayImpl(date)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_HOLIDAYS_NEXT_HOLIDAY, arrayOf<Any?>(date))
        }
    }

    private fun nextHolidayImpl(date: LocalDate): List<String> {
        val n = ordOf(date)
        val y = fromOrd(n)[0]
        if (y < HOL_MIN || y > HOL_MAX) throw rangeError("祝日は 1955〜2099 年だけです", DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE)
        val last = toOrd(HOL_MAX, 12, 31)
        for (c in n + 1..last) {
            val h = holidayName(c)
            if (h != null) return listOf(fmtDate(c), h)
        }
        throw rangeError("祝日は 1955〜2099 年だけです", DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE)
    }
}
