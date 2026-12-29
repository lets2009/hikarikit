package com.mileagetechno.hikarikit.datesterms

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Spec
import com.mileagetechno.hikarikit.date.DateErrorCodes
import com.mileagetechno.hikarikit.datescalc.DateCore
import com.mileagetechno.hikarikit.datescalendar.CompanyCalendar.Cal
import com.mileagetechno.hikarikit.datescalendar.DatesCalendarErrorCodes
import java.time.LocalDate
import java.util.TreeSet

/** 繰り返しの予定（関数 id `dates.terms.recur_next`）。 */
object Recur {
    private val REC_COMMON = arrayOf("type", "include", "adjust")
    private val WD = arrayOf("mon", "tue", "wed", "thu", "fri", "sat", "sun")
    private const val REC_SCAN_LIMIT = 200000

    /** 寄せた日が起点以降のものを数えるため、起点の何日前の予定から数え始めるか */
    private const val REC_BACK = 62

    /** カレンダーを引く回数の上限（1 回の呼び出しで。超えたら RANGE） */
    private const val REC_BD_BUDGET = 300000

    private val REC_KEYS: Map<String, Array<String>> = linkedMapOf(
        "daily" to arrayOf("interval"),
        "weekly" to arrayOf("interval", "weekday"),
        "monthly_day" to arrayOf("interval", "day", "short"),
        "monthly_end" to arrayOf("interval"),
        "monthly_nth" to arrayOf("interval", "nth", "weekday"),
        "monthly_bd" to arrayOf("interval", "nth"),
        "yearly" to arrayOf("interval", "month", "day", "short"),
    )
    private val REC_INTERVAL_MAX: Map<String, Int> = linkedMapOf(
        "daily" to 3700,
        "weekly" to 520,
        "monthly_day" to 120,
        "monthly_end" to 120,
        "monthly_nth" to 120,
        "monthly_bd" to 120,
        "yearly" to 100,
    )

    /** 読み込んだ規則 */
    private class Rule(val type: String) {
        var interval = 1
        var include = 0
        var adjust = 0
        var clip = true
        var weekdays = IntArray(0)
        var weekday = 0
        var day = 0
        var nth = 0
        var month = 0
    }

    private fun wdIndex(s: String): Int = WD.indexOf(s)

    /** Python の str.split(",") と同じ（空の要素も残す） */
    private fun splitComma(s: String): List<String> = s.split(',')

    private fun parseRule(rule: String): Rule {
        val allowed = TreeSet<String>(REC_COMMON.asList())
        for (ks in REC_KEYS.values) allowed.addAll(ks)
        val spec = Spec.parse(rule, allowed, emptyList(), "spec")
        val typ = spec["type"]
        if (typ == null || !REC_KEYS.containsKey(typ)) throw HikariKitError.invalid("type", "不正な値です", DatesTermsErrorCodes.BAD_RULE)
        val keys = REC_KEYS.getValue(typ)
        for (k in spec.keys) {
            if (!REC_COMMON.contains(k) && !keys.contains(k)) throw HikariKitError.invalid(k, "不正な値です", DatesTermsErrorCodes.SPEC_KEY_NOT_ALLOWED)
        }
        val r = Rule(typ)
        r.interval = Spec.specInt(spec, "interval", 1L, REC_INTERVAL_MAX.getValue(typ).toLong(), 1L).toInt()
        r.include = Spec.specInt(spec, "include", 0L, 1L, 0L).toInt()
        r.adjust = Spec.specInt(spec, "adjust", 0L, 4L, 0L).toInt()
        if (keys.contains("short")) {
            val sh = spec["short"] ?: "clip"
            if (sh != "clip" && sh != "skip") throw HikariKitError.invalid("short", "不正な値です", DatesTermsErrorCodes.BAD_RULE)
            r.clip = sh == "clip"
        }
        if (typ == "weekly") {
            val wtext = spec["weekday"] ?: throw HikariKitError.invalid("weekday", "不正な値です", DatesTermsErrorCodes.BAD_RULE)
            val set = TreeSet<Int>()
            for (t in splitComma(wtext)) {
                val idx = wdIndex(t)
                if (idx < 0) throw HikariKitError.invalid("weekday", "不正な値です", DatesTermsErrorCodes.BAD_RULE)
                set.add(idx + 1)
            }
            r.weekdays = set.toIntArray()
        }
        if (typ == "monthly_day") {
            r.day = Spec.specInt(spec, "day", 1L, 31L).toInt()
        }
        if (typ == "monthly_nth") {
            val nth = Spec.specInt(spec, "nth", -5L, 5L)
            if (nth == 0L) throw HikariKitError.invalid("nth", "不正な値です", DatesTermsErrorCodes.BAD_RULE)
            r.nth = nth.toInt()
            val wd = spec["weekday"]
            val idx = if (wd == null) -1 else wdIndex(wd)
            if (idx < 0) throw HikariKitError.invalid("weekday", "不正な値です", DatesTermsErrorCodes.BAD_RULE)
            r.weekday = idx + 1
        }
        if (typ == "monthly_bd") {
            val nth = Spec.specInt(spec, "nth", -23L, 23L)
            if (nth == 0L) throw HikariKitError.invalid("nth", "不正な値です", DatesTermsErrorCodes.BAD_RULE)
            r.nth = nth.toInt()
        }
        if (typ == "yearly") {
            r.month = Spec.specInt(spec, "month", 1L, 12L).toInt()
            r.day = Spec.specInt(spec, "day", 1L, 31L).toInt()
            if (r.day > DateCore.dim(2000, r.month)) throw HikariKitError.invalid("day", "不正な値です", DatesTermsErrorCodes.BAD_RULE)
        }
        return r
    }

    /** カレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める（手本と同じ順で数える）。 */
    private class Budget(private val cal: Cal) {
        private var count = 0

        fun bd(d: Int): Boolean {
            count++
            if (count > REC_BD_BUDGET) throw HikariKitError.range("カレンダーを調べる回数が多すぎます", DatesTermsErrorCodes.SEARCH_TOO_WIDE)
            return TermsUtil.isBd(cal, d)
        }

        fun step(d: Int, direction: Int): Int {
            var c = d
            for (i in 0 until DateCore.LIST_LIMIT) {
                c += direction
                if (c < DateCore.MIN_ORD || c > DateCore.MAX_ORD) throw HikariKitError.range("範囲の外です", DateErrorCodes.DATE_OUT_OF_RANGE)
                if (bd(c)) return c
            }
            throw HikariKitError.range("範囲の外です", DatesCalendarErrorCodes.NO_BUSINESS_DAY_IN_LIMIT)
        }

        fun adjust(d: Int, mode: Int): Int {
            if (mode == 0 || bd(d)) return d
            if (mode == 1) return step(d, 1)
            if (mode == 2) return step(d, -1)
            val ym = DateCore.fromOrd(d)
            if (mode == 3) {
                val f = step(d, 1)
                val fv = DateCore.fromOrd(f)
                return if (fv[0] == ym[0] && fv[1] == ym[1]) f else step(d, -1)
            }
            val p = step(d, -1)
            val pv = DateCore.fromOrd(p)
            return if (pv[0] == ym[0] && pv[1] == ym[1]) p else step(d, 1)
        }

        /** 月の k 番目の営業日（負なら月末から）。その月に無ければ -1（手本では INVALID を受けて「その月は無し」にする）。 */
        fun nthBd(y: Int, m: Int, k: Int): Int {
            DateCore.needMonth(m)
            DateCore.needYear(y.toLong())
            val first = DateCore.toOrd(y, m, 1)
            val dm = DateCore.dim(y, m)
            val target = Math.abs(k)
            var c = 0
            for (i in 0 until dm) {
                val d = if (k < 0) first + dm - 1 - i else first + i
                if (bd(d)) {
                    c++
                    if (c == target) return d
                }
            }
            return -1
        }
    }

    /** anchor 以降で lo 以上の元の予定の日（寄せる前）を昇順に出す入れ物（手本のジェネレーターと同じ順・同じ回数で調べる）。 */
    private class Candidates(private val r: Rule, private val anchor: Int, private val lo: Int, private val cal: Budget) {
        private val itv = r.interval
        private val buf = LongArray(8)
        private var bufLen = 0
        private var bufPos = 0
        private var done = false
        private var scans = 0
        private var k = 0L
        private var idx0 = 0L
        private var ay = 0

        init {
            val typ = r.type
            if (typ == "daily") {
                k = maxOf(0L, -Math.floorDiv(anchor.toLong() - lo, itv.toLong()))
            } else if (typ == "weekly") {
                val w0 = anchor.toLong() - (DateCore.isoWd(anchor) - 1)
                k = maxOf(0L, Math.floorDiv(lo - w0, 7L * itv))
            } else {
                val av = DateCore.fromOrd(anchor)
                ay = av[0]
                if (typ == "yearly") {
                    k = maxOf(0L, Math.floorDiv(DateCore.fromOrd(lo)[0].toLong() - ay, itv.toLong()))
                } else {
                    idx0 = ay.toLong() * 12 + av[1] - 1
                    val lv = DateCore.fromOrd(lo)
                    k = maxOf(0L, Math.floorDiv(lv[0].toLong() * 12 + lv[1] - 1 - idx0, itv.toLong()))
                }
            }
        }

        /** 次の候補（通日）。もう無ければ -1。 */
        fun next(): Long {
            while (bufPos >= bufLen) {
                if (done) return -1
                bufPos = 0
                bufLen = 0
                fill()
            }
            return buf[bufPos++]
        }

        private fun put(c: Long) {
            buf[bufLen++] = c
        }

        /** 外側の 1 回分を作る（0 個以上の候補を入れ物に入れる。尽きたら done） */
        private fun fill() {
            val typ = r.type
            if (typ == "daily") {
                val c = anchor + k * itv
                if (c > DateCore.MAX_ORD) {
                    done = true
                    return
                }
                put(c)
                k++
                return
            }
            if (typ == "weekly") {
                val w0 = anchor.toLong() - (DateCore.isoWd(anchor) - 1)
                val base = w0 + k * 7L * itv
                if (base > DateCore.MAX_ORD) {
                    done = true
                    return
                }
                for (wd in r.weekdays) {
                    val c = base + wd - 1
                    if (c >= anchor && c >= lo) {
                        if (c > DateCore.MAX_ORD) {
                            done = true
                            return
                        }
                        put(c)
                    }
                }
                k++
                return
            }
            if (typ == "yearly") {
                val y = ay + k * itv
                if (y > 9999) {
                    done = true
                    return
                }
                scans++
                if (scans > REC_SCAN_LIMIT) throw HikariKitError.range("探す範囲が広すぎます", DatesTermsErrorCodes.SEARCH_TOO_WIDE)
                val mo = r.month
                val d = r.day
                var c = -1L
                if (d <= DateCore.dim(y, mo)) {
                    c = DateCore.toOrdL(y, mo, d)
                } else if (r.clip) {
                    c = DateCore.toOrdL(y, mo, DateCore.dim(y, mo))
                }
                if (c >= 0 && c >= anchor && c >= lo) put(c)
                k++
                return
            }
            val t = idx0 + k * itv
            val y = Math.floorDiv(t, 12L)
            val m = Math.floorMod(t, 12L).toInt() + 1
            if (y > 9999) {
                done = true
                return
            }
            scans++
            if (scans > REC_SCAN_LIMIT) throw HikariKitError.range("探す範囲が広すぎます", DatesTermsErrorCodes.SEARCH_TOO_WIDE)
            val yi = y.toInt()
            val dm = DateCore.dim(yi, m)
            var c = -1L
            if (typ == "monthly_day") {
                if (r.day <= dm) {
                    c = DateCore.toOrd(yi, m, r.day).toLong()
                } else if (r.clip) {
                    c = DateCore.toOrd(yi, m, dm).toLong()
                }
            } else if (typ == "monthly_end") {
                c = DateCore.toOrd(yi, m, dm).toLong()
            } else if (typ == "monthly_nth") {
                val nth = r.nth
                val wd = r.weekday
                val day: Int
                if (nth > 0) {
                    val first = DateCore.toOrd(yi, m, 1)
                    day = 1 + Math.floorMod(wd - DateCore.isoWd(first), 7) + (nth - 1) * 7
                } else {
                    val last = DateCore.toOrd(yi, m, dm)
                    day = dm - Math.floorMod(DateCore.isoWd(last) - wd, 7) - (-nth - 1) * 7
                }
                if (day in 1..dm) c = DateCore.toOrd(yi, m, day).toLong()
            } else {
                c = cal.nthBd(yi, m, r.nth).toLong()
            }
            if (c >= 0 && c >= anchor && c >= lo) put(c)
            k++
        }
    }

    /**
     * 規則 rule（`type=monthly_nth;nth=2;weekday=tue` など）の予定を、起点 anchor から数えて fromDate より後
     * （`include=1` ならその日も）の n 件（1〜3700）返す。休みの日の寄せ方は規則の `adjust`。
     * 9999-12-31 までに n 件なければ RANGE。
     */
    @JvmStatic
    fun recurNext(rule: String, anchor: LocalDate, fromDate: LocalDate, n: Int, calendar: String): List<LocalDate> {
        try {
            return recurNextImpl(rule, anchor, fromDate, n, calendar)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_RECUR_NEXT, arrayOf<Any?>(rule, anchor, fromDate, n, calendar))
        }
    }

    private fun recurNextImpl(rule: String, anchor: LocalDate, fromDate: LocalDate, n: Int, calendar: String): List<LocalDate> {
        val r = parseRule(rule)
        if (n < 1) throw HikariKitError.invalidMsg("個数は 1 以上です", DatesTermsErrorCodes.BAD_COUNT)
        if (n > TermsUtil.LIST_LIMIT) throw HikariKitError.range("個数は 3700 までです", BizcoreErrorCodes.TOO_MANY_ITEMS)
        val cal = Budget(TermsUtil.parseCalendar(calendar))
        val a = DateCore.ordOf(anchor)
        val f = DateCore.ordOf(fromDate)
        val lo = maxOf(a, f + (if (r.include != 0) 0 else 1))
        val rawLo = maxOf(a, lo - REC_BACK)
        val out = ArrayList<LocalDate>()
        var last = 0
        val it = Candidates(r, a, rawLo, cal)
        while (true) {
            val c = it.next()
            if (c < 0) break
            val adj = cal.adjust(c.toInt(), r.adjust)
            if (adj <= last) continue
            last = adj
            if (adj >= lo) {
                out.add(DateCore.dateOf(adj.toLong()))
                if (out.size == n) return out
            }
        }
        throw HikariKitError.range("予定が 9999-12-31 までに足りません", DateErrorCodes.DATE_OUT_OF_RANGE)
    }
}
