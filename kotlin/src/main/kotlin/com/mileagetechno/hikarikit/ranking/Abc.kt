package com.mileagetechno.hikarikit.ranking

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled.DIG_FRAC
import com.mileagetechno.hikarikit.bizcore.Scaled.DList
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtDec
import com.mileagetechno.hikarikit.bizcore.Scaled.needRows
import com.mileagetechno.hikarikit.bizcore.Scaled.pDigits
import com.mileagetechno.hikarikit.bizcore.Scaled.pMode
import com.mileagetechno.hikarikit.bizcore.Scaled.parseDec
import com.mileagetechno.hikarikit.bizcore.Scaled.parseDlist
import com.mileagetechno.hikarikit.bizcore.Scaled.sDec
import com.mileagetechno.hikarikit.bizcore.Scaled.scaledDiv
import com.mileagetechno.hikarikit.bizcore.Spec
import java.math.BigInteger

/** ABC 分析（ranking.abc.*）。分類・集計・パレート（累積構成比に達する件数）。 */
object Abc {
    private val HUNDRED: BigInteger = BigInteger.valueOf(100)
    private val TEN_THOUSAND: BigInteger = BigInteger.valueOf(10000)
    private val KNOWN = listOf("a", "b", "edge", "digits", "mode")
    private val REQUIRED = listOf("a", "b")

    /** spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数。誤りは INVALID@名前。 */
    private fun pct2(sp: Map<String, String>, name: String): BigInteger {
        val v = sDec(sp, name)
        if (v.sc > 2) throw HikariKitError.invalid(name, "小数点以下は 2 桁までです", RankingErrorCodes.PERCENT_TOO_MANY_DECIMALS)
        return v.m.multiply(BigInteger.TEN.pow(2 - v.sc))
    }

    private fun pct2Arg(s: String): BigInteger {
        val v = parseDec(s)
        if (v.sc > 2) throw HikariKitError.invalidMsg("小数点以下は 2 桁までです", RankingErrorCodes.PERCENT_TOO_MANY_DECIMALS)
        return v.m.multiply(BigInteger.TEN.pow(2 - v.sc))
    }

    /** ABC 分析。表 [名前, 金額] を金額の大きい順に並べ、[順位, 名前, 金額, 構成比, 累積構成比, 区分] を返す。 */
    @JvmStatic
    fun classify(table: List<List<String>>, spec: String): List<List<String>> {
        try {
            return classifyImpl(table, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_ABC_CLASSIFY, arrayOf<Any?>(table, spec))
        }
    }

    private fun classifyImpl(table: List<List<String>>, spec: String): List<List<String>> {
        val rows = needRows(table)
        val sp = Spec.parse(spec, KNOWN, REQUIRED)
        val a100 = pct2(sp, "a")
        val b100 = pct2(sp, "b")
        if (!(a100.signum() > 0 && a100 < b100 && b100 <= TEN_THOUSAND)) {
            throw HikariKitError.invalid("b", "境目は 0 < a < b <= 100 です", RankingErrorCodes.BAD_ABC_BOUNDARY)
        }
        val edge = Spec.specInt(sp, "edge", 0L, 1L, 0L).toInt()
        val d = Spec.specInt(sp, "digits", 0L, DIG_FRAC.toLong(), 2L).toInt()
        val m = Spec.specInt(sp, "mode", 0L, 3L, 1L).toInt()
        val l: DList = Rank.colDec(rows, 1)
        for (x in l.xs) {
            if (x.signum() < 0) throw HikariKitError.invalidMsg("金額が負です", RankingErrorCodes.NEGATIVE_AMOUNT)
        }
        val out = ArrayList<List<String>>()
        if (rows.isEmpty()) return out
        var total = BigInteger.ZERO
        for (x in l.xs) total = total.add(x)
        if (total.signum() == 0) throw HikariKitError.invalidMsg("合計が 0 です", RankingErrorCodes.TOTAL_ZERO)
        val idx = Rank.orderIdx(l.xs, 0)
        var cum = BigInteger.ZERO
        val aT = a100.multiply(total)
        val bT = b100.multiply(total)
        var rk = 0
        for (i in idx) {
            rk++
            val before = cum
            cum = cum.add(l.xs[i])
            val ref = if (edge == 0) cum else before
            val lhs = ref.multiply(TEN_THOUSAND)
            val cls: String = if (edge == 0) {
                if (lhs <= aT) "A" else if (lhs <= bT) "B" else "C"
            } else {
                if (lhs < aT) "A" else if (lhs < bT) "B" else "C"
            }
            val share = scaledDiv(l.xs[i].multiply(HUNDRED), total, 0, d, m)
            val cs = scaledDiv(cum.multiply(HUNDRED), total, 0, d, m)
            out.add(arrayListOf(rk.toString(), rows[i][0], fmtDec(l.xs[i], l.s), fmtDec(share, d), fmtDec(cs, d), cls))
        }
        return out
    }

    /** classify の結果を区分ごとに集計して [区分, 件数, 金額, 構成比] を返す（A・B・C の順）。金額の合計が 0 なら null。 */
    @JvmStatic
    fun summary(result: List<List<String>>, digits: Int, mode: Int): List<List<String>>? {
        try {
            return summaryImpl(result, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_ABC_SUMMARY, arrayOf<Any?>(result, digits, mode))
        }
    }

    private fun summaryImpl(result: List<List<String>>, digits: Int, mode: Int): List<List<String>>? {
        val rows = needRows(result)
        val d = pDigits(digits)
        val m = pMode(mode)
        val l = Rank.colDec(rows, 2)
        for (r in rows) {
            if (r.size < 6 || !(r[5] == "A" || r[5] == "B" || r[5] == "C")) {
                throw HikariKitError.invalidMsg("classify の結果の形ではありません", RankingErrorCodes.BAD_CLASSIFY_RESULT)
            }
        }
        val cls = arrayOf("A", "B", "C")
        val cnt = LongArray(3)
        val amt = arrayOf(BigInteger.ZERO, BigInteger.ZERO, BigInteger.ZERO)
        var total = BigInteger.ZERO
        for (i in rows.indices) {
            val k = cls.indexOf(rows[i][5])
            cnt[k]++
            amt[k] = amt[k].add(l.xs[i])
            total = total.add(l.xs[i])
        }
        if (total.signum() == 0) return null
        val out = ArrayList<List<String>>()
        for (k in 0 until 3) {
            out.add(
                arrayListOf(
                    cls[k], cnt[k].toString(), fmtAns(amt[k], l.s),
                    fmtDec(scaledDiv(amt[k].multiply(HUNDRED), total, 0, d, m), d),
                ),
            )
        }
        return out
    }

    /** 累積構成比が pct %（0 より大きく 100 以下。小数点以下 2 桁まで）に達するまでの件数（金額の大きい順）。合計が 0 なら null。 */
    @JvmStatic
    fun paretoCount(values: List<String>, pct: String): Int? {
        try {
            return paretoCountImpl(values, pct)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_ABC_PARETO_COUNT, arrayOf<Any?>(values, pct))
        }
    }

    private fun paretoCountImpl(values: List<String>, pct: String): Int? {
        val l = parseDlist(values)
        val p = pct2Arg(pct)
        if (!(p.signum() > 0 && p <= TEN_THOUSAND)) {
            throw HikariKitError.invalidMsg("累積構成比は 0 より大きく 100 以下です", RankingErrorCodes.BAD_PARETO_PERCENT)
        }
        var total = BigInteger.ZERO
        for (x in l.xs) {
            if (x.signum() < 0) throw HikariKitError.invalidMsg("金額が負です", RankingErrorCodes.NEGATIVE_AMOUNT)
            total = total.add(x)
        }
        if (total.signum() == 0) return null
        val ys = ArrayList(l.xs)
        ys.sortWith(Comparator.reverseOrder())
        var cum = BigInteger.ZERO
        val target = p.multiply(total)
        var k = 0
        for (x in ys) {
            k++
            cum = cum.add(x)
            if (cum.multiply(TEN_THOUSAND) >= target) return k
        }
        return l.xs.size
    }
}
