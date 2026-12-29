package com.mileagetechno.hikarikit.ratio

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled.DList
import com.mileagetechno.hikarikit.bizcore.Scaled.divRoundNock
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtDec
import com.mileagetechno.hikarikit.bizcore.Scaled.needRows
import com.mileagetechno.hikarikit.bizcore.Scaled.pDigits
import com.mileagetechno.hikarikit.bizcore.Scaled.pMode
import com.mileagetechno.hikarikit.bizcore.Scaled.parseDec
import com.mileagetechno.hikarikit.bizcore.Scaled.parseDlist
import com.mileagetechno.hikarikit.bizcore.Scaled.pow10
import com.mileagetechno.hikarikit.bizcore.Scaled.realign
import com.mileagetechno.hikarikit.bizcore.Scaled.rescale
import com.mileagetechno.hikarikit.ratio.RatioUtil.colDec
import com.mileagetechno.hikarikit.ratio.RatioUtil.decRatio
import com.mileagetechno.hikarikit.ratio.RatioUtil.needFlag
import com.mileagetechno.hikarikit.ratio.RatioUtil.sum
import java.math.BigInteger

/** 割合・伸び率（ratio.rate.*）。 */
object Rate {
    /** 単位 0 は百分率（×100）、1 は千分率（×1000）、2 は比（×1）。 */
    private val UNITS = longArrayOf(100, 1000, 1)

    private fun isDigits(s: String, from: Int, to: Int): Boolean {
        for (i in from until to) {
            val c = s[i]
            if (c < '0' || c > '9') return false
        }
        return true
    }

    /** 期の書き方（YYYY または YYYY-MM）→ {種類, 位置}。 */
    private fun seriesKey(s: String): LongArray {
        if (s.length == 4 && isDigits(s, 0, 4)) {
            val y = s.toLong()
            if (y < 1) throw HikariKitError.range("0000 年は扱えません", RatioErrorCodes.YEAR_ZERO)
            return longArrayOf(0, y)
        }
        if (s.length == 7 && s[4] == '-' && isDigits(s, 0, 4) && isDigits(s, 5, 7)) {
            val y = s.substring(0, 4).toLong()
            val mo = s.substring(5).toLong()
            if (mo < 1 || mo > 12) throw HikariKitError.invalidMsg("月が不正です", RatioErrorCodes.BAD_PERIOD_MONTH)
            if (y < 1) throw HikariKitError.range("0000 年は扱えません", RatioErrorCodes.YEAR_ZERO)
            return longArrayOf(1, y * 12 + mo - 1)
        }
        throw HikariKitError.invalidMsg("期の書き方が不正です", RatioErrorCodes.BAD_PERIOD_TEXT)
    }

    /** 割合（numer ÷ denom × 単位）。unit 0 は %・1 は ‰・2 は比。denom が 0 なら null。 */
    @JvmStatic
    fun percent(numer: String, denom: String, unit: Int, digits: Int, mode: Int): String? {
        try {
            return percentImpl(numer, denom, unit, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_PERCENT, arrayOf<Any?>(numer, denom, unit, digits, mode))
        }
    }

    private fun percentImpl(numer: String, denom: String, unit: Int, digits: Int, mode: Int): String? {
        val n = parseDec(numer)
        val dn = parseDec(denom)
        if (unit < 0 || unit > 2) throw HikariKitError.invalidMsg("単位は 0〜2 です", ComErrorCodes.BAD_ENUM)
        val d = pDigits(digits)
        val m = pMode(mode)
        if (dn.m.signum() == 0) return null
        return fmtDec(decRatio(n.m, n.sc, dn.m, dn.sc, UNITS[unit], d, m), d)
    }

    /** 構成比（各値 ÷ 合計 × 100）。合計が 0 なら null。 */
    @JvmStatic
    fun share(values: List<String>, digits: Int, mode: Int): List<String>? {
        try {
            return shareImpl(values, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_SHARE, arrayOf<Any?>(values, digits, mode))
        }
    }

    private fun shareImpl(values: List<String>, digits: Int, mode: Int): List<String>? {
        val l = parseDlist(values)
        val d = pDigits(digits)
        val m = pMode(mode)
        val out = ArrayList<String>()
        if (l.xs.isEmpty()) return out
        val total = sum(l.xs)
        if (total.signum() == 0) return null
        for (x in l.xs) out.add(fmtDec(decRatio(x, l.s, total, l.s, 100, d, m), d))
        return out
    }

    /** 構成比（合計がちょうど 100 になるように最大剰余法で配る）。値が負なら INVALID・合計が 0 なら null。 */
    @JvmStatic
    fun shareFit(values: List<String>, digits: Int): List<String>? {
        try {
            return shareFitImpl(values, digits)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_SHARE_FIT, arrayOf<Any?>(values, digits))
        }
    }

    private fun shareFitImpl(values: List<String>, digits: Int): List<String>? {
        val l = parseDlist(values)
        val d = pDigits(digits)
        for (x in l.xs) {
            if (x.signum() < 0) throw HikariKitError.invalidMsg("値が負です", RatioErrorCodes.NEGATIVE_VALUE)
        }
        val out = ArrayList<String>()
        if (l.xs.isEmpty()) return out
        val total = sum(l.xs)
        if (total.signum() == 0) return null
        val u = BigInteger.valueOf(100).multiply(pow10(d))
        val n = l.xs.size
        val fl = Array<BigInteger>(n) { BigInteger.ZERO }
        val rem = Array<BigInteger>(n) { BigInteger.ZERO }
        var flSum = BigInteger.ZERO
        for (i in 0 until n) {
            val qr = l.xs[i].multiply(u).divideAndRemainder(total)
            fl[i] = qr[0]
            rem[i] = qr[1]
            flSum = flSum.add(qr[0])
        }
        val left = u.subtract(flSum).toInt()
        val order = ArrayList<Int>()
        for (i in 0 until n) order.add(i)
        order.sortWith(Comparator { p, q ->
            val c = rem[q].compareTo(rem[p])
            if (c != 0) c else p.compareTo(q)
        })
        var k = 0
        while (k < left) { // 切り捨てで欠けた分は 1 件あたり 1 未満なので、left は n より小さい
            val i = order[k]
            fl[i] = fl[i].add(BigInteger.ONE)
            k++
        }
        for (i in 0 until n) out.add(fmtDec(fl[i], d))
        return out
    }

    /** 伸び率（(current − previous) ÷ |previous| × 100）。previous が 0 なら null。 */
    @JvmStatic
    fun growth(current: String, previous: String, digits: Int, mode: Int): String? {
        try {
            return growthImpl(current, previous, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_GROWTH, arrayOf<Any?>(current, previous, digits, mode))
        }
    }

    private fun growthImpl(current: String, previous: String, digits: Int, mode: Int): String? {
        val c = parseDec(current)
        val p = parseDec(previous)
        val d = pDigits(digits)
        val m = pMode(mode)
        val s = maxOf(c.sc, p.sc)
        val cv = rescale(c.m, c.sc, s)
        val pv = rescale(p.m, p.sc, s)
        if (pv.signum() == 0) return null
        return fmtDec(decRatio(cv.subtract(pv), s, pv.abs(), s, 100, d, m), d)
    }

    /** 達成率（実績 ÷ 目標 × 100）。cap（空でなければ）が上限（%）。目標が 0 なら null。上限は比べるだけ。 */
    @JvmStatic
    fun achievement(actual: String, target: String, cap: String, digits: Int, mode: Int): String? {
        try {
            return achievementImpl(actual, target, cap, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_ACHIEVEMENT, arrayOf<Any?>(actual, target, cap, digits, mode))
        }
    }

    private fun achievementImpl(actual: String, target: String, cap: String, digits: Int, mode: Int): String? {
        val a = parseDec(actual)
        val t = parseDec(target)
        val d = pDigits(digits)
        val m = pMode(mode)
        var capv: BigInteger? = null
        if (cap.isNotEmpty()) {
            val c = parseDec(cap)
            if (c.m.signum() < 0) throw HikariKitError.invalidMsg("上限が負です", RatioErrorCodes.NEGATIVE_VALUE)
            capv = divRoundNock(c.m, BigInteger.ONE, d - c.sc, m)
        }
        if (a.m.signum() < 0 || t.m.signum() < 0) throw HikariKitError.invalidMsg("実績・目標が負です", RatioErrorCodes.NEGATIVE_VALUE)
        if (t.m.signum() == 0) return null
        var v = decRatio(a.m, a.sc, t.m, t.sc, 100, d, m)
        if (capv != null && v > capv) v = capv
        return fmtAns(v, d)
    }

    /** 寄与度（各項目の増減 ÷ 分母 × 100）。kind 0 は前期の合計、1 は増減の合計が分母。分母が 0 なら null。 */
    @JvmStatic
    fun contribution(current: List<String>, previous: List<String>, kind: Int, digits: Int, mode: Int): List<String>? {
        try {
            return contributionImpl(current, previous, kind, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_CONTRIBUTION, arrayOf<Any?>(current, previous, kind, digits, mode))
        }
    }

    private fun contributionImpl(current: List<String>, previous: List<String>, kind: Int, digits: Int, mode: Int): List<String>? {
        val c = parseDlist(current)
        val p = parseDlist(previous)
        val k = needFlag(kind)
        val d = pDigits(digits)
        val m = pMode(mode)
        if (c.xs.size != p.xs.size) throw HikariKitError.invalidMsg("件数が違います", RatioErrorCodes.COUNT_MISMATCH)
        val out = ArrayList<String>()
        if (c.xs.isEmpty()) return out
        val s = maxOf(c.s, p.s)
        val cs = realign(c.xs, c.s, s)
        val ps = realign(p.xs, p.s, s)
        val cAll = sum(cs)
        val pAll = sum(ps)
        val den = if (k == 0) pAll else cAll.subtract(pAll)
        if (den.signum() == 0) return null
        for (i in cs.indices) out.add(fmtDec(decRatio(cs[i].subtract(ps[i]), s, den, s, 100, d, m), d))
        return out
    }

    /**
     * 前年比・前月比。表 [期, 値] の各行に、lag 期前の値と比べた [期, 値, lag 期前の値, 比（%）, 伸び率（%）] を返す。
     * 期は YYYY か YYYY-MM（どちらかにそろえる）。
     */
    @JvmStatic
    fun seriesChange(table: List<List<String>>, lag: Int, digits: Int, mode: Int): List<List<String>> {
        try {
            return seriesChangeImpl(table, lag, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_RATE_SERIES_CHANGE, arrayOf<Any?>(table, lag, digits, mode))
        }
    }

    private fun seriesChangeImpl(table: List<List<String>>, lag: Int, digits: Int, mode: Int): List<List<String>> {
        val rows = needRows(table)
        if (lag < 1 || lag > 1200) throw HikariKitError.invalidMsg("期数は 1〜1200 です", RatioErrorCodes.BAD_LAG)
        val d = pDigits(digits)
        val m = pMode(mode)
        for (r in rows) {
            if (r.size < 2) throw HikariKitError.invalidMsg("行の列が足りません", RatioErrorCodes.ROW_TOO_SHORT)
        }
        val keys = ArrayList<LongArray>()
        for (r in rows) keys.add(seriesKey(r[0]))
        val l: DList = colDec(rows, 1)
        val out = ArrayList<List<String>>()
        if (rows.isEmpty()) return out
        val kinds = HashSet<Long>()
        for (k in keys) kinds.add(k[0])
        if (kinds.size > 1) throw HikariKitError.invalidMsg("期の書き方がそろっていません", RatioErrorCodes.PERIOD_STYLE_MIXED)
        val pos = HashMap<Long, BigInteger>()
        for (i in rows.indices) {
            val idx = keys[i][1]
            if (pos.containsKey(idx)) throw HikariKitError.invalidMsg("同じ期が 2 回あります", RatioErrorCodes.DUPLICATE_PERIOD)
            pos[idx] = l.xs[i]
        }
        for (i in rows.indices) {
            val x = l.xs[i]
            val base = pos[keys[i][1] - lag]
            val name = rows[i][0]
            if (base == null) {
                out.add(arrayListOf(name, fmtDec(x, l.s), "", "", ""))
            } else if (base.signum() == 0) {
                out.add(arrayListOf(name, fmtDec(x, l.s), fmtDec(base, l.s), "", ""))
            } else {
                val ratio = decRatio(x, l.s, base, l.s, 100, d, m)
                val growth = decRatio(x.subtract(base), l.s, base.abs(), l.s, 100, d, m)
                out.add(arrayListOf(name, fmtDec(x, l.s), fmtDec(base, l.s), fmtDec(ratio, d), fmtDec(growth, d)))
            }
        }
        return out
    }
}
