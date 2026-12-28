package com.mileagetechno.hikarikit.datescalc

import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.date.DateErrorCodes
import com.mileagetechno.hikarikit.date.HikariKitDateException.Kind
import com.mileagetechno.hikarikit.date.Holidays
import java.time.LocalDate

/**
 * 日付の拡充（dates_calc・dates_text・dates_calendar・koyomi）の共通の部品。内部用で、公開 API ではない
 * （ほかのパッケージから使うために public にしてある）。
 *
 * 日付は 0001-01-01 を 1 とする通日（整数）で計算する（先発グレゴリオ暦。浮動小数点・時刻・地域設定には頼らない）。
 * 公開の関数は [LocalDate] で受け渡し、境目（[ordOf]・[dateOf]）だけで通日と変換する。
 */
object DateCore {
    /** 一覧の要素・営業日を探す日数の上限 */
    const val LIST_LIMIT = 3700

    /** 祝日の範囲（年） */
    const val HOL_MIN = 1955
    const val HOL_MAX = 2099

    /** 和暦の範囲（年） */
    const val WAREKI_MIN_YEAR = 1873
    const val WAREKI_MAX_YEAR = 2099
    const val MIN_ORD = 1

    /** 9999-12-31 */
    const val MAX_ORD = 3652059
    private val CUM = intArrayOf(0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334)

    // ---- エラー
    @JvmStatic
    fun rangeError(message: String = "日付が範囲外です"): HikariKitCalcException =
        HikariKitCalcException(Kind.RANGE, message, DateErrorCodes.DATE_OUT_OF_RANGE)

    @JvmStatic
    fun rangeError(message: String, code: String): HikariKitCalcException = HikariKitCalcException(Kind.RANGE, message, code)

    @JvmStatic
    fun invalid(message: String = "不正な値です"): HikariKitCalcException = HikariKitCalcException(Kind.INVALID, message)

    @JvmStatic
    fun invalid(message: String, code: String): HikariKitCalcException = HikariKitCalcException(Kind.INVALID, message, code)

    @JvmStatic
    fun parseError(message: String = "読み取れません"): HikariKitCalcException = HikariKitCalcException(Kind.PARSE, message)

    @JvmStatic
    fun parseError(message: String, code: String): HikariKitCalcException = HikariKitCalcException(Kind.PARSE, message, code)

    // ---- 暦
    @JvmStatic
    fun isLeap(y: Long): Boolean = java.time.Year.isLeap(y)

    @JvmStatic
    fun dim(y: Long, m: Int): Int {
        if (m == 2) return if (isLeap(y)) 29 else 28
        return if (m == 4 || m == 6 || m == 9 || m == 11) 30 else 31
    }

    @JvmStatic
    fun dim(y: Int, m: Int): Int = dim(y.toLong(), m)

    /** 年月日 → 通日（0001-01-01 = 1）。年が大きくてもあふれないよう Long で返す。 */
    @JvmStatic
    fun toOrdL(y: Long, m: Int, d: Int): Long {
        val y1 = y - 1
        return y1 * 365 + Math.floorDiv(y1, 4L) - Math.floorDiv(y1, 100L) + Math.floorDiv(y1, 400L) + CUM[m - 1] +
            (if (m > 2 && isLeap(y)) 1 else 0) + d
    }

    @JvmStatic
    fun toOrd(y: Int, m: Int, d: Int): Int = toOrdL(y.toLong(), m, d).toInt()

    /** 通日 → (年, 月, 日) の配列 */
    @JvmStatic
    fun fromOrd(n: Int): IntArray {
        val n0 = n - 1
        val q400 = Math.floorDiv(n0, 146097)
        var r = Math.floorMod(n0, 146097)
        val q100 = minOf(r / 36524, 3)
        r -= q100 * 36524
        val q4 = r / 1461
        r %= 1461
        val q1 = minOf(r / 365, 3)
        r -= q1 * 365
        val y = q400 * 400 + q100 * 100 + q4 * 4 + q1 + 1
        var m = 1
        while (r >= dim(y, m)) {
            r -= dim(y, m)
            m++
        }
        return intArrayOf(y, m, r + 1)
    }

    /** ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜 */
    @JvmStatic
    fun isoWd(n: Int): Int = Math.floorMod(n - 1, 7) + 1

    /** 通日が 0001-01-01〜9999-12-31 の中か確かめる（外なら RANGE） */
    @JvmStatic
    fun chk(n: Long): Int {
        if (n < MIN_ORD || n > MAX_ORD) throw rangeError()
        return n.toInt()
    }

    /** [LocalDate] → 通日（0001〜9999 年の外は RANGE） */
    @JvmStatic
    fun ordOf(d: LocalDate): Int {
        val y = d.year
        if (y < 1 || y > 9999) throw rangeError()
        return toOrd(y, d.monthValue, d.dayOfMonth)
    }

    /** 通日 → [LocalDate]（範囲外は RANGE） */
    @JvmStatic
    fun dateOf(n: Long): LocalDate {
        val v = fromOrd(chk(n))
        return LocalDate.of(v[0], v[1], v[2])
    }

    /** 0 埋めの整数（ロケールに左右されない） */
    @JvmStatic
    fun zpad(v: Long, w: Int): String {
        val s = v.toString()
        return if (s.length >= w) s else "0".repeat(w - s.length) + s
    }

    @JvmStatic
    fun fmtDate(n: Int): String {
        val v = fromOrd(n)
        return zpad(v[0].toLong(), 4) + "-" + zpad(v[1].toLong(), 2) + "-" + zpad(v[2].toLong(), 2)
    }

    /** 半角の 0〜9 だけの 1 文字以上の並びか */
    @JvmStatic
    fun isDig(s: String): Boolean {
        if (s.isEmpty()) return false
        for (c in s) if (c < '0' || c > '9') return false
        return true
    }

    /** 半角の数字だけの文字列を Int にする（10 桁以上は Int.MAX_VALUE にそろえる。桁数の検査に使う） */
    @JvmStatic
    fun digVal(s: String): Int = if (s.length > 9) Int.MAX_VALUE else s.toInt()

    /** `YYYY-MM-DD`（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID。 */
    @JvmStatic
    fun parseIso(s: String): Int {
        if (s.length != 10 || s[4] != '-' || s[7] != '-' || !isDig(s.substring(0, 4)) || !isDig(s.substring(5, 7)) ||
            !isDig(s.substring(8))
        ) {
            throw invalid("YYYY-MM-DD の形ではありません", DatesCalcErrorCodes.DATE_FORMAT)
        }
        val y = digVal(s.substring(0, 4))
        val m = digVal(s.substring(5, 7))
        val d = digVal(s.substring(8))
        if (y < 1 || m < 1 || m > 12 || d < 1 || d > dim(y, m)) throw invalid("存在しない日付です", ComErrorCodes.NO_SUCH_DATE)
        return toOrd(y, m, d)
    }

    /** `YYYY-MM` → (年, 月)。形の誤り・月が 1〜12 以外は INVALID、0000 年は RANGE。 */
    @JvmStatic
    fun parseYm(s: String): IntArray {
        if (s.length != 7 || s[4] != '-' || !isDig(s.substring(0, 4)) || !isDig(s.substring(5))) {
            throw invalid("YYYY-MM の形ではありません", DatesCalcErrorCodes.YEAR_MONTH_FORMAT)
        }
        val y = digVal(s.substring(0, 4))
        val m = digVal(s.substring(5))
        if (m < 1 || m > 12) throw invalid("月は 1〜12 です", DatesCalcErrorCodes.BAD_MONTH)
        if (y < 1) throw rangeError()
        return intArrayOf(y, m)
    }

    @JvmStatic
    fun fmtYm(y: Int, m: Int): String = zpad(y.toLong(), 4) + "-" + zpad(m.toLong(), 2)

    /** 年月に k か月を足す → (年, 月)（1〜9999 年の外は RANGE） */
    @JvmStatic
    fun ymAdd(y: Int, m: Int, k: Long): IntArray {
        val t = y.toLong() * 12 + (m - 1) + k
        val y2 = Math.floorDiv(t, 12L)
        val m2 = Math.floorMod(t, 12L).toInt() + 1
        if (y2 < 1 || y2 > 9999) throw rangeError()
        return intArrayOf(y2.toInt(), m2)
    }

    @JvmStatic
    fun needYear(y: Long) {
        if (y < 1 || y > 9999) throw rangeError("年は 1〜9999 です", DateErrorCodes.YEAR_OUT_OF_RANGE)
    }

    @JvmStatic
    fun needMonth(m: Int) {
        if (m < 1 || m > 12) throw invalid("月は 1〜12 です", DatesCalcErrorCodes.BAD_MONTH)
    }

    // ---- 曜日の名前
    const val WD_KANJI = "月火水木金土日"
    val WD_EN3 = arrayOf("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")
    val WD_EN = arrayOf("Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday")

    // ---- 元号
    /** 元号の 1 行（名前・略記の英字・1 文字・初日・末日。末日の無い令和は 0）。 */
    class EraRow(val name: String, val abbr: String, val one: String, val first: Int, val last: Int) {
        fun hasLast(): Boolean = last != 0
    }

    @JvmField
    val ERAS: Array<EraRow> = arrayOf(
        EraRow("明治", "M", "明", toOrd(1868, 1, 25), toOrd(1912, 7, 29)),
        EraRow("大正", "T", "大", toOrd(1912, 7, 30), toOrd(1926, 12, 24)),
        EraRow("昭和", "S", "昭", toOrd(1926, 12, 25), toOrd(1989, 1, 7)),
        EraRow("平成", "H", "平", toOrd(1989, 1, 8), toOrd(2019, 4, 30)),
        EraRow("令和", "R", "令", toOrd(2019, 5, 1), 0),
    )

    @JvmField
    val WAREKI_MIN_ORD: Int = toOrd(WAREKI_MIN_YEAR, 1, 1)

    @JvmField
    val WAREKI_MAX_ORD: Int = toOrd(WAREKI_MAX_YEAR, 12, 31)

    /** 通日の元号の行（1873-01-01〜2099-12-31 の外は RANGE） */
    @JvmStatic
    fun eraOfOrd(n: Int): EraRow {
        if (n < WAREKI_MIN_ORD || n > WAREKI_MAX_ORD) throw rangeError("和暦は 1873-01-01〜2099-12-31 だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE)
        // WAREKI_MIN_ORD（最初の元号の初日）以後と確かめたので、どれにも当たらなければ最初の元号
        for (i in ERAS.size - 1 downTo 1) if (n >= ERAS[i].first) return ERAS[i]
        return ERAS[0]
    }

    /** 元号の年（元年は 1） */
    @JvmStatic
    fun eraYear(n: Int, e: EraRow): Int = fromOrd(n)[0] - fromOrd(e.first)[0] + 1

    // ---- 祝日（既存の日付モジュールの表。範囲外は RANGE）
    private val holCache = HashMap<Int, String>()

    /** 祝日の名前。祝日でなければ null。1955〜2099 年の外は RANGE。 */
    @JvmStatic
    fun holidayName(n: Int): String? {
        synchronized(holCache) {
            val c = holCache[n]
            if (c != null) return if (c.isEmpty()) null else c
        }
        val v = fromOrd(n)
        if (v[0] < HOL_MIN || v[0] > HOL_MAX) throw rangeError("祝日は 1955〜2099 年だけです", DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE)
        val name = Holidays.nameOf(LocalDate.of(v[0], v[1], v[2]))
        synchronized(holCache) {
            if (holCache.size > 20000) holCache.clear()
            holCache[n] = name ?: ""
        }
        return name
    }
}
