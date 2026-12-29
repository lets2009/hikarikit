package com.mileagetechno.hikarikit.date

import com.mileagetechno.hikarikit.ComErrorDetail
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.temporal.TemporalAdjusters

/**
 * 日本の祝日・休日。
 *
 * 対応範囲 1955-01-01〜2099-12-31。1955 年から内閣府の公表済みの年までは
 * 内閣府「国民の祝日」CSV と全日照合済み。それより先は現行法と春分・秋分の近似式による予測。
 * 春分・秋分の近似式は浮動小数点を使わず、100 万分の 1 を単位にした整数で計算する。
 *
 * 名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。
 */
object Holidays {

    const val MIN_YEAR = 1955
    const val MAX_YEAR = 2099

    private val FURIKAE_START = LocalDate.of(1973, 4, 12)
    private val KOKUMIN_START = LocalDate.of(1985, 12, 27)
    private val LAW_2007 = LocalDate.of(2007, 1, 1)

    /** 祝日・休日の名称。祝日でなければ null。範囲外は [HikariKitDateException]（RANGE） */
    @JvmStatic
    fun nameOf(date: LocalDate): String? {
        try {
            return nameOfImpl(date)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_HOLIDAYS_NAME_OF, arrayOf<Any?>(date))
        }
    }

    private fun nameOfImpl(date: LocalDate): String? {
        checkRange(date)
        val name = national(date)
        if (name != null) {
            return name
        }
        // 振替休日
        if (!date.isBefore(LAW_2007.plusDays(1))) {
            var k = date.minusDays(1)
            while (national(k) != null) {
                if (k.dayOfWeek == DayOfWeek.SUNDAY && !k.isBefore(LAW_2007)) {
                    return "休日"
                }
                k = k.minusDays(1)
            }
        }
        val prev = date.minusDays(1)
        if (!prev.isBefore(FURIKAE_START) && prev.isBefore(LAW_2007) &&
            prev.dayOfWeek == DayOfWeek.SUNDAY && national(prev) != null
        ) {
            return "休日"
        }
        // 国民の休日
        if (!date.isBefore(KOKUMIN_START) && national(prev) != null && national(date.plusDays(1)) != null) {
            if (!date.isBefore(LAW_2007) || date.dayOfWeek != DayOfWeek.SUNDAY) {
                return "休日"
            }
        }
        return null
    }

    /** 祝日・休日なら true。範囲外は [HikariKitDateException]（RANGE） */
    @JvmStatic
    fun isHoliday(date: LocalDate): Boolean = try {
        isHolidayImpl(date)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_HOLIDAYS_IS_HOLIDAY, arrayOf<Any?>(date))
    }

    private fun isHolidayImpl(date: LocalDate): Boolean = nameOf(date) != null

    private fun checkRange(date: LocalDate) {
        if (date.year < MIN_YEAR || date.year > MAX_YEAR) {
            throw HikariKitDateException(
                HikariKitDateException.Kind.RANGE,
                "祝日は $MIN_YEAR〜$MAX_YEAR 年だけ扱えます",
                DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE,
            )
        }
    }

    private fun nthMonday(y: Int, m: Int, n: Int): Int =
        LocalDate.of(y, m, 1).with(TemporalAdjusters.dayOfWeekInMonth(n, DayOfWeek.MONDAY)).dayOfMonth

    /** 春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）。値は 100 万分の 1 の整数で計算 */
    @JvmStatic
    fun vernalEquinox(y: Int): Int =
        if (y <= 1979) {
            (20835700 + 242194 * (y - 1980) - (y - 1983) / 4 * 1000000) / 1000000
        } else {
            (20843100 + 242194 * (y - 1980) - (y - 1980) / 4 * 1000000) / 1000000
        }

    /** 秋分日 */
    @JvmStatic
    fun autumnalEquinox(y: Int): Int =
        if (y <= 1979) {
            (23258800 + 242194 * (y - 1980) - (y - 1983) / 4 * 1000000) / 1000000
        } else {
            (23248800 + 242194 * (y - 1980) - (y - 1980) / 4 * 1000000) / 1000000
        }

    /** 国民の祝日（振替休日・国民の休日を除く）。範囲外の年は null */
    private fun national(date: LocalDate): String? {
        val y = date.year
        if (y < MIN_YEAR || y > MAX_YEAR) {
            return null
        }
        val d = date.dayOfMonth
        when (date.monthValue) {
            1 -> {
                if (d == 1) return "元日"
                if (if (y <= 1999) d == 15 else d == nthMonday(y, 1, 2)) return "成人の日"
            }
            2 -> {
                if (d == 11 && y >= 1967) return "建国記念の日"
                if (d == 23 && y >= 2020) return "天皇誕生日"
                if (y == 1989 && d == 24) return "大喪の礼"
            }
            3 -> if (d == vernalEquinox(y)) return "春分の日"
            4 -> {
                if (d == 29) return if (y <= 1988) "天皇誕生日" else if (y <= 2006) "みどりの日" else "昭和の日"
                if (y == 1959 && d == 10) return "結婚の儀"
            }
            5 -> {
                if (d == 3) return "憲法記念日"
                if (d == 4 && y >= 2007) return "みどりの日"
                if (d == 5) return "こどもの日"
                if (y == 2019 && d == 1) return "休日（祝日扱い）"
            }
            6 -> if (y == 1993 && d == 9) return "結婚の儀"
            7 -> {
                if (y == 2020) return if (d == 23) "海の日" else if (d == 24) "スポーツの日" else null
                if (y == 2021) return if (d == 22) "海の日" else if (d == 23) "スポーツの日" else null
                if (y in 1996..2002 && d == 20) return "海の日"
                if (y >= 2003 && d == nthMonday(y, 7, 3)) return "海の日"
            }
            8 -> {
                if (y == 2020) return if (d == 10) "山の日" else null
                if (y == 2021) return if (d == 8) "山の日" else null
                if (y >= 2016 && d == 11) return "山の日"
            }
            9 -> {
                if (d == autumnalEquinox(y)) return "秋分の日"
                if (y in 1966..2002 && d == 15) return "敬老の日"
                if (y >= 2003 && d == nthMonday(y, 9, 3)) return "敬老の日"
            }
            10 -> {
                if (y == 2020 || y == 2021) return null // 五輪の年は 7 月へ移動
                if (y in 1966..1999 && d == 10) return "体育の日"
                if (y >= 2000 && d == nthMonday(y, 10, 2)) {
                    return if (y <= 2018) "体育の日" else if (y == 2019) "体育の日（スポーツの日）" else "スポーツの日"
                }
                if (y == 2019 && d == 22) return "休日（祝日扱い）"
            }
            11 -> {
                if (d == 3) return "文化の日"
                if (d == 23) return "勤労感謝の日"
                if (y == 1990 && d == 12) return "即位礼正殿の儀"
            }
            else -> if (d == 23 && y in 1989..2018) return "天皇誕生日" // 12 月
        }
        return null
    }
}
