package com.mileagetechno.hikarikit.date

import com.mileagetechno.hikarikit.ComErrorDetail
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.YearMonth
import java.time.temporal.ChronoUnit

/**
 * 営業日のカレンダー。変更できない（スレッド安全）。
 *
 * ```
 * val cal = BusinessCalendar.STANDARD                          // 土日祝休み
 * val company = BusinessCalendar.GOVERNMENT                    // ＋年末年始
 *     .withClosedDays(listOf(LocalDate.of(2026, 8, 13)))       // ＋会社の休み
 * val d = cal.addBusinessDays(LocalDate.of(2026, 12, 25), 3)
 * ```
 */
class BusinessCalendar private constructor(
    /** OFF_* の組み合わせ */
    val flags: Int,
    private val closedDays: Set<LocalDate>,
) {

    /** 会社独自の休み（創立記念日・夏季休業など）を足したカレンダーを返す */
    fun withClosedDays(days: Collection<LocalDate>): BusinessCalendar =
        BusinessCalendar(flags, closedDays + days)

    /** 営業日なら true。祝日を見る設定で範囲外の年は [HikariKitDateException]（RANGE） */
    fun isBusinessDay(date: LocalDate): Boolean {
        try {
            return isBusinessDayImpl(date)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY, arrayOf<Any?>(date))
        }
    }

    private fun isBusinessDayImpl(date: LocalDate): Boolean {
        val w = date.dayOfWeek
        val m = date.monthValue
        val d = date.dayOfMonth
        if ((flags and OFF_SAT) != 0 && w == DayOfWeek.SATURDAY) return false
        if ((flags and OFF_SUN) != 0 && w == DayOfWeek.SUNDAY) return false
        if ((flags and OFF_YEAREND) != 0 && ((m == 12 && d >= 29) || (m == 1 && d <= 3))) return false
        if ((flags and OFF_BANK) != 0 && ((m == 12 && d == 31) || (m == 1 && d <= 3))) return false
        if ((flags and OFF_HOLIDAY) != 0 && Holidays.isHoliday(date)) return false
        return date !in closedDays
    }

    private fun step(from: LocalDate, step: Int): LocalDate {
        var d = from
        for (i in 0 until MAX_CONSECUTIVE_OFF) {
            d = d.plusDays(step.toLong())
            if (d.year < 1 || d.year > 9999) {
                throw HikariKitDateException(HikariKitDateException.Kind.RANGE, "日付が範囲外になりました", DateErrorCodes.DATE_OUT_OF_RANGE)
            }
            if (isBusinessDay(d)) {
                return d
            }
        }
        throw HikariKitDateException(HikariKitDateException.Kind.INVALID, "営業日が見つかりません（休みが続きすぎます）", DateErrorCodes.NO_BUSINESS_DAY)
    }

    /** n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ） */
    fun addBusinessDays(date: LocalDate, n: Int): LocalDate {
        try {
            return addBusinessDaysImpl(date, n)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS, arrayOf<Any?>(date, n))
        }
    }

    private fun addBusinessDaysImpl(date: LocalDate, n: Int): LocalDate {
        val s = if (n >= 0) 1 else -1
        var d = date
        val cnt = Math.abs(n.toLong())
        var i = 0L
        while (i < cnt) {
            d = step(d, s)
            i++
        }
        return d
    }

    /** 休みの日を営業日に寄せる。営業日ならそのまま */
    fun adjust(date: LocalDate, mode: Adjust): LocalDate {
        try {
            return adjustImpl(date, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_BUSINESS_CALENDAR_ADJUST, arrayOf<Any?>(date, mode.ordinal))
        }
    }

    private fun adjustImpl(date: LocalDate, mode: Adjust): LocalDate {
        if (mode == Adjust.NONE || isBusinessDay(date)) {
            return date
        }
        return when (mode) {
            Adjust.FOLLOWING -> step(date, 1)
            Adjust.PRECEDING -> step(date, -1)
            Adjust.MODIFIED_FOLLOWING -> {
                val f = step(date, 1)
                if (f.monthValue == date.monthValue) f else step(date, -1)
            }
            else -> { // MODIFIED_PRECEDING（NONE は上で返した）
                val p = step(date, -1)
                if (p.monthValue == date.monthValue) p else step(date, 1)
            }
        }
    }

    /** from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ） */
    fun countBusinessDays(from: LocalDate, to: LocalDate): Long {
        try {
            return countBusinessDaysImpl(from, to)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS, arrayOf<Any?>(from, to))
        }
    }

    private fun countBusinessDaysImpl(from: LocalDate, to: LocalDate): Long {
        var a = from
        var b = to
        var sign = 1
        if (a.isAfter(b)) {
            val t = a
            a = b
            b = t
            sign = -1
        }
        var c = 0L
        val days = ChronoUnit.DAYS.between(a, b)
        var d = a
        var i = 0L
        while (i <= days) {
            if (isBusinessDay(d)) {
                c++
            }
            i++
            d = d.plusDays(1)
        }
        return c * sign
    }

    /**
     * 締め日・支払日の計算（例: 20日締め翌月10日払い）。
     *
     * @param date 取引日（納品日・請求日など）
     * @param closingDay 締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
     * @param monthsAfter 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）
     * @param payDay 支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
     * @param mode 支払日が休みのときの寄せ方
     */
    fun paymentDate(date: LocalDate, closingDay: Int, monthsAfter: Int, payDay: Int, mode: Adjust): LocalDate {
        try {
            return paymentDateImpl(date, closingDay, monthsAfter, payDay, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_BUSINESS_CALENDAR_PAYMENT_DATE, arrayOf<Any?>(date, closingDay, monthsAfter, payDay, mode.ordinal))
        }
    }

    private fun paymentDateImpl(date: LocalDate, closingDay: Int, monthsAfter: Int, payDay: Int, mode: Adjust): LocalDate {
        if (closingDay < 0 || (closingDay > 31 && closingDay != 99) || payDay < 0 || (payDay > 31 && payDay != 99) || monthsAfter < 0 || monthsAfter > 120) {
            throw HikariKitDateException(HikariKitDateException.Kind.INVALID, "締め日・支払日の指定が不正です", DateErrorCodes.BAD_PAYMENT_TERMS)
        }
        var ym = YearMonth.from(date)
        val close = if (closingDay == 0 || closingDay > ym.lengthOfMonth()) ym.lengthOfMonth() else closingDay
        if (date.dayOfMonth > close) {
            ym = ym.plusMonths(1)
        }
        ym = ym.plusMonths(monthsAfter.toLong())
        if (ym.year > 9999) {
            throw HikariKitDateException(HikariKitDateException.Kind.RANGE, "日付が範囲外になりました", DateErrorCodes.DATE_OUT_OF_RANGE)
        }
        val pd = if (payDay == 0 || payDay > ym.lengthOfMonth()) ym.lengthOfMonth() else payDay
        return adjust(ym.atDay(pd), mode)
    }

    /**
     * その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
     * n=0 や、その月の営業日の数を超える n は [HikariKitDateException]（INVALID）。
     */
    fun nthBusinessDayOfMonth(year: Int, month: Int, n: Int): LocalDate {
        try {
            return nthBusinessDayOfMonthImpl(year, month, n)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH, arrayOf<Any?>(year, month, n))
        }
    }

    private fun nthBusinessDayOfMonthImpl(year: Int, month: Int, n: Int): LocalDate {
        if (n == 0 || month < 1 || month > 12) {
            throw HikariKitDateException(HikariKitDateException.Kind.INVALID, "n または月が不正です", DateErrorCodes.BAD_NTH_OR_MONTH)
        }
        if (year < 1 || year > 9999) {
            throw HikariKitDateException(HikariKitDateException.Kind.RANGE, "年が範囲外です（1〜9999）", DateErrorCodes.YEAR_OUT_OF_RANGE)
        }
        val ym = YearMonth.of(year, month)
        var count = 0
        val target = Math.abs(n)
        for (i in 1..ym.lengthOfMonth()) {
            val d = ym.atDay(if (n > 0) i else ym.lengthOfMonth() + 1 - i)
            if (isBusinessDay(d)) {
                count++
                if (count == target) {
                    return d
                }
            }
        }
        throw HikariKitDateException(
            HikariKitDateException.Kind.INVALID,
            "${year}年${month}月の営業日は $count 日しかありません",
            DateErrorCodes.NOT_ENOUGH_BUSINESS_DAYS,
        )
    }

    /** その月の最初の営業日 */
    fun firstBusinessDayOfMonth(year: Int, month: Int): LocalDate = nthBusinessDayOfMonth(year, month, 1)

    /** その月の最後の営業日（月末の営業日） */
    fun lastBusinessDayOfMonth(year: Int, month: Int): LocalDate = nthBusinessDayOfMonth(year, month, -1)

    companion object {
        /** 土曜 */
        const val OFF_SAT = 0x01

        /** 日曜 */
        const val OFF_SUN = 0x02

        /** 祝日・休日 */
        const val OFF_HOLIDAY = 0x04

        /** 12/29〜1/3（官公庁・多くの会社） */
        const val OFF_YEAREND = 0x08

        /** 12/31〜1/3（銀行） */
        const val OFF_BANK = 0x10

        /** 休みが続きすぎる設定で止まらないための上限 */
        private const val MAX_CONSECUTIVE_OFF = 366

        /** OFF_* の組み合わせから作る */
        @JvmStatic
        fun of(flags: Int): BusinessCalendar = BusinessCalendar(flags, emptySet())

        /** 土日祝休み */
        @JvmField
        val STANDARD: BusinessCalendar = of(OFF_SAT or OFF_SUN or OFF_HOLIDAY)

        /** 土日祝と 12/29〜1/3 が休み */
        @JvmField
        val GOVERNMENT: BusinessCalendar = of(OFF_SAT or OFF_SUN or OFF_HOLIDAY or OFF_YEAREND)

        /** 土日祝と 12/31〜1/3 が休み（銀行） */
        @JvmField
        val BANK: BusinessCalendar = of(OFF_SAT or OFF_SUN or OFF_HOLIDAY or OFF_BANK)
    }
}
