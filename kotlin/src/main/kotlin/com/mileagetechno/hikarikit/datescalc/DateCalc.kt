package com.mileagetechno.hikarikit.datescalc

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.date.DateErrorCodes
import com.mileagetechno.hikarikit.date.HikariKitDateException
import com.mileagetechno.hikarikit.datescalc.DateCore.LIST_LIMIT
import com.mileagetechno.hikarikit.datescalc.DateCore.WAREKI_MAX_YEAR
import com.mileagetechno.hikarikit.datescalc.DateCore.WAREKI_MIN_YEAR
import com.mileagetechno.hikarikit.datescalc.DateCore.dateOf
import com.mileagetechno.hikarikit.datescalc.DateCore.dim
import com.mileagetechno.hikarikit.datescalc.DateCore.fromOrd
import com.mileagetechno.hikarikit.datescalc.DateCore.invalid
import com.mileagetechno.hikarikit.datescalc.DateCore.isDig
import com.mileagetechno.hikarikit.datescalc.DateCore.isLeap
import com.mileagetechno.hikarikit.datescalc.DateCore.isoWd
import com.mileagetechno.hikarikit.datescalc.DateCore.needMonth
import com.mileagetechno.hikarikit.datescalc.DateCore.needYear
import com.mileagetechno.hikarikit.datescalc.DateCore.ordOf
import com.mileagetechno.hikarikit.datescalc.DateCore.parseError
import com.mileagetechno.hikarikit.datescalc.DateCore.rangeError
import com.mileagetechno.hikarikit.datescalc.DateCore.toOrd
import com.mileagetechno.hikarikit.datescalc.DateCore.ymAdd
import java.time.LocalDate

/**
 * 日付の計算：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
 * 関数 id は `dates.calc.*`・`dates.wareki.era_*`・`dates.ages.school_grade`。
 *
 * 日付は [LocalDate] で受け渡す。範囲は 0001-01-01〜9999-12-31（外は RANGE）。
 * 列挙の番号（曜日の番号・月末の扱いなど）の誤りは INVALID。誤りはすべて [HikariKitDateException]（kind で種類が分かる）。
 * 仕様は docs/dates-ext.md。
 */
object DateCalc {
    /** 曜日の番号の付け方: 1=月 … 7=日 */
    const val WEEKDAY_ISO = 0

    /** 曜日の番号の付け方: 0=日 … 6=土 */
    const val WEEKDAY_SUN0 = 1

    /** 曜日の名前: 月 */
    const val NAME_SHORT = 0

    /** 曜日の名前: 月曜日 */
    const val NAME_LONG = 1

    /** 曜日の名前: Mon */
    const val NAME_EN3 = 2

    /** 曜日の名前: Monday */
    const val NAME_EN = 3

    /** 月末の扱い: 丸める（1/31+1か月→2/28） */
    const val END_CLAMP = 0

    /** 月末の扱い: あふれる（1/31+1か月→3/3） */
    const val END_OVERFLOW = 1

    /** 月末の扱い: 月末を保つ（2/28+1か月→3/31） */
    const val END_KEEP = 2

    /** 2/29 の扱い: 2/28 */
    const val LEAP_FEB28 = 0

    /** 2/29 の扱い: 3/1 */
    const val LEAP_MAR1 = 1

    /** 週の始まり: 月曜 */
    const val WEEK_MON = 0

    /** 週の始まり: 日曜 */
    const val WEEK_SUN = 1

    private const val STEMS = "甲乙丙丁戊己庚辛壬癸"
    private const val BRANCHES = "子丑寅卯辰巳午未申酉戌亥"

    // ---------------------------------------------------------------- 内部
    /** 通日に月を足す（mode 0 丸める・1 あふれる・2 月末を保つ） */
    internal fun addMonthsOrd(n: Int, k: Long, mode: Int): Long {
        if (mode < 0 || mode > 2) throw invalid("月末の扱いは 0・1・2 です", ComErrorCodes.BAD_ENUM)
        val v = fromOrd(n)
        val ym = ymAdd(v[0], v[1], k)
        val dm = dim(ym[0], ym[1])
        if (mode == 1 && v[2] > dm) return toOrd(ym[0], ym[1], dm).toLong() + (v[2] - dm)
        if (mode == 2 && v[2] == dim(v[0], v[1])) return toOrd(ym[0], ym[1], dm).toLong()
        return toOrd(ym[0], ym[1], minOf(v[2], dm)).toLong()
    }

    private fun diffMonthsOrd(a: Int, b: Int): Int {
        if (b < a) return -diffMonthsOrd(b, a)
        val f = fromOrd(a)
        val t = fromOrd(b)
        val m0 = (t[0] * 12 + t[1]) - (f[0] * 12 + f[1])
        return if (addMonthsOrd(a, m0.toLong(), 0) <= b) m0 else m0 - 1
    }

    private fun weekOffset(n: Int, start: Int): Int {
        if (start == 0) return isoWd(n) - 1
        if (start == 1) return isoWd(n) % 7
        throw invalid("週の始まりは 0（月曜）か 1（日曜）です", ComErrorCodes.BAD_ENUM)
    }

    private fun needStart(sm: Int) {
        if (sm < 1 || sm > 12) throw invalid("年度の始まりの月は 1〜12 です", DatesCalcErrorCodes.BAD_FISCAL_START_MONTH)
    }

    /** (年, 月, 年度の最初の月から何か月目か（0〜11）) */
    private fun fiscalK(n: Int, sm: Int): IntArray {
        val v = fromOrd(n)
        return intArrayOf(v[0], v[1], Math.floorMod(v[1] - sm, 12))
    }

    private fun eraByName(tok: String): DateCore.EraRow? {
        for (e in DateCore.ERAS) {
            if (tok == e.name || tok == e.one) return e
            if (tok.length == 1 && tok[0].code < 128) {
                val c = tok[0].uppercaseChar()
                if (c in 'A'..'Z' && c.toString() == e.abbr) return e
            }
        }
        return null
    }

    // ---------------------------------------------------------------- 曜日
    /** 曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土。 */
    @JvmStatic
    @JvmOverloads
    fun weekday(date: LocalDate, style: Int = 0): Int {
        try {
            return weekdayImpl(date, style)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_WEEKDAY, arrayOf<Any?>(date, style))
        }
    }

    private fun weekdayImpl(date: LocalDate, style: Int): Int {
        val w = isoWd(ordOf(date))
        if (style == 0) return w
        if (style == 1) return w % 7
        throw invalid("style は 0 か 1 です", ComErrorCodes.BAD_ENUM)
    }

    /** 曜日の名前。style 0 `月`・1 `月曜日`・2 `Mon`・3 `Monday`。 */
    @JvmStatic
    @JvmOverloads
    fun weekdayName(date: LocalDate, style: Int = 0): String {
        try {
            return weekdayNameImpl(date, style)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_WEEKDAY_NAME, arrayOf<Any?>(date, style))
        }
    }

    private fun weekdayNameImpl(date: LocalDate, style: Int): String {
        val w = isoWd(ordOf(date)) - 1
        return when (style) {
            0 -> DateCore.WD_KANJI.substring(w, w + 1)
            1 -> DateCore.WD_KANJI.substring(w, w + 1) + "曜日"
            2 -> DateCore.WD_EN3[w]
            3 -> DateCore.WD_EN[w]
            else -> throw invalid("style は 0〜3 です", ComErrorCodes.BAD_ENUM)
        }
    }

    /** 土曜か日曜か。 */
    @JvmStatic
    fun isWeekend(date: LocalDate): Boolean = try {
        isWeekendImpl(date)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_IS_WEEKEND, arrayOf<Any?>(date))
    }

    private fun isWeekendImpl(date: LocalDate): Boolean = isoWd(ordOf(date)) >= 6

    /** その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める。 */
    @JvmStatic
    @JvmOverloads
    fun nextWeekday(date: LocalDate, weekday: Int, include: Boolean = false): LocalDate {
        try {
            return nextWeekdayImpl(date, weekday, include)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_NEXT_WEEKDAY, arrayOf<Any?>(date, weekday, include))
        }
    }

    private fun nextWeekdayImpl(date: LocalDate, weekday: Int, include: Boolean): LocalDate {
        val n = ordOf(date)
        if (weekday < 1 || weekday > 7) throw invalid("曜日は 1〜7 です", ComErrorCodes.BAD_ENUM)
        var delta = Math.floorMod(weekday - isoWd(n), 7)
        if (delta == 0 && !include) delta = 7
        return dateOf(n.toLong() + delta)
    }

    /** その日より前の最初の ○曜日。 */
    @JvmStatic
    @JvmOverloads
    fun prevWeekday(date: LocalDate, weekday: Int, include: Boolean = false): LocalDate {
        try {
            return prevWeekdayImpl(date, weekday, include)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_PREV_WEEKDAY, arrayOf<Any?>(date, weekday, include))
        }
    }

    private fun prevWeekdayImpl(date: LocalDate, weekday: Int, include: Boolean): LocalDate {
        val n = ordOf(date)
        if (weekday < 1 || weekday > 7) throw invalid("曜日は 1〜7 です", ComErrorCodes.BAD_ENUM)
        var delta = Math.floorMod(isoWd(n) - weekday, 7)
        if (delta == 0 && !include) delta = 7
        return dateOf(n.toLong() - delta)
    }

    /** 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID。 */
    @JvmStatic
    fun nthWeekday(year: Int, month: Int, n: Int, weekday: Int): LocalDate {
        try {
            return nthWeekdayImpl(year, month, n, weekday)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_NTH_WEEKDAY, arrayOf<Any?>(year, month, n, weekday))
        }
    }

    private fun nthWeekdayImpl(year: Int, month: Int, n: Int, weekday: Int): LocalDate {
        needMonth(month)
        if (weekday < 1 || weekday > 7 || n == 0 || n > 5 || n < -5) throw invalid("n か曜日が範囲外です", DatesCalcErrorCodes.BAD_NTH_OR_WEEKDAY)
        needYear(year.toLong())
        val first = toOrd(year, month, 1)
        val dm = dim(year, month)
        val day = if (n > 0) {
            1 + Math.floorMod(weekday - isoWd(first), 7) + 7 * (n - 1)
        } else {
            dm - Math.floorMod(isoWd(first + dm - 1) - weekday, 7) - 7 * (-n - 1)
        }
        if (day < 1 || day > dm) throw invalid("その月に該当の日がありません", DatesCalcErrorCodes.NO_SUCH_WEEKDAY_IN_MONTH)
        return dateOf((first + day - 1).toLong())
    }

    // ---------------------------------------------------------------- 足し引き
    /** n 日後（負なら前）。 */
    @JvmStatic
    fun addDays(date: LocalDate, n: Int): LocalDate = try {
        addDaysImpl(date, n)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ADD_DAYS, arrayOf<Any?>(date, n))
    }

    private fun addDaysImpl(date: LocalDate, n: Int): LocalDate = dateOf(ordOf(date).toLong() + n)

    /** n 週間後。 */
    @JvmStatic
    fun addWeeks(date: LocalDate, n: Int): LocalDate = try {
        addWeeksImpl(date, n)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ADD_WEEKS, arrayOf<Any?>(date, n))
    }

    private fun addWeeksImpl(date: LocalDate, n: Int): LocalDate = dateOf(ordOf(date).toLong() + 7L * n)

    /** n か月後（endMode: 0 丸める・1 あふれる・2 月末を保つ）。 */
    @JvmStatic
    @JvmOverloads
    fun addMonths(date: LocalDate, n: Int, endMode: Int = END_CLAMP): LocalDate = try {
        addMonthsImpl(date, n, endMode)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ADD_MONTHS, arrayOf<Any?>(date, n, endMode))
    }

    private fun addMonthsImpl(date: LocalDate, n: Int, endMode: Int): LocalDate = dateOf(addMonthsOrd(ordOf(date), n.toLong(), endMode))

    /** 年を足す。2/29 だけ leapMode（0: 2/28、1: 3/1）で扱う。 */
    @JvmStatic
    @JvmOverloads
    fun addYears(date: LocalDate, n: Int, leapMode: Int = LEAP_FEB28): LocalDate {
        try {
            return addYearsImpl(date, n, leapMode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ADD_YEARS, arrayOf<Any?>(date, n, leapMode))
        }
    }

    private fun addYearsImpl(date: LocalDate, n: Int, leapMode: Int): LocalDate {
        if (leapMode != 0 && leapMode != 1) throw invalid("leap_mode は 0 か 1 です", ComErrorCodes.BAD_ENUM)
        val v = fromOrd(ordOf(date))
        val y2 = v[0].toLong() + n
        needYear(y2)
        val y = y2.toInt()
        if (v[1] == 2 && v[2] == 29 && !isLeap(y2)) {
            return dateOf((if (leapMode == 0) toOrd(y, 2, 28) else toOrd(y, 3, 1)).toLong())
        }
        return dateOf(toOrd(y, v[1], v[2]).toLong())
    }

    /** 年・月・日を順に足す（年と月は月に直して endMode で足し、そのあと日を足す）。 */
    @JvmStatic
    @JvmOverloads
    fun addYmd(date: LocalDate, years: Int, months: Int, days: Int, endMode: Int = END_CLAMP): LocalDate {
        try {
            return addYmdImpl(date, years, months, days, endMode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ADD_YMD, arrayOf<Any?>(date, years, months, days, endMode))
        }
    }

    private fun addYmdImpl(date: LocalDate, years: Int, months: Int, days: Int, endMode: Int): LocalDate {
        val r = addMonthsOrd(ordOf(date), years.toLong() * 12 + months, endMode)
        return dateOf(r + days)
    }

    // ---------------------------------------------------------------- 差
    /** 日数の差（to - from）。 */
    @JvmStatic
    fun diffDays(from: LocalDate, to: LocalDate): Int {
        try {
            return diffDaysImpl(from, to)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DIFF_DAYS, arrayOf<Any?>(from, to))
        }
    }

    private fun diffDaysImpl(from: LocalDate, to: LocalDate): Int {
        val b = ordOf(to)
        val a = ordOf(from)
        return b - a
    }

    /** 週数の差（0 の方へ切り捨て）。 */
    @JvmStatic
    fun diffWeeks(from: LocalDate, to: LocalDate): Int {
        try {
            return diffWeeksImpl(from, to)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DIFF_WEEKS, arrayOf<Any?>(from, to))
        }
    }

    private fun diffWeeksImpl(from: LocalDate, to: LocalDate): Int {
        val b = ordOf(to)
        val a = ordOf(from)
        return (b - a) / 7
    }

    /** 満の月数（addMonths(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）。 */
    @JvmStatic
    fun diffMonths(from: LocalDate, to: LocalDate): Int {
        try {
            return diffMonthsImpl(from, to)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DIFF_MONTHS, arrayOf<Any?>(from, to))
        }
    }

    private fun diffMonthsImpl(from: LocalDate, to: LocalDate): Int {
        val b = ordOf(to)
        val a = ordOf(from)
        return diffMonthsOrd(a, b)
    }

    /** 満の年数（満の月数を 12 で 0 の方へ切り捨て）。 */
    @JvmStatic
    fun diffYears(from: LocalDate, to: LocalDate): Int {
        try {
            return diffYearsImpl(from, to)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DIFF_YEARS, arrayOf<Any?>(from, to))
        }
    }

    private fun diffYearsImpl(from: LocalDate, to: LocalDate): Int {
        val b = ordOf(to)
        val a = ordOf(from)
        return diffMonthsOrd(a, b) / 12
    }

    /** (年, 月, 日) の差。to が from より前なら INVALID。 */
    @JvmStatic
    fun diffYmd(from: LocalDate, to: LocalDate): List<Int> {
        try {
            return diffYmdImpl(from, to)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DIFF_YMD, arrayOf<Any?>(from, to))
        }
    }

    private fun diffYmdImpl(from: LocalDate, to: LocalDate): List<Int> {
        val a = ordOf(from)
        val b = ordOf(to)
        if (b < a) throw invalid("終了日が開始日より前です", DatesCalcErrorCodes.END_BEFORE_START)
        val m = diffMonthsOrd(a, b)
        val base = addMonthsOrd(a, m.toLong(), 0)
        return listOf(m / 12, m % 12, (b - base).toInt())
    }

    // ---------------------------------------------------------------- 月・年
    /** 月の 1 日。 */
    @JvmStatic
    fun firstOfMonth(date: LocalDate): LocalDate {
        try {
            return firstOfMonthImpl(date)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_FIRST_OF_MONTH, arrayOf<Any?>(date))
        }
    }

    private fun firstOfMonthImpl(date: LocalDate): LocalDate {
        val v = fromOrd(ordOf(date))
        return dateOf(toOrd(v[0], v[1], 1).toLong())
    }

    /** 月末日。 */
    @JvmStatic
    fun endOfMonth(date: LocalDate): LocalDate {
        try {
            return endOfMonthImpl(date)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_END_OF_MONTH, arrayOf<Any?>(date))
        }
    }

    private fun endOfMonthImpl(date: LocalDate): LocalDate {
        val v = fromOrd(ordOf(date))
        return dateOf(toOrd(v[0], v[1], dim(v[0], v[1])).toLong())
    }

    /** 月の日数。 */
    @JvmStatic
    fun daysInMonth(year: Int, month: Int): Int {
        try {
            return daysInMonthImpl(year, month)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DAYS_IN_MONTH, arrayOf<Any?>(year, month))
        }
    }

    private fun daysInMonthImpl(year: Int, month: Int): Int {
        needMonth(month)
        needYear(year.toLong())
        return dim(year, month)
    }

    /** うるう年か。 */
    @JvmStatic
    fun isLeapYear(year: Int): Boolean {
        try {
            return isLeapYearImpl(year)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_IS_LEAP_YEAR, arrayOf<Any?>(year))
        }
    }

    private fun isLeapYearImpl(year: Int): Boolean {
        needYear(year.toLong())
        return isLeap(year.toLong())
    }

    /** 年の何日目か（1〜366）。 */
    @JvmStatic
    fun dayOfYear(date: LocalDate): Int {
        try {
            return dayOfYearImpl(date)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DAY_OF_YEAR, arrayOf<Any?>(date))
        }
    }

    private fun dayOfYearImpl(date: LocalDate): Int {
        val n = ordOf(date)
        val y = fromOrd(n)[0]
        return n - toOrd(y, 1, 1) + 1
    }

    /** 年月（YYYY-MM）に n か月を足す。 */
    @JvmStatic
    fun addYearMonth(ym: String, n: Int): String {
        try {
            return addYearMonthImpl(ym, n)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ADD_YEAR_MONTH, arrayOf<Any?>(ym, n))
        }
    }

    private fun addYearMonthImpl(ym: String, n: Int): String {
        val v = DateCore.parseYm(ym)
        val r = ymAdd(v[0], v[1], n.toLong())
        return DateCore.fmtYm(r[0], r[1])
    }

    /** 年月（YYYY-MM）の月数の差（to - from）。 */
    @JvmStatic
    fun diffYearMonth(fromYm: String, toYm: String): Int {
        try {
            return diffYearMonthImpl(fromYm, toYm)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DIFF_YEAR_MONTH, arrayOf<Any?>(fromYm, toYm))
        }
    }

    private fun diffYearMonthImpl(fromYm: String, toYm: String): Int {
        val f = DateCore.parseYm(fromYm)
        val t = DateCore.parseYm(toYm)
        return (t[0] * 12 + t[1]) - (f[0] * 12 + f[1])
    }

    /** 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE。 */
    @JvmStatic
    fun listYearMonths(fromYm: String, toYm: String): List<String> {
        try {
            return listYearMonthsImpl(fromYm, toYm)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_LIST_YEAR_MONTHS, arrayOf<Any?>(fromYm, toYm))
        }
    }

    private fun listYearMonthsImpl(fromYm: String, toYm: String): List<String> {
        val f = DateCore.parseYm(fromYm)
        val t = DateCore.parseYm(toYm)
        val cnt = (t[0] * 12 + t[1]) - (f[0] * 12 + f[1]) + 1
        if (cnt <= 0) return emptyList()
        if (cnt > LIST_LIMIT) throw rangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.LIST_TOO_LONG)
        val out = ArrayList<String>()
        for (i in 0 until cnt) {
            val r = ymAdd(f[0], f[1], i.toLong())
            out.add(DateCore.fmtYm(r[0], r[1]))
        }
        return out
    }

    // ---------------------------------------------------------------- 週
    /** 週の最初の日（start 0 月曜始まり・1 日曜始まり）。 */
    @JvmStatic
    @JvmOverloads
    fun weekStart(date: LocalDate, start: Int = WEEK_MON): LocalDate {
        try {
            return weekStartImpl(date, start)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_WEEK_START, arrayOf<Any?>(date, start))
        }
    }

    private fun weekStartImpl(date: LocalDate, start: Int): LocalDate {
        val n = ordOf(date)
        return dateOf(n.toLong() - weekOffset(n, start))
    }

    /** 週の最後の日。 */
    @JvmStatic
    @JvmOverloads
    fun weekEnd(date: LocalDate, start: Int = WEEK_MON): LocalDate {
        try {
            return weekEndImpl(date, start)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_WEEK_END, arrayOf<Any?>(date, start))
        }
    }

    private fun weekEndImpl(date: LocalDate, start: Int): LocalDate {
        val n = ordOf(date)
        return dateOf(n.toLong() - weekOffset(n, start) + 6)
    }

    /** ISO 週番号（1〜53）。 */
    @JvmStatic
    fun isoWeek(date: LocalDate): Int {
        try {
            return isoWeekImpl(date)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ISO_WEEK, arrayOf<Any?>(date))
        }
    }

    private fun isoWeekImpl(date: LocalDate): Int {
        val n = ordOf(date)
        val th = n - isoWd(n) + 4 // その週の木曜日
        val y = fromOrd(th)[0]
        return (th - toOrd(y, 1, 1)) / 7 + 1
    }

    /** ISO 週番号の年。 */
    @JvmStatic
    fun isoWeekYear(date: LocalDate): Int {
        try {
            return isoWeekYearImpl(date)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ISO_WEEK_YEAR, arrayOf<Any?>(date))
        }
    }

    private fun isoWeekYearImpl(date: LocalDate): Int {
        val n = ordOf(date)
        val th = n - isoWd(n) + 4
        return fromOrd(th)[0]
    }

    /** 1 日を含む週を第 1 週として、何週目か。 */
    @JvmStatic
    @JvmOverloads
    fun weekOfMonth(date: LocalDate, start: Int = WEEK_MON): Int {
        try {
            return weekOfMonthImpl(date, start)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_WEEK_OF_MONTH, arrayOf<Any?>(date, start))
        }
    }

    private fun weekOfMonthImpl(date: LocalDate, start: Int): Int {
        val v = fromOrd(ordOf(date))
        val off = weekOffset(toOrd(v[0], v[1], 1), start)
        return (off + v[2] - 1) / 7 + 1
    }

    // ---------------------------------------------------------------- 年度・期
    /** 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）。 */
    @JvmStatic
    @JvmOverloads
    fun fiscalYear(date: LocalDate, startMonth: Int = 4): Int {
        try {
            return fiscalYearImpl(date, startMonth)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_FISCAL_YEAR, arrayOf<Any?>(date, startMonth))
        }
    }

    private fun fiscalYearImpl(date: LocalDate, startMonth: Int): Int {
        needStart(startMonth)
        val v = fromOrd(ordOf(date))
        return if (v[1] >= startMonth) v[0] else v[0] - 1
    }

    /** 年度の最初の日。 */
    @JvmStatic
    @JvmOverloads
    fun fiscalYearStart(fiscalYear: Int, startMonth: Int = 4): LocalDate {
        try {
            return fiscalYearStartImpl(fiscalYear, startMonth)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_FISCAL_YEAR_START, arrayOf<Any?>(fiscalYear, startMonth))
        }
    }

    private fun fiscalYearStartImpl(fiscalYear: Int, startMonth: Int): LocalDate {
        needStart(startMonth)
        needYear(fiscalYear.toLong())
        return dateOf(toOrd(fiscalYear, startMonth, 1).toLong())
    }

    /** 年度の最後の日。 */
    @JvmStatic
    @JvmOverloads
    fun fiscalYearEnd(fiscalYear: Int, startMonth: Int = 4): LocalDate {
        try {
            return fiscalYearEndImpl(fiscalYear, startMonth)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_FISCAL_YEAR_END, arrayOf<Any?>(fiscalYear, startMonth))
        }
    }

    private fun fiscalYearEndImpl(fiscalYear: Int, startMonth: Int): LocalDate {
        needStart(startMonth)
        needYear(fiscalYear.toLong())
        if (startMonth == 1) return dateOf(toOrd(fiscalYear, 12, 31).toLong())
        needYear(fiscalYear.toLong() + 1)
        return dateOf(toOrd(fiscalYear + 1, startMonth, 1).toLong() - 1)
    }

    /** 年度の四半期（1〜4）。 */
    @JvmStatic
    @JvmOverloads
    fun fiscalQuarter(date: LocalDate, startMonth: Int = 4): Int {
        try {
            return fiscalQuarterImpl(date, startMonth)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_FISCAL_QUARTER, arrayOf<Any?>(date, startMonth))
        }
    }

    private fun fiscalQuarterImpl(date: LocalDate, startMonth: Int): Int {
        needStart(startMonth)
        return fiscalK(ordOf(date), startMonth)[2] / 3 + 1
    }

    /** 四半期の最初の日。 */
    @JvmStatic
    @JvmOverloads
    fun quarterStart(date: LocalDate, startMonth: Int = 4): LocalDate {
        try {
            return quarterStartImpl(date, startMonth)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_QUARTER_START, arrayOf<Any?>(date, startMonth))
        }
    }

    private fun quarterStartImpl(date: LocalDate, startMonth: Int): LocalDate {
        needStart(startMonth)
        val k = fiscalK(ordOf(date), startMonth)
        val r = ymAdd(k[0], k[1], -(k[2] % 3).toLong())
        return dateOf(toOrd(r[0], r[1], 1).toLong())
    }

    /** 四半期の最後の日。 */
    @JvmStatic
    @JvmOverloads
    fun quarterEnd(date: LocalDate, startMonth: Int = 4): LocalDate {
        try {
            return quarterEndImpl(date, startMonth)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_QUARTER_END, arrayOf<Any?>(date, startMonth))
        }
    }

    private fun quarterEndImpl(date: LocalDate, startMonth: Int): LocalDate {
        needStart(startMonth)
        val k = fiscalK(ordOf(date), startMonth)
        val r = ymAdd(k[0], k[1], (3 - (k[2] % 3)).toLong()) // 次の四半期の最初の月
        return dateOf(toOrd(r[0], r[1], 1).toLong() - 1)
    }

    /** 1 上期・2 下期。 */
    @JvmStatic
    @JvmOverloads
    fun fiscalHalf(date: LocalDate, startMonth: Int = 4): Int {
        try {
            return fiscalHalfImpl(date, startMonth)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_FISCAL_HALF, arrayOf<Any?>(date, startMonth))
        }
    }

    private fun fiscalHalfImpl(date: LocalDate, startMonth: Int): Int {
        needStart(startMonth)
        return if (fiscalK(ordOf(date), startMonth)[2] < 6) 1 else 2
    }

    // ---------------------------------------------------------------- 期間
    /** 2 つの期間（両端を含む）が重なるか。始めが終わりより後なら INVALID。 */
    @JvmStatic
    fun overlaps(aFrom: LocalDate, aTo: LocalDate, bFrom: LocalDate, bTo: LocalDate): Boolean {
        try {
            return overlapsImpl(aFrom, aTo, bFrom, bTo)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_OVERLAPS, arrayOf<Any?>(aFrom, aTo, bFrom, bTo))
        }
    }

    private fun overlapsImpl(aFrom: LocalDate, aTo: LocalDate, bFrom: LocalDate, bTo: LocalDate): Boolean {
        val af = ordOf(aFrom)
        val at = ordOf(aTo)
        val bf = ordOf(bFrom)
        val bt = ordOf(bTo)
        if (af > at || bf > bt) throw invalid("期間の始めが終わりより後です", DatesCalcErrorCodes.PERIOD_REVERSED)
        return maxOf(af, bf) <= minOf(at, bt)
    }

    /** 2 つの期間が重なる日数。 */
    @JvmStatic
    fun overlapDays(aFrom: LocalDate, aTo: LocalDate, bFrom: LocalDate, bTo: LocalDate): Int {
        try {
            return overlapDaysImpl(aFrom, aTo, bFrom, bTo)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_OVERLAP_DAYS, arrayOf<Any?>(aFrom, aTo, bFrom, bTo))
        }
    }

    private fun overlapDaysImpl(aFrom: LocalDate, aTo: LocalDate, bFrom: LocalDate, bTo: LocalDate): Int {
        val af = ordOf(aFrom)
        val at = ordOf(aTo)
        val bf = ordOf(bFrom)
        val bt = ordOf(bTo)
        if (af > at || bf > bt) throw invalid("期間の始めが終わりより後です", DatesCalcErrorCodes.PERIOD_REVERSED)
        return maxOf(0, minOf(at, bt) - maxOf(af, bf) + 1)
    }

    /** 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると RANGE。 */
    @JvmStatic
    @JvmOverloads
    fun listDays(from: LocalDate, to: LocalDate, weekdays: Int = 127): List<LocalDate> {
        try {
            return listDaysImpl(from, to, weekdays)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_LIST_DAYS, arrayOf<Any?>(from, to, weekdays))
        }
    }

    private fun listDaysImpl(from: LocalDate, to: LocalDate, weekdays: Int): List<LocalDate> {
        val f = ordOf(from)
        val t = ordOf(to)
        if (weekdays < 1 || weekdays > 127) throw invalid("weekdays は 1〜127 です", DatesCalcErrorCodes.BAD_WEEKDAY_MASK)
        val out = ArrayList<LocalDate>()
        for (n in f..t) {
            if ((weekdays and (1 shl (isoWd(n) - 1))) != 0) {
                out.add(dateOf(n.toLong()))
                if (out.size > LIST_LIMIT) throw rangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.LIST_TOO_LONG)
            }
        }
        return out
    }

    /** `YYYY-MM-DD`（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら true。 */
    @JvmStatic
    fun isValidDate(text: String): Boolean = try {
        DateCore.parseIso(text)
        true
    } catch (e: HikariKitDateException) {
        false
    }

    // ---------------------------------------------------------------- 暦の周辺
    /** 元号（令和 など）。1873-01-01〜2099-12-31 の外は RANGE。 */
    @JvmStatic
    fun eraOf(date: LocalDate): String = try {
        eraOfImpl(date)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_ERA_OF, arrayOf<Any?>(date))
    }

    private fun eraOfImpl(date: LocalDate): String = DateCore.eraOfOrd(ordOf(date)).name

    /** 元号の年（元年は 1）。 */
    @JvmStatic
    fun eraYear(date: LocalDate): Int {
        try {
            return eraYearImpl(date)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_ERA_YEAR, arrayOf<Any?>(date))
        }
    }

    private fun eraYearImpl(date: LocalDate): Int {
        val n = ordOf(date)
        return DateCore.eraYear(n, DateCore.eraOfOrd(n))
    }

    /** 元号の表 `[[元号, 略記, 初日, 末日], ...]`（末日の無い令和は空文字）。 */
    @JvmStatic
    fun eras(): List<List<String>> =
        DateCore.ERAS.map { e -> listOf(e.name, e.abbr, DateCore.fmtDate(e.first), if (e.hasLast()) DateCore.fmtDate(e.last) else "") }

    /** 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE。 */
    @JvmStatic
    fun toSeireki(era: String, year: Int): Int {
        try {
            return toSeirekiImpl(era, year)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_TO_SEIREKI, arrayOf<Any?>(era, year))
        }
    }

    private fun toSeirekiImpl(era: String, year: Int): Int {
        val e = eraByName(era)
        if (e == null || year < 1) throw invalid("元号か年が不正です", DatesCalcErrorCodes.BAD_ERA_NAME_OR_YEAR)
        val gy = fromOrd(e.first)[0].toLong() + year - 1
        if (e.hasLast() && gy > fromOrd(e.last)[0]) throw invalid("その元号にない年です", DatesCalcErrorCodes.NO_SUCH_ERA_YEAR)
        if (gy < WAREKI_MIN_YEAR || gy > WAREKI_MAX_YEAR) throw rangeError("和暦は 1873〜2099 年だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE)
        return gy.toInt()
    }

    /** 元号の切り替わりのルール: 法律どおり、改元の日に切り替える */
    const val ERA_RULE_LAW = 0

    /** 元号の切り替わりのルール: 年度（4 月 1 日始まり）で切り替える */
    const val ERA_RULE_FISCAL = 1

    /** 半角数字 width けたを確かめ、(元号の番号, 年) を返す（元号の番号は ERAS の並び順 + 1）。 */
    private fun splitCode(text: String, width: Int): IntArray {
        if (text.length != width || !isDig(text)) throw parseError("半角数字 " + width + " けたで書いてください", DatesCalcErrorCodes.CODE_DIGITS)
        val g = text.substring(0, 1).toInt()
        val yy = text.substring(1, 3).toInt()
        if (g < 1 || g > 5 || yy < 1) throw invalid("元号の番号（1〜5）か年が不正です", DatesCalcErrorCodes.BAD_ERA_NUMBER_OR_YEAR)
        return intArrayOf(g, yy)
    }

    private fun needRule(rule: Int): Int {
        if (rule != 0 && rule != 1) throw invalid("rule は 0（法律どおり）か 1（年度で切り替え）です", ComErrorCodes.BAD_ENUM)
        return rule
    }

    /** 改元の日 start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）。 */
    private fun fiscalFirstYear(start: Int): Int {
        val v = fromOrd(start)
        return if (v[1] < 4 || (v[1] == 4 && v[2] <= 1)) v[0] else v[0] + 1
    }

    /** 元号 g の、ルールでの (最初の年, 最後の年)。最後が無ければ 0。 */
    private fun eraYears(g: Int, rule: Int): IntArray {
        val e = DateCore.ERAS[g - 1]
        if (rule == 0) return intArrayOf(fromOrd(e.first)[0], if (e.hasLast()) fromOrd(e.last)[0] else 0)
        return intArrayOf(fiscalFirstYear(e.first), if (g == DateCore.ERAS.size) 0 else fiscalFirstYear(DateCore.ERAS[g].first))
    }

    private fun codeYear(g: Int, yy: Int, rule: Int): Int {
        val fl = eraYears(g, rule)
        val gy = fromOrd(DateCore.ERAS[g - 1].first)[0] + yy - 1
        if (gy < fl[0] || (fl[1] != 0 && gy > fl[1])) throw invalid("その元号にない年です", DatesCalcErrorCodes.NO_SUCH_ERA_YEAR)
        if (gy < WAREKI_MIN_YEAR || gy > WAREKI_MAX_YEAR) throw rangeError("和暦は 1873〜2099 年だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE)
        return gy
    }

    /** 通日 n の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は RANGE。 */
    private fun eraIndex(n: Int, rule: Int): Int {
        DateCore.eraOfOrd(n) // 範囲の確かめ
        var k = n
        if (rule == 1) {
            val v = fromOrd(n)
            k = toOrd(if (v[1] >= 4) v[0] else v[0] - 1, 4, 1) // 年度の初日
        }
        var g = 1
        for (i in DateCore.ERAS.indices) if (k >= DateCore.ERAS[i].first) g = i + 1
        return g
    }

    /** (元号の番号, 元号の年) */
    private fun eraIndexYear(n: Int, rule: Int): IntArray {
        val g = eraIndex(n, rule)
        return intArrayOf(g, fromOrd(n)[0] - fromOrd(DateCore.ERAS[g - 1].first)[0] + 1)
    }

    /**
     * 元号の番号つきの年 `GYY`（例 `"504"` = 令和 4 年）から西暦の年。
     * 元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。rule は 0 法律どおり・1 年度で切り替え
     * （1 では平成 32 年がある・令和元年は無い）。半角数字 3 けた以外は PARSE、番号が 1〜5 の外・
     * 年が 00・その元号に無い年・rule が 0/1 以外は INVALID、1873〜2099 年の外は RANGE。
     */
    @JvmStatic
    @JvmOverloads
    fun yearFromCode(text: String, rule: Int = ERA_RULE_LAW): Int {
        try {
            return yearFromCodeImpl(text, rule)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_YEAR_FROM_CODE, arrayOf<Any?>(text, rule))
        }
    }

    private fun yearFromCodeImpl(text: String, rule: Int): Int {
        val gy = splitCode(text, 3)
        return codeYear(gy[0], gy[1], needRule(rule))
    }

    /**
     * 元号の番号つきの日付 `GYYMMDD`（例 `"5040401"` = 令和 4 年 4 月 1 日）を日付にする。
     * 年までは yearFromCode と同じ決まり。存在しない日や、そのルールでその元号にならない日
     * （rule 0 の `"4310501"` = 平成 31 年 5 月 1 日 など）は INVALID。
     */
    @JvmStatic
    @JvmOverloads
    fun fromCode(text: String, rule: Int = ERA_RULE_LAW): LocalDate {
        try {
            return fromCodeImpl(text, rule)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_FROM_CODE, arrayOf<Any?>(text, rule))
        }
    }

    private fun fromCodeImpl(text: String, rule: Int): LocalDate {
        val gy = splitCode(text, 7)
        val r = needRule(rule)
        val y = codeYear(gy[0], gy[1], r)
        val m = text.substring(3, 5).toInt()
        val d = text.substring(5, 7).toInt()
        if (m < 1 || m > 12 || d < 1 || d > dim(y, m)) throw invalid("存在しない日です", ComErrorCodes.NO_SUCH_DATE)
        val n = toOrd(y, m, d)
        if (eraIndex(n, r) != gy[0]) throw invalid("その元号の期間にない日です", DateErrorCodes.OUTSIDE_ERA)
        return dateOf(n.toLong())
    }

    /** 日付を元号の番号つきの 7 けた `GYYMMDD` にする（例 2022-04-01 → `"5040401"`）。1873-01-01〜2099-12-31 の外は RANGE。 */
    @JvmStatic
    @JvmOverloads
    fun toCode(date: LocalDate, rule: Int = ERA_RULE_LAW): String {
        try {
            return toCodeImpl(date, rule)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_TO_CODE, arrayOf<Any?>(date, rule))
        }
    }

    private fun toCodeImpl(date: LocalDate, rule: Int): String {
        val n = ordOf(date)
        DateCore.eraOfOrd(n) // 1873〜2099 年の外は RANGE（rule より先）
        val r = needRule(rule)
        val gy = eraIndexYear(n, r)
        val v = fromOrd(n)
        return gy[0].toString() + DateCore.zpad(gy[1].toLong(), 2) + DateCore.zpad(v[1].toLong(), 2) + DateCore.zpad(v[2].toLong(), 2)
    }

    /** 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。決まりは fromCode と同じ。 */
    @JvmStatic
    @JvmOverloads
    fun codeToYmd(text: String, rule: Int = ERA_RULE_LAW): String {
        try {
            return codeToYmdImpl(text, rule)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_CODE_TO_YMD, arrayOf<Any?>(text, rule))
        }
    }

    private fun codeToYmdImpl(text: String, rule: Int): String {
        val v = fromOrd(ordOf(fromCode(text, rule)))
        return DateCore.zpad(v[0].toLong(), 4) + DateCore.zpad(v[1].toLong(), 2) + DateCore.zpad(v[2].toLong(), 2)
    }

    /**
     * 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
     * 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
     */
    @JvmStatic
    @JvmOverloads
    fun ymdToCode(text: String, rule: Int = ERA_RULE_LAW): String {
        try {
            return ymdToCodeImpl(text, rule)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_YMD_TO_CODE, arrayOf<Any?>(text, rule))
        }
    }

    private fun ymdToCodeImpl(text: String, rule: Int): String {
        if (text.length != 8 || !isDig(text)) throw parseError("半角数字 8 けたで書いてください", DatesCalcErrorCodes.CODE_DIGITS)
        val y = text.substring(0, 4).toInt()
        val m = text.substring(4, 6).toInt()
        val d = text.substring(6, 8).toInt()
        if (y < 1 || m < 1 || m > 12 || d < 1 || d > dim(y, m)) throw invalid("存在しない日です", ComErrorCodes.NO_SUCH_DATE)
        return toCode(dateOf(toOrd(y, m, d).toLong()), rule)
    }

    /**
     * 元号の切り替わりのルールを選んで和暦の文字列にする。style は dates.wareki.format と同じ
     * （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。rule 0 は dates.wareki.format と同じ答え。
     * rule 1 では 2020-01-15 が 平成32年1月15日、令和は 2 年 4 月 1 日から。style・rule の範囲外は INVALID。
     */
    @JvmStatic
    fun formatWithRule(date: LocalDate, style: Int, rule: Int): String {
        try {
            return formatWithRuleImpl(date, style, rule)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_FORMAT_WITH_RULE, arrayOf<Any?>(date, style, rule))
        }
    }

    private fun formatWithRuleImpl(date: LocalDate, style: Int, rule: Int): String {
        val n = ordOf(date)
        DateCore.eraOfOrd(n) // 1873〜2099 年の外は RANGE（style・rule より先）
        if (style < 0 || style > 3) throw invalid("style は 0〜3 です", ComErrorCodes.BAD_ENUM)
        val r = needRule(rule)
        val gy = eraIndexYear(n, r)
        val v = fromOrd(n)
        val e = DateCore.ERAS[gy[0] - 1]
        val ey = gy[1]
        return when (style) {
            0 -> e.name + (if (ey == 1) "元" else ey.toString()) + "年" + v[1] + "月" + v[2] + "日"
            1 -> e.name + ey + "年" + v[1] + "月" + v[2] + "日"
            2 -> e.abbr + ey + "." + v[1] + "." + v[2]
            else -> e.abbr + DateCore.zpad(ey.toLong(), 2) + "." + DateCore.zpad(v[1].toLong(), 2) + "." + DateCore.zpad(v[2].toLong(), 2)
        }
    }

    /** 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）。 */
    @JvmStatic
    fun etoOfYear(year: Int): String {
        try {
            return etoOfYearImpl(year)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ETO_OF_YEAR, arrayOf<Any?>(year))
        }
    }

    private fun etoOfYearImpl(year: Int): String {
        needYear(year.toLong())
        val i = Math.floorMod(year - 4, 60) // 4 年が甲子
        return STEMS.substring(i % 10, i % 10 + 1) + BRANCHES.substring(i % 12, i % 12 + 1)
    }

    /** 日の干支（60 日の周期。2000-01-01 は戊午）。 */
    @JvmStatic
    fun etoOfDay(date: LocalDate): String {
        try {
            return etoOfDayImpl(date)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ETO_OF_DAY, arrayOf<Any?>(date))
        }
    }

    private fun etoOfDayImpl(date: LocalDate): String {
        val n = ordOf(date)
        val i = (n + 1721425 + 49) % 60 // 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
        return STEMS.substring(i % 10, i % 10 + 1) + BRANCHES.substring(i % 12, i % 12 + 1)
    }

    /** 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）。 */
    @JvmStatic
    fun schoolGrade(birth: LocalDate, on: LocalDate): Int {
        try {
            return schoolGradeImpl(birth, on)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_AGES_SCHOOL_GRADE, arrayOf<Any?>(birth, on))
        }
    }

    private fun schoolGradeImpl(birth: LocalDate, on: LocalDate): Int {
        val b = ordOf(birth)
        val o = ordOf(on)
        if (o < b) throw invalid("基準日が生年月日より前です", DateErrorCodes.BASE_BEFORE_BIRTH)
        val bv = fromOrd(b)
        val ov = fromOrd(o)
        val schoolYear = if (ov[1] >= 4) ov[0] else ov[0] - 1
        val entry = if (bv[1] * 100 + bv[2] <= 401) bv[0] + 6 else bv[0] + 7
        val g = schoolYear - entry + 1
        if (g < 1) return 0
        return if (g > 12) 13 else g
    }
}
