package com.mileagetechno.hikarikit.datescalendar

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.date.DateErrorCodes
import com.mileagetechno.hikarikit.datescalc.DateCore
import com.mileagetechno.hikarikit.datescalc.DateCore.HOL_MAX
import com.mileagetechno.hikarikit.datescalc.DateCore.HOL_MIN
import com.mileagetechno.hikarikit.datescalc.DateCore.LIST_LIMIT
import com.mileagetechno.hikarikit.datescalc.DateCore.MAX_ORD
import com.mileagetechno.hikarikit.datescalc.DateCore.MIN_ORD
import com.mileagetechno.hikarikit.datescalc.DateCore.WD_KANJI
import com.mileagetechno.hikarikit.datescalc.DateCore.chk
import com.mileagetechno.hikarikit.datescalc.DateCore.dateOf
import com.mileagetechno.hikarikit.datescalc.DateCore.digVal
import com.mileagetechno.hikarikit.datescalc.DateCore.dim
import com.mileagetechno.hikarikit.datescalc.DateCore.fmtDate
import com.mileagetechno.hikarikit.datescalc.DateCore.fromOrd
import com.mileagetechno.hikarikit.datescalc.DateCore.holidayName
import com.mileagetechno.hikarikit.datescalc.DateCore.isDig
import com.mileagetechno.hikarikit.datescalc.DateCore.isoWd
import com.mileagetechno.hikarikit.datescalc.DateCore.needMonth
import com.mileagetechno.hikarikit.datescalc.DateCore.needYear
import com.mileagetechno.hikarikit.datescalc.DateCore.ordOf
import com.mileagetechno.hikarikit.datescalc.DateCore.parseIso
import com.mileagetechno.hikarikit.datescalc.DateCore.rangeError
import com.mileagetechno.hikarikit.datescalc.DateCore.toOrd
import com.mileagetechno.hikarikit.datescalc.DateCore.zpad
import com.mileagetechno.hikarikit.datescalc.DatesCalcErrorCodes
import com.mileagetechno.hikarikit.datescalc.HikariKitCalcException
import java.time.LocalDate
import java.util.TreeSet
import java.util.concurrent.ConcurrentHashMap

/**
 * 会社のカレンダー：文字で書いた定義（`base=std;weekly=wed;dates=…`）から営業日を数える・探す・動かす／
 * 営業時間で期限を求める（関数 id `dates.calendar.*`）。最後の引数 `calendar` が定義の文字列。
 *
 * 定義の書き方・誤りの場所つきの INVALID（[HikariKitCalendarException.where]）は 説明書_日付の拡充モジュール.md。
 * 祝日を使う定義（`holiday=jp`・`base` が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。
 * 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
 * 同じ定義を何度も読み直さないよう、読んだ定義は小さな入れ物に取っておく（スレッドから呼んでも安全）。
 */
object CompanyCalendar {
    /** adjust の寄せ方: そのまま */
    const val ADJUST_NONE = 0

    /** adjust の寄せ方: 翌営業日 */
    const val ADJUST_NEXT = 1

    /** adjust の寄せ方: 前営業日 */
    const val ADJUST_PREV = 2

    /** adjust の寄せ方: 翌営業日（月をまたぐなら前営業日） */
    const val ADJUST_NEXT_OR_PREV = 3

    /** adjust の寄せ方: 前営業日（月をまたぐなら翌営業日） */
    const val ADJUST_PREV_OR_NEXT = 4

    private const val WS = " \t\r\n　"
    private val CAL_WD = arrayOf("mon", "tue", "wed", "thu", "fri", "sat", "sun")
    private val CAL_NAMES = arrayOf("base", "weekly", "nth", "yearly", "holiday", "dates", "work")
    private val CAL_BASES = arrayOf("none", "std", "bank", "gov")
    private val NTH_HEADS = arrayOf("1", "2", "3", "4", "5", "-1", "-2", "-3", "-4", "-5")

    // ---------------------------------------------------------------- 定義
    /** 読み込んだカレンダーの定義（読んだあとは変えない） */
    class Cal {
        var base = "none"
        val weekly = BooleanArray(8) // 添字は ISO の曜日
        var nth: Array<IntArray> = emptyArray() // (n, 曜日)
        var yearly: Array<IntArray> = emptyArray() // (月*100+日, 月*100+日)
        var holiday = "none"
        var dates: Array<LongArray> = emptyArray() // (通日, 通日)
        var work: Array<LongArray> = emptyArray()
        var text = ""
        var usesHoliday = false
    }

    private fun invalidAt(where: String?, code: String): HikariKitCalendarException {
        val msg = "カレンダーの定義が不正です" + (if (!where.isNullOrEmpty()) "（$where）" else "")
        return HikariKitCalendarException(msg, code, where)
    }

    /** 場所なしの INVALID（営業時間・日時・列挙の番号の誤りなど。文面は呼ぶ側が決める） */
    private fun invalidAtMsg(message: String, code: String): HikariKitCalendarException = HikariKitCalendarException(message, code, null)

    /** Python の str.split(sep) と同じ（区切りは文字どおり。空の要素も残す） */
    private fun splitLit(s: String, sep: String): List<String> {
        val out = ArrayList<String>()
        var from = 0
        while (true) {
            val i = s.indexOf(sep, from)
            if (i < 0) {
                out.add(s.substring(from))
                return out
            }
            out.add(s.substring(from, i))
            from = i + sep.length
        }
    }

    private fun items(value: String): List<String> = if (value.isEmpty()) emptyList() else splitLit(value, ",")

    /** `MM-DD` → 月*100+日 */
    private fun parseMd(t: String, name: String, idx: Int): Int {
        if (t.length != 5 || t[2] != '-' || !isDig(t.substring(0, 2)) || !isDig(t.substring(3))) throw invalidAt("$name:$idx", DatesCalendarErrorCodes.BAD_YEARLY_ITEM)
        val m = digVal(t.substring(0, 2))
        val d = digVal(t.substring(3))
        if (m < 1 || m > 12 || d < 1 || d > dim(2000, m)) throw invalidAt("$name:$idx", DatesCalendarErrorCodes.BAD_YEARLY_ITEM) // 2/29 は書いてよい（うるう年だけ休み）
        return m * 100 + d
    }

    private fun parseDateItem(t: String, name: String, idx: Int): LongArray {
        val parts = splitLit(t, "..")
        if (parts.size > 2) throw invalidAt("$name:$idx", DatesCalendarErrorCodes.BAD_DATE_ITEM)
        val ab = try {
            val x = parseIso(parts[0]).toLong()
            longArrayOf(x, if (parts.size == 1) x else parseIso(parts[1]).toLong())
        } catch (e: HikariKitCalcException) {
            throw invalidAt("$name:$idx", DatesCalendarErrorCodes.BAD_DATE_ITEM)
        }
        val a = ab[0]
        val b = ab[1]
        if (a > b) throw invalidAt("$name:$idx", DatesCalendarErrorCodes.BAD_DATE_ITEM)
        return longArrayOf(a, b)
    }

    private fun fmtMd(md: Int): String = zpad((md / 100).toLong(), 2) + "-" + zpad((md % 100).toLong(), 2)

    private fun sortedRanges(keys: TreeSet<Long>): Array<LongArray> =
        keys.map { k -> longArrayOf(k shr 22, k and ((1L shl 22) - 1)) }.toTypedArray()

    private fun joinRanges(v: Array<LongArray>): String =
        v.joinToString(",") { r -> if (r[0] != r[1]) fmtDate(r[0].toInt()) + ".." + fmtDate(r[1].toInt()) else fmtDate(r[0].toInt()) }

    /**
     * カレンダーの定義を読む。決め: 空の区切り（末尾の `;` など）は無視。`名前` だけで `=` が無いものは
     * INVALID@名前。値が空の `weekly=` などの並びは「なし」、`base=`・`holiday=` は INVALID@名前。
     */
    private fun parseCalendarUncached(text: String): Cal {
        val cal = Cal()
        val s = text.filter { WS.indexOf(it) < 0 }
        val seen = ArrayList<String>()
        for (seg in splitLit(s, ";")) {
            if (seg.isEmpty()) continue
            val eqAt = seg.indexOf('=')
            val name = if (eqAt < 0) seg else seg.substring(0, eqAt)
            val value = if (eqAt < 0) "" else seg.substring(eqAt + 1)
            if (name !in CAL_NAMES) throw invalidAt(name, DatesCalendarErrorCodes.UNKNOWN_OR_DUPLICATE_NAME)
            if (name in seen) throw invalidAt(name, DatesCalendarErrorCodes.UNKNOWN_OR_DUPLICATE_NAME)
            seen.add(name)
            if (eqAt < 0) throw invalidAt(name, DatesCalendarErrorCodes.MISSING_EQUALS)
            when (name) {
                "base" -> {
                    if (value !in CAL_BASES) throw invalidAt(name, DatesCalendarErrorCodes.BAD_BASE_OR_HOLIDAY)
                    cal.base = value
                }
                "holiday" -> {
                    if (value != "jp" && value != "none") throw invalidAt(name, DatesCalendarErrorCodes.BAD_BASE_OR_HOLIDAY)
                    cal.holiday = value
                }
                "weekly" -> {
                    var i = 0
                    for (t in items(value)) {
                        i++
                        val w = CAL_WD.indexOf(t)
                        if (w < 0) throw invalidAt("weekly:$i", DatesCalendarErrorCodes.BAD_WEEKLY_OR_NTH)
                        cal.weekly[w + 1] = true
                    }
                }
                "nth" -> {
                    val got = TreeSet<Int>() // 曜日*100 + (n+5) の順
                    var i = 0
                    for (t in items(value)) {
                        i++
                        val w = if (t.length >= 3) t.substring(t.length - 3) else t
                        val head = if (t.length >= 3) t.substring(0, t.length - 3) else ""
                        val wi = CAL_WD.indexOf(w)
                        if (wi < 0 || head !in NTH_HEADS) throw invalidAt("nth:$i", DatesCalendarErrorCodes.BAD_WEEKLY_OR_NTH)
                        got.add((wi + 1) * 100 + head.toInt() + 5)
                    }
                    cal.nth = got.map { key -> intArrayOf(key % 100 - 5, key / 100) }.toTypedArray()
                }
                "yearly" -> {
                    val got = TreeSet<Int>() // (始め, 終わり) の順
                    var i = 0
                    for (t in items(value)) {
                        i++
                        val parts = splitLit(t, "..")
                        if (parts.size > 2) throw invalidAt("yearly:$i", DatesCalendarErrorCodes.BAD_YEARLY_ITEM)
                        val a = parseMd(parts[0], "yearly", i)
                        val b = if (parts.size == 1) a else parseMd(parts[1], "yearly", i)
                        got.add(a * 10000 + b)
                    }
                    cal.yearly = got.map { key -> intArrayOf(key / 10000, key % 10000) }.toTypedArray()
                }
                else -> { // dates / work
                    val got = TreeSet<Long>()
                    var i = 0
                    for (t in items(value)) {
                        i++
                        val r = parseDateItem(t, name, i)
                        got.add((r[0] shl 22) or r[1])
                    }
                    if (name == "dates") cal.dates = sortedRanges(got) else cal.work = sortedRanges(got)
                }
            }
        }
        cal.usesHoliday = cal.base != "none" || cal.holiday == "jp"
        // 決まった形
        val parts = ArrayList<String>()
        if ("base" in seen) parts.add("base=" + cal.base)
        val w = (1..7).filter { cal.weekly[it] }.joinToString(",") { CAL_WD[it - 1] }
        if (w.isNotEmpty()) parts.add("weekly=$w")
        if (cal.nth.isNotEmpty()) parts.add("nth=" + cal.nth.joinToString(",") { "${it[0]}${CAL_WD[it[1] - 1]}" })
        if (cal.yearly.isNotEmpty()) {
            parts.add(
                "yearly=" + cal.yearly.joinToString(",") { r -> if (r[0] != r[1]) fmtMd(r[0]) + ".." + fmtMd(r[1]) else fmtMd(r[0]) },
            )
        }
        if ("holiday" in seen) parts.add("holiday=" + cal.holiday)
        if (cal.dates.isNotEmpty()) parts.add("dates=" + joinRanges(cal.dates))
        if (cal.work.isNotEmpty()) parts.add("work=" + joinRanges(cal.work))
        cal.text = parts.joinToString(";")
        return cal
    }

    private val CACHE = ConcurrentHashMap<String, Cal>()

    /** 定義を読む（同じ定義の読み直しを避ける小さな入れ物つき）。 */
    fun parseCalendar(text: String): Cal {
        var cal = CACHE[text]
        if (cal == null) {
            cal = parseCalendarUncached(text)
            if (CACHE.size >= 256) CACHE.clear()
            CACHE[text] = cal
        }
        return cal
    }

    // ---------------------------------------------------------------- 休みの判定
    private fun inRanges(n: Long, rs: Array<LongArray>): Boolean {
        for (r in rs) if (r[0] <= n && n <= r[1]) return true
        return false
    }

    private fun closedReason(cal: Cal, n: Int): String? {
        if (inRanges(n.toLong(), cal.work)) return null // 決め: work に当たれば祝日の範囲も見ずに営業日
        val v = fromOrd(n)
        val y = v[0]
        val m = v[1]
        val d = v[2]
        if (cal.usesHoliday && (y < HOL_MIN || y > HOL_MAX)) throw rangeError("祝日は 1955〜2099 年だけです", DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE)
        val w = isoWd(n)
        if (cal.base != "none") {
            if (w == 6) return "土曜"
            if (w == 7) return "日曜"
        }
        if (cal.usesHoliday) {
            val h = holidayName(n)
            if (h != null) return h
        }
        if (cal.base == "bank" && ((m == 12 && d == 31) || (m == 1 && d <= 3))) return "年末年始"
        if (cal.base == "gov" && ((m == 12 && d >= 29) || (m == 1 && d <= 3))) return "年末年始"
        if (cal.weekly[w]) return "毎週"
        if (cal.nth.isNotEmpty()) {
            val k = (d - 1) / 7 + 1
            val back = (dim(y, m) - d) / 7 + 1
            for (nw in cal.nth) {
                val nn = nw[0]
                if (nw[1] == w && (k == nn || back == -nn)) {
                    val wk = WD_KANJI.substring(w - 1, w)
                    if (nn > 0) return "第$nn${wk}曜"
                    if (nn == -1) return "最終${wk}曜"
                    return "後ろから第${-nn}${wk}曜"
                }
            }
        }
        val md = m * 100 + d
        for (r in cal.yearly) {
            val a = r[0]
            val b = r[1]
            if (if (a <= b) (md in a..b) else (md >= a || md <= b)) return "毎年"
        }
        if (inRanges(n.toLong(), cal.dates)) return "指定日"
        return null
    }

    fun isBd(cal: Cal, n: Int): Boolean = closedReason(cal, n) == null

    /** n の次（direction=1）か前（-1）の営業日。LIST_LIMIT 日探して無ければ RANGE */
    fun step(cal: Cal, n: Int, direction: Int): Int {
        var c = n
        for (i in 0 until LIST_LIMIT) {
            c += direction
            if (c < MIN_ORD || c > MAX_ORD) throw rangeError()
            if (isBd(cal, c)) return c
        }
        throw rangeError("3,700 日探しても営業日がありません", DatesCalendarErrorCodes.NO_BUSINESS_DAY_IN_LIMIT)
    }

    private fun addBusinessDaysOrd(n0: Int, k: Int, text: String): Int {
        val cal = parseCalendar(text)
        val s = if (k >= 0) 1 else -1
        val cnt = Math.abs(k.toLong())
        var n = n0
        var i = 0L
        while (i < cnt) {
            n = step(cal, n, s)
            i++
        }
        return n
    }

    private fun adjustOrd(n: Int, mode: Int, text: String): Int {
        if (mode < 0 || mode > 4) throw invalidAtMsg("寄せ方の番号が不正です", ComErrorCodes.BAD_ENUM) // 列挙の番号の誤りは、定義の誤りより先
        val cal = parseCalendar(text)
        if (mode == 0 || isBd(cal, n)) return n
        if (mode == 1) return step(cal, n, 1)
        if (mode == 2) return step(cal, n, -1)
        val ym = fromOrd(n)
        if (mode == 3) {
            val f = step(cal, n, 1)
            val fv = fromOrd(f)
            return if (fv[0] == ym[0] && fv[1] == ym[1]) f else step(cal, n, -1)
        }
        val p = step(cal, n, -1)
        val pv = fromOrd(p)
        return if (pv[0] == ym[0] && pv[1] == ym[1]) p else step(cal, n, 1)
    }

    fun nthBd(cal: Cal, y: Int, m: Int, k: Int): Int {
        if (k == 0) throw invalidAtMsg("何番目かに 0 は渡せません", DateErrorCodes.BAD_NTH_OR_MONTH)
        needMonth(m)
        needYear(y.toLong())
        val first = toOrd(y, m, 1)
        val dm = dim(y, m)
        val target = Math.abs(k.toLong())
        var c = 0
        for (i in 0 until dm) {
            val n = if (k < 0) first + dm - 1 - i else first + i
            if (isBd(cal, n)) {
                c++
                if (c.toLong() == target) return n
            }
        }
        throw invalidAtMsg("その月に指定した番目の営業日がありません", DateErrorCodes.NOT_ENOUGH_BUSINESS_DAYS)
    }

    // ---------------------------------------------------------------- 営業時間
    /** 営業時間の定義 `09:00-12:00,13:00-18:00` → ((開始の分, 終了の分), ...)。誤りは INVALID。 */
    fun parseHours(text: String): List<IntArray> {
        if (text.isEmpty()) throw invalidAtMsg("営業時間が空です", DatesCalendarErrorCodes.BAD_HOURS)
        val out = ArrayList<IntArray>()
        for (part in splitLit(text, ",")) {
            if (part.length != 11 || part[5] != '-') throw invalidAtMsg("営業時間の形が不正です", DatesCalendarErrorCodes.BAD_HOURS)
            val a = hm(part.substring(0, 5), false, DatesCalendarErrorCodes.BAD_HOURS)
            val b = hm(part.substring(6), true, DatesCalendarErrorCodes.BAD_HOURS)
            if (a >= b || (out.isNotEmpty() && a < out[out.size - 1][1])) throw invalidAtMsg("営業時間の順序か重なりが不正です", DatesCalendarErrorCodes.BAD_HOURS)
            out.add(intArrayOf(a, b))
        }
        return out
    }

    fun hm(t: String, allow24: Boolean, code: String): Int {
        if (t.length != 5 || t[2] != ':' || !isDig(t.substring(0, 2)) || !isDig(t.substring(3))) throw invalidAtMsg("HH:MM の形ではありません", code)
        val h = digVal(t.substring(0, 2))
        val mi = digVal(t.substring(3))
        if (mi > 59 || h > 24 || (h == 24 && (mi != 0 || !allow24))) throw invalidAtMsg("時刻が不正です", code)
        return h * 60 + mi
    }

    /** `YYYY-MM-DD HH:MM` → (通日, 0 時からの分)。形の誤りは INVALID */
    fun parseDt(s: String): IntArray {
        // Python の len・添字は文字（コードポイント）単位。サロゲートペアを含む文字列も同じ数え方にする
        if (s.codePointCount(0, s.length) != 16) throw invalidAtMsg("YYYY-MM-DD HH:MM の形ではありません", DatesCalendarErrorCodes.BAD_DATETIME)
        val d10 = s.offsetByCodePoints(0, 10)
        if (s.length == d10 || s[d10] != ' ') throw invalidAtMsg("YYYY-MM-DD HH:MM の形ではありません", DatesCalendarErrorCodes.BAD_DATETIME)
        val n = parseIso(s.substring(0, d10))
        val t = hm(s.substring(d10 + 1), false, DatesCalendarErrorCodes.BAD_DATETIME)
        return intArrayOf(n, t)
    }

    fun fmtDt(n0: Int, hm0: Int): String {
        var n = n0
        var h = hm0
        if (h >= 1440) {
            n = chk(n.toLong() + 1)
            h -= 1440
        }
        return fmtDate(n) + " " + zpad((h / 60).toLong(), 2) + ":" + zpad((h % 60).toLong(), 2)
    }

    // ---------------------------------------------------------------- 公開 API
    /** 定義を検査して決まった形に並べ直す。誤りは [HikariKitCalendarException]（where に場所）。 */
    @JvmStatic
    fun normalize(calendar: String): String = try {
        normalizeImpl(calendar)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_NORMALIZE, arrayOf<Any?>(calendar))
    }

    private fun normalizeImpl(calendar: String): String = parseCalendar(calendar).text

    /** 営業日か。 */
    @JvmStatic
    fun isBusinessDay(date: LocalDate, calendar: String): Boolean {
        try {
            return isBusinessDayImpl(date, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_IS_BUSINESS_DAY, arrayOf<Any?>(date, calendar))
        }
    }

    private fun isBusinessDayImpl(date: LocalDate, calendar: String): Boolean {
        val n = ordOf(date)
        return isBd(parseCalendar(calendar), n)
    }

    /** 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら null。 */
    @JvmStatic
    fun closedReason(date: LocalDate, calendar: String): String? {
        try {
            return closedReasonImpl(date, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_CLOSED_REASON, arrayOf<Any?>(date, calendar))
        }
    }

    private fun closedReasonImpl(date: LocalDate, calendar: String): String? {
        val n = ordOf(date)
        return closedReason(parseCalendar(calendar), n)
    }

    /** 翌営業日。 */
    @JvmStatic
    fun nextBusinessDay(date: LocalDate, calendar: String): LocalDate {
        try {
            return nextBusinessDayImpl(date, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_NEXT_BUSINESS_DAY, arrayOf<Any?>(date, calendar))
        }
    }

    private fun nextBusinessDayImpl(date: LocalDate, calendar: String): LocalDate {
        val n = ordOf(date)
        return dateOf(step(parseCalendar(calendar), n, 1).toLong())
    }

    /** 前営業日。 */
    @JvmStatic
    fun prevBusinessDay(date: LocalDate, calendar: String): LocalDate {
        try {
            return prevBusinessDayImpl(date, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_PREV_BUSINESS_DAY, arrayOf<Any?>(date, calendar))
        }
    }

    private fun prevBusinessDayImpl(date: LocalDate, calendar: String): LocalDate {
        val n = ordOf(date)
        return dateOf(step(parseCalendar(calendar), n, -1).toLong())
    }

    /** n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）。 */
    @JvmStatic
    fun addBusinessDays(date: LocalDate, n: Int, calendar: String): LocalDate {
        try {
            return addBusinessDaysImpl(date, n, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_ADD_BUSINESS_DAYS, arrayOf<Any?>(date, n, calendar))
        }
    }

    private fun addBusinessDaysImpl(date: LocalDate, n: Int, calendar: String): LocalDate {
        val o = ordOf(date)
        return dateOf(addBusinessDaysOrd(o, n, calendar).toLong())
    }

    /** 営業日に寄せる（mode は ADJUST_*）。 */
    @JvmStatic
    fun adjust(date: LocalDate, mode: Int, calendar: String): LocalDate {
        try {
            return adjustImpl(date, mode, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_ADJUST, arrayOf<Any?>(date, mode, calendar))
        }
    }

    private fun adjustImpl(date: LocalDate, mode: Int, calendar: String): LocalDate {
        val o = ordOf(date)
        return dateOf(adjustOrd(o, mode, calendar).toLong())
    }

    /** 両端を含む営業日数。from が後なら負。 */
    @JvmStatic
    fun countBusinessDays(from: LocalDate, to: LocalDate, calendar: String): Int {
        try {
            return countBusinessDaysImpl(from, to, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_COUNT_BUSINESS_DAYS, arrayOf<Any?>(from, to, calendar))
        }
    }

    private fun countBusinessDaysImpl(from: LocalDate, to: LocalDate, calendar: String): Int {
        var a = ordOf(from)
        var b = ordOf(to)
        val cal = parseCalendar(calendar)
        var sign = 1
        if (a > b) {
            val t = a
            a = b
            b = t
            sign = -1
        }
        var c = 0
        for (n in a..b) if (isBd(cal, n)) c++
        return c * sign
    }

    /** 営業日の一覧。3,700 個を超えると RANGE。 */
    @JvmStatic
    fun listBusinessDays(from: LocalDate, to: LocalDate, calendar: String): List<LocalDate> {
        try {
            return listBusinessDaysImpl(from, to, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_LIST_BUSINESS_DAYS, arrayOf<Any?>(from, to, calendar))
        }
    }

    private fun listBusinessDaysImpl(from: LocalDate, to: LocalDate, calendar: String): List<LocalDate> {
        val a = ordOf(from)
        val b = ordOf(to)
        val cal = parseCalendar(calendar)
        val out = ArrayList<LocalDate>()
        for (n in a..b) {
            if (isBd(cal, n)) {
                out.add(dateOf(n.toLong()))
                if (out.size > LIST_LIMIT) throw rangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.LIST_TOO_LONG)
            }
        }
        return out
    }

    /** 休みの日と理由の表 `[[YYYY-MM-DD, 理由], ...]`。3,700 行を超えると RANGE。 */
    @JvmStatic
    fun listClosedDays(from: LocalDate, to: LocalDate, calendar: String): List<List<String>> {
        try {
            return listClosedDaysImpl(from, to, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_LIST_CLOSED_DAYS, arrayOf<Any?>(from, to, calendar))
        }
    }

    private fun listClosedDaysImpl(from: LocalDate, to: LocalDate, calendar: String): List<List<String>> {
        val a = ordOf(from)
        val b = ordOf(to)
        val cal = parseCalendar(calendar)
        val out = ArrayList<List<String>>()
        for (n in a..b) {
            val r = closedReason(cal, n)
            if (r != null) {
                out.add(listOf(fmtDate(n), r))
                if (out.size > LIST_LIMIT) throw rangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.LIST_TOO_LONG)
            }
        }
        return out
    }

    /** 月の営業日数。 */
    @JvmStatic
    fun businessDaysInMonth(year: Int, month: Int, calendar: String): Int {
        try {
            return businessDaysInMonthImpl(year, month, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH, arrayOf<Any?>(year, month, calendar))
        }
    }

    private fun businessDaysInMonthImpl(year: Int, month: Int, calendar: String): Int {
        val cal = parseCalendar(calendar)
        needMonth(month)
        needYear(year.toLong())
        val first = toOrd(year, month, 1)
        val dm = dim(year, month)
        var c = 0
        for (i in 0 until dm) if (isBd(cal, first + i)) c++
        return c
    }

    /** 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID。 */
    @JvmStatic
    fun nthBusinessDay(year: Int, month: Int, n: Int, calendar: String): LocalDate {
        try {
            return nthBusinessDayImpl(year, month, n, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_NTH_BUSINESS_DAY, arrayOf<Any?>(year, month, n, calendar))
        }
    }

    private fun nthBusinessDayImpl(year: Int, month: Int, n: Int, calendar: String): LocalDate {
        val cal = parseCalendar(calendar)
        return dateOf(nthBd(cal, year, month, n).toLong())
    }

    /** 月の最後の営業日。 */
    @JvmStatic
    fun lastBusinessDay(year: Int, month: Int, calendar: String): LocalDate {
        try {
            return lastBusinessDayImpl(year, month, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_LAST_BUSINESS_DAY, arrayOf<Any?>(year, month, calendar))
        }
    }

    private fun lastBusinessDayImpl(year: Int, month: Int, calendar: String): LocalDate {
        val cal = parseCalendar(calendar)
        return dateOf(nthBd(cal, year, month, -1).toLong())
    }

    /**
     * 営業時間だけを数えて minutes 分後の日時（`YYYY-MM-DD HH:MM`）。hours は `09:00-12:00,13:00-18:00` の形。
     * 日時は文字列で受け渡す（秒なし・24 時間表記）。返す日付が 9999-12-31 を超えるなら RANGE。
     */
    @JvmStatic
    fun addBusinessMinutes(datetime: String, minutes: Int, hours: String, calendar: String): String {
        try {
            return addBusinessMinutesImpl(datetime, minutes, hours, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_ADD_BUSINESS_MINUTES, arrayOf<Any?>(datetime, minutes, hours, calendar))
        }
    }

    private fun addBusinessMinutesImpl(datetime: String, minutes: Int, hours: String, calendar: String): String {
        val dt = parseDt(datetime)
        if (minutes < 0) throw invalidAtMsg("分は 0 以上です", DatesCalendarErrorCodes.NEGATIVE_MINUTES)
        val periods = parseHours(hours)
        val cal = parseCalendar(calendar)
        var day = dt[0]
        var t = dt[1]
        if (!isBd(cal, day)) {
            day = step(cal, day, 1)
            t = 0
        }
        var remaining = minutes.toLong()
        while (true) {
            for (p in periods) {
                if (p[1] <= t) continue // もう終わった時間帯
                val start = maxOf(p[0], t)
                if (remaining <= p[1] - start) return fmtDt(day, (start + remaining).toInt())
                remaining -= (p[1] - start).toLong()
            }
            day = step(cal, day, 1)
            t = 0
        }
    }

    /** 2 つの日時の間の営業時間（分）。from が後なら負。 */
    @JvmStatic
    fun businessMinutesBetween(fromDatetime: String, toDatetime: String, hours: String, calendar: String): Long {
        try {
            return businessMinutesBetweenImpl(fromDatetime, toDatetime, hours, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN, arrayOf<Any?>(fromDatetime, toDatetime, hours, calendar))
        }
    }

    private fun businessMinutesBetweenImpl(fromDatetime: String, toDatetime: String, hours: String, calendar: String): Long {
        var a = parseDt(fromDatetime)
        var b = parseDt(toDatetime)
        val periods = parseHours(hours)
        val cal = parseCalendar(calendar)
        var sign = 1
        if (a[0] > b[0] || (a[0] == b[0] && a[1] > b[1])) {
            val t = a
            a = b
            b = t
            sign = -1
        }
        var total = 0L
        for (n in a[0]..b[0]) {
            if (!isBd(cal, n)) continue
            val lo = if (n == a[0]) a[1] else 0
            val hi = if (n == b[0]) b[1] else 1440
            for (p in periods) total += maxOf(0, minOf(p[1], hi) - maxOf(p[0], lo))
        }
        return total * sign
    }
}
