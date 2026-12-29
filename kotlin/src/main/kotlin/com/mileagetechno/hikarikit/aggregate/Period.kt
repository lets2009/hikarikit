package com.mileagetechno.hikarikit.aggregate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.aggregate.AggUtil.colDec
import com.mileagetechno.hikarikit.aggregate.AggUtil.pdate
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns
import com.mileagetechno.hikarikit.bizcore.Scaled.needRows
import com.mileagetechno.hikarikit.bizcore.Spec
import com.mileagetechno.hikarikit.datescalc.DateCalc
import com.mileagetechno.hikarikit.datescalc.DateCore
import com.mileagetechno.hikarikit.datescalc.DatesCalcErrorCodes
import com.mileagetechno.hikarikit.datesterms.Terms
import java.math.BigInteger
import java.util.TreeSet

/** 期間の名前（aggregate.period.*）。日・週・月・四半期・半期・年度・年・月度の名前、期間の一覧、期間ごとの集計。 */
object Period {
    /** 期間の一覧・欠けた期間の補いで数える日数の上限 */
    internal const val SPAN_MAX = 36600
    private val KNOWN = listOf("start", "closing", "naming", "fill")

    private fun pad(v: Long, w: Int): String = DateCore.zpad(v, w)

    /** 指定を読む。戻り値は {start, closing, naming, fill}。 */
    private fun periodArgs(spec: String, unit: Int): IntArray {
        val sp = Spec.parse(spec, KNOWN, emptyList<String>(), "spec")
        if ((unit == 3 || unit == 4 || unit == 5) && !sp.containsKey("start")) {
            throw HikariKitError.invalid("start", "start が必要です", BizcoreErrorCodes.SPEC_MISSING_NAME)
        }
        if (unit == 7 && !sp.containsKey("closing")) throw HikariKitError.invalid("closing", "closing が必要です", BizcoreErrorCodes.SPEC_MISSING_NAME)
        val start = Spec.specInt(sp, "start", 1L, 12L, 4L).toInt()
        val closing = Spec.specInt(sp, "closing", 0L, 31L, 31L).toInt()
        val naming = Spec.specInt(sp, "naming", 0L, 1L, 0L).toInt()
        if (unit == 7 && naming == 1 && closing > 28) throw HikariKitError.invalid("naming", "naming=1 の締め日は 0〜28 です", AggregateErrorCodes.BAD_NAMING_CLOSING)
        val fill = Spec.specInt(sp, "fill", 0L, 1L, 0L).toInt()
        return intArrayOf(start, closing, naming, fill)
    }

    private fun needUnit(unit: Int): Int {
        if (unit < 0 || unit > 7) throw HikariKitError.invalidMsg("単位は 0〜7 です", ComErrorCodes.BAD_ENUM)
        return unit
    }

    /** 通日 n の期間の名前。 */
    @JvmStatic
    internal fun label(n: Int, unit: Int, start: Int, closing: Int, naming: Int): String {
        val ymd = DateCore.fromOrd(n)
        if (unit == 0) return DateCore.fmtDate(n)
        val d = DateCore.dateOf(n.toLong())
        if (unit == 1) return pad(DateCalc.isoWeekYear(d).toLong(), 4) + "-W" + pad(DateCalc.isoWeek(d).toLong(), 2)
        if (unit == 2) return pad(ymd[0].toLong(), 4) + "-" + pad(ymd[1].toLong(), 2)
        if (unit == 3) return pad(DateCalc.fiscalYear(d, start).toLong(), 4) + "-Q" + DateCalc.fiscalQuarter(d, start)
        if (unit == 4) return pad(DateCalc.fiscalYear(d, start).toLong(), 4) + "-H" + DateCalc.fiscalHalf(d, start)
        if (unit == 5) return pad(DateCalc.fiscalYear(d, start).toLong(), 4)
        if (unit == 6) return pad(ymd[0].toLong(), 4)
        return Terms.fiscalMonth(d, closing, naming)
    }

    @JvmStatic
    internal fun allLabels(n1: Int, n2: Int, unit: Int, start: Int, closing: Int, naming: Int): List<String> {
        if (n2 - n1 > SPAN_MAX) throw HikariKitError.range("期間が長すぎます", AggregateErrorCodes.PERIOD_TOO_LONG)
        val seen = TreeSet<String>()
        for (n in n1..n2) seen.add(label(n, unit, start, closing, naming))
        return ArrayList(seen)
    }

    /** 日付 date（YYYY-MM-DD）の期間の名前。単位 0 日・1 ISO 週・2 月・3 四半期・4 半期・5 年度・6 年・7 月度。 */
    @JvmStatic
    fun periodOf(date: String, unit: Int, spec: String): String {
        try {
            return periodOfImpl(date, unit, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_PERIOD_PERIOD_OF, arrayOf<Any?>(date, unit, spec))
        }
    }

    private fun periodOfImpl(date: String, unit: Int, spec: String): String {
        val d = pdate(date)
        val u = needUnit(unit)
        val a = periodArgs(spec, u)
        return label(d, u, a[0], a[1], a[2])
    }

    /** from〜to に含まれる期間の名前の一覧（昇順）。36,600 日まで。 */
    @JvmStatic
    fun listPeriods(fromDate: String, toDate: String, unit: Int, spec: String): List<String> {
        try {
            return listPeriodsImpl(fromDate, toDate, unit, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_PERIOD_LIST_PERIODS, arrayOf<Any?>(fromDate, toDate, unit, spec))
        }
    }

    private fun listPeriodsImpl(fromDate: String, toDate: String, unit: Int, spec: String): List<String> {
        val a = pdate(fromDate)
        val b = pdate(toDate)
        val u = needUnit(unit)
        val p = periodArgs(spec, u)
        if (a > b) throw HikariKitError.invalidMsg("開始が終了より後です", DatesCalcErrorCodes.PERIOD_REVERSED)
        return allLabels(a, b, u, p[0], p[1], p[2])
    }

    /** 表 [日付, 金額] を期間ごとに集計して [期間, 件数, 合計] を返す。fill=1 なら欠けた期間も 0 件で補う。 */
    @JvmStatic
    fun byPeriod(table: List<List<String>>, unit: Int, spec: String): List<List<String>> {
        try {
            return byPeriodImpl(table, unit, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_PERIOD_BY_PERIOD, arrayOf<Any?>(table, unit, spec))
        }
    }

    private fun byPeriodImpl(table: List<List<String>>, unit: Int, spec: String): List<List<String>> {
        val rows = needRows(table)
        val u = needUnit(unit)
        val p = periodArgs(spec, u)
        val dates = ArrayList<Int>()
        for (r in rows) {
            if (r.size < 2) throw HikariKitError.invalidMsg("行の列が足りません", AggregateErrorCodes.ROW_TOO_SHORT)
            dates.add(pdate(r[0]))
        }
        val l = colDec(rows, 1)
        val out = ArrayList<List<String>>()
        if (rows.isEmpty()) return out
        val cnt = HashMap<String, LongArray>()
        val tot = HashMap<String, BigInteger>()
        for (i in dates.indices) {
            val lab = label(dates[i], u, p[0], p[1], p[2])
            var c = cnt[lab]
            if (c == null) {
                c = LongArray(1)
                cnt[lab] = c
                tot[lab] = BigInteger.ZERO
            }
            c[0]++
            tot[lab] = tot[lab]!!.add(l.xs[i])
        }
        val labs: List<String>
        if (p[3] != 0) {
            var lo = dates[0]
            var hi = dates[0]
            for (x in dates) {
                lo = minOf(lo, x)
                hi = maxOf(hi, x)
            }
            labs = allLabels(lo, hi, u, p[0], p[1], p[2])
        } else {
            labs = ArrayList(TreeSet(cnt.keys))
        }
        for (lab in labs) {
            val c = cnt[lab]
            val t = tot[lab]
            out.add(arrayListOf(lab, (if (c == null) 0L else c[0]).toString(), fmtAns(t ?: BigInteger.ZERO, l.s)))
        }
        return out
    }
}
