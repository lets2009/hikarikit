package com.mileagetechno.hikarikit.stats

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import com.mileagetechno.hikarikit.bizcore.Scaled
import com.mileagetechno.hikarikit.bizcore.Scaled.ck
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtDec
import com.mileagetechno.hikarikit.bizcore.Scaled.pDigits
import com.mileagetechno.hikarikit.bizcore.Scaled.pMode
import com.mileagetechno.hikarikit.bizcore.Scaled.parseDec
import com.mileagetechno.hikarikit.bizcore.Scaled.parseDlist
import com.mileagetechno.hikarikit.bizcore.Scaled.pow10
import com.mileagetechno.hikarikit.bizcore.Scaled.scaledDiv
import com.mileagetechno.hikarikit.bizcore.Scaled.sqrtRatioRound
import java.math.BigInteger

/**
 * 基本の統計（stats.basic.*）。値の一覧は小数の文字列のリスト（空のリストは 0 件）。
 * 小数は文字列（`12.345` の形）で受け渡し、浮動小数点を使わない。
 */
object Stats {
    private val TWO: BigInteger = BigInteger.valueOf(2)

    private fun big(v: Long): BigInteger = BigInteger.valueOf(v)

    private fun modeCounts(xs: List<BigInteger>): Map<BigInteger, Int> {
        val cnt = HashMap<BigInteger, Int>()
        for (x in xs) {
            val c = cnt[x]
            cnt[x] = if (c == null) 1 else c + 1
        }
        return cnt
    }

    /** 分子と分母（有理数）。 */
    private class Rat(val num: BigInteger, val den: BigInteger)

    /** 昇順の ys（整数）の k 番目（1 始まり。範囲の外は端の値）。 */
    private fun xAt(ys: List<BigInteger>, k: Long): BigInteger {
        val n = ys.size
        if (k < 1) return ys[0]
        if (k > n) return ys[n - 1]
        return ys[(k - 1).toInt()]
    }

    /** 昇順の ys の p=a/b 分位を有理数で返す。方法 1〜9 は Hyndman & Fan (1996)。 */
    private fun quantileRat(ys: List<BigInteger>, a: Long, b: Long, method: Int): Rat {
        val n = ys.size.toLong()
        if (method == 1) {
            val j = Math.floorDiv(n * a + b - 1, b)
            return Rat(xAt(ys, j), BigInteger.ONE)
        }
        if (method == 2) {
            val na = n * a
            if (Math.floorMod(na, b) == 0L) {
                val j = Math.floorDiv(na, b)
                return Rat(xAt(ys, j).add(xAt(ys, j + 1)), TWO)
            }
            return Rat(xAt(ys, Math.floorDiv(na + b - 1, b)), BigInteger.ONE)
        }
        if (method == 3) {
            val h = 2 * n * a - b
            val d2 = 2 * b
            val j = Math.floorDiv(h, d2)
            val r = Math.floorMod(h, d2)
            val gamma0 = r == 0L && Math.floorMod(j, 2L) == 0L
            return Rat(if (gamma0) xAt(ys, j) else xAt(ys, j + 1), BigInteger.ONE)
        }
        val na = n * a
        val h: Long
        val dn: Long
        when (method) {
            4 -> {
                h = na
                dn = b
            }
            5 -> {
                h = 2 * na + b
                dn = 2 * b
            }
            6 -> {
                h = (n + 1) * a
                dn = b
            }
            7 -> {
                h = (n - 1) * a + b
                dn = b
            }
            8 -> {
                h = (3 * n + 1) * a + b
                dn = 3 * b
            }
            else -> {
                h = (8 * n + 2) * a + 3 * b
                dn = 8 * b
            }
        }
        val j = Math.floorDiv(h, dn)
        val r = Math.floorMod(h, dn)
        return Rat(xAt(ys, j).multiply(big(dn - r)).add(xAt(ys, j + 1).multiply(big(r))), big(dn))
    }

    /** 分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ {分子, 分母}。 */
    private fun parseP(p: String): LongArray {
        val d = parseDec(p)
        if (d.sc > 4 || d.m.signum() < 0 || d.m.compareTo(BigInteger.TEN.pow(d.sc)) > 0) {
            throw HikariKitError.invalidMsg("位置は 0〜1（小数点以下 4 桁まで）です", StatsErrorCodes.BAD_QUANTILE_POSITION)
        }
        return longArrayOf(d.m.toLong(), BigInteger.TEN.pow(d.sc).toLong())
    }

    private fun needMethod(method: Int): Int {
        if (method < 1 || method > 9) throw HikariKitError.invalidMsg("方法は 1〜9 です", ComErrorCodes.BAD_ENUM)
        return method
    }

    private fun needFlag(v: Int): Int {
        if (v < 0 || v > 1) throw HikariKitError.invalidMsg("0 か 1 です", ComErrorCodes.BAD_ENUM)
        return v
    }

    private fun total(xs: List<BigInteger>): BigInteger {
        var t = BigInteger.ZERO
        for (x in xs) t = t.add(x)
        return t
    }

    /** n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）。 */
    private fun ss(xs: List<BigInteger>): BigInteger {
        val n = xs.size
        var t = BigInteger.ZERO
        var q = BigInteger.ZERO
        for (x in xs) {
            val r = x.subtract(xs[0])
            t = t.add(r)
            q = q.add(r.multiply(r))
        }
        return big(n.toLong()).multiply(q).subtract(t.multiply(t))
    }

    private fun varDen(n: Long, kind: Int): BigInteger = if (kind == 0) big(n * n) else big(n * (n - 1))

    private fun sorted(xs: List<BigInteger>): List<BigInteger> = ArrayList(xs).also { it.sort() }

    /** 件数。 */
    @JvmStatic
    fun count(values: List<String>): Long = try {
        countImpl(values)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_COUNT, arrayOf<Any?>(values))
    }

    private fun countImpl(values: List<String>): Long = parseDlist(values).xs.size.toLong()

    /** 合計（答えが 64 ビットを超えたら RANGE）。 */
    @JvmStatic
    fun sum(values: List<String>): String {
        try {
            return sumImpl(values)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_SUM, arrayOf<Any?>(values))
        }
    }

    private fun sumImpl(values: List<String>): String {
        val l = parseDlist(values)
        return fmtAns(total(l.xs), l.s)
    }

    /** 最小値。値が無ければ null。 */
    @JvmStatic
    fun min(values: List<String>): String? {
        try {
            return minImpl(values)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_MIN, arrayOf<Any?>(values))
        }
    }

    private fun minImpl(values: List<String>): String? {
        val l = parseDlist(values)
        if (l.xs.isEmpty()) return null
        return fmtDec(l.xs.minOrNull()!!, l.s)
    }

    /** 最大値。値が無ければ null。 */
    @JvmStatic
    fun max(values: List<String>): String? {
        try {
            return maxImpl(values)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_MAX, arrayOf<Any?>(values))
        }
    }

    private fun maxImpl(values: List<String>): String? {
        val l = parseDlist(values)
        if (l.xs.isEmpty()) return null
        return fmtDec(l.xs.maxOrNull()!!, l.s)
    }

    /** 範囲（最大 − 最小）。値が無ければ null。 */
    @JvmStatic
    fun range(values: List<String>): String? {
        try {
            return rangeImpl(values)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_RANGE, arrayOf<Any?>(values))
        }
    }

    private fun rangeImpl(values: List<String>): String? {
        val l = parseDlist(values)
        if (l.xs.isEmpty()) return null
        return fmtDec(l.xs.maxOrNull()!!.subtract(l.xs.minOrNull()!!), l.s)
    }

    /** 平均。値が無ければ null。 */
    @JvmStatic
    fun mean(values: List<String>, digits: Int, mode: Int): String? {
        try {
            return meanImpl(values, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_MEAN, arrayOf<Any?>(values, digits, mode))
        }
    }

    private fun meanImpl(values: List<String>, digits: Int, mode: Int): String? {
        val l = parseDlist(values)
        val d = pDigits(digits)
        val m = pMode(mode)
        if (l.xs.isEmpty()) return null
        return fmtDec(scaledDiv(total(l.xs), big(l.xs.size.toLong()), l.s, d, m), d)
    }

    /** 中央値。値が無ければ null。 */
    @JvmStatic
    fun median(values: List<String>, digits: Int, mode: Int): String? {
        try {
            return medianImpl(values, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_MEDIAN, arrayOf<Any?>(values, digits, mode))
        }
    }

    private fun medianImpl(values: List<String>, digits: Int, mode: Int): String? {
        val l = parseDlist(values)
        val d = pDigits(digits)
        val m = pMode(mode)
        if (l.xs.isEmpty()) return null
        val ys = sorted(l.xs)
        val n = ys.size
        if (n % 2 == 1) return fmtDec(scaledDiv(ys[n / 2], BigInteger.ONE, l.s, d, m), d)
        return fmtDec(scaledDiv(ys[n / 2 - 1].add(ys[n / 2]), TWO, l.s, d, m), d)
    }

    private fun modeCands(xs: List<BigInteger>): List<BigInteger>? {
        val cnt = modeCounts(xs)
        val mx = cnt.values.maxOrNull()!!
        if (mx == 1) return null
        val cands = ArrayList<BigInteger>()
        for ((k, v) in cnt) {
            if (v == mx) cands.add(k)
        }
        cands.sort()
        return cands
    }

    /** 最頻値（tie 0 は小さい方、1 は大きい方）。全部が 1 回ずつなら null。 */
    @JvmStatic
    fun mode(values: List<String>, tie: Int): String? {
        try {
            return modeImpl(values, tie)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_MODE, arrayOf<Any?>(values, tie))
        }
    }

    private fun modeImpl(values: List<String>, tie: Int): String? {
        val l = parseDlist(values)
        val t = needFlag(tie)
        if (l.xs.isEmpty()) return null
        val cands = modeCands(l.xs) ?: return null
        return fmtDec(if (t == 0) cands[0] else cands[cands.size - 1], l.s)
    }

    /** 最頻値の一覧（昇順）。全部が 1 回ずつなら null。 */
    @JvmStatic
    fun modes(values: List<String>): List<String>? {
        try {
            return modesImpl(values)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_MODES, arrayOf<Any?>(values))
        }
    }

    private fun modesImpl(values: List<String>): List<String>? {
        val l = parseDlist(values)
        if (l.xs.isEmpty()) return null
        val cands = modeCands(l.xs) ?: return null
        return cands.map { fmtDec(it, l.s) }
    }

    /** 分位（方法 1〜9）。p は 0〜1 の小数（小数点以下 4 桁まで）。値が無ければ null。 */
    @JvmStatic
    fun quantile(values: List<String>, p: String, method: Int, digits: Int, mode: Int): String? {
        try {
            return quantileImpl(values, p, method, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_QUANTILE, arrayOf<Any?>(values, p, method, digits, mode))
        }
    }

    private fun quantileImpl(values: List<String>, p: String, method: Int, digits: Int, mode: Int): String? {
        val l = parseDlist(values)
        val pr = parseP(p)
        val meth = needMethod(method)
        val d = pDigits(digits)
        val m = pMode(mode)
        if (l.xs.isEmpty()) return null
        val q = quantileRat(sorted(l.xs), pr[0], pr[1], meth)
        return fmtDec(scaledDiv(q.num, q.den, l.s, d, m), d)
    }

    /** 四分位範囲（第 3 四分位 − 第 1 四分位）。値が無ければ null。 */
    @JvmStatic
    fun iqr(values: List<String>, method: Int, digits: Int, mode: Int): String? {
        try {
            return iqrImpl(values, method, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_IQR, arrayOf<Any?>(values, method, digits, mode))
        }
    }

    private fun iqrImpl(values: List<String>, method: Int, digits: Int, mode: Int): String? {
        val l = parseDlist(values)
        val meth = needMethod(method)
        val d = pDigits(digits)
        val m = pMode(mode)
        if (l.xs.isEmpty()) return null
        val ys = sorted(l.xs)
        val q1 = quantileRat(ys, 1, 4, meth)
        val q3 = quantileRat(ys, 3, 4, meth)
        val num = q3.num.multiply(q1.den).subtract(q1.num.multiply(q3.den))
        return fmtDec(scaledDiv(num, q1.den.multiply(q3.den), l.s, d, m), d)
    }

    /** 分散（kind 0 は母分散、1 は不偏分散）。 */
    @JvmStatic
    fun variance(values: List<String>, kind: Int, digits: Int, mode: Int): String? {
        try {
            return varianceImpl(values, kind, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_VARIANCE, arrayOf<Any?>(values, kind, digits, mode))
        }
    }

    private fun varianceImpl(values: List<String>, kind: Int, digits: Int, mode: Int): String? {
        val l = parseDlist(values)
        val k = needFlag(kind)
        val d = pDigits(digits)
        val m = pMode(mode)
        val n = l.xs.size
        if (n == 0 || (k == 1 && n < 2)) return null
        val w = ss(l.xs)
        return fmtDec(scaledDiv(w, varDen(n.toLong(), k), 2 * l.s, d, m), d)
    }

    /** 標準偏差（kind 0 は母集団、1 は不偏）。 */
    @JvmStatic
    fun stddev(values: List<String>, kind: Int, digits: Int, mode: Int): String? {
        try {
            return stddevImpl(values, kind, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_STDDEV, arrayOf<Any?>(values, kind, digits, mode))
        }
    }

    private fun stddevImpl(values: List<String>, kind: Int, digits: Int, mode: Int): String? {
        val l = parseDlist(values)
        val k = needFlag(kind)
        val d = pDigits(digits)
        val m = pMode(mode)
        val n = l.xs.size
        if (n == 0 || (k == 1 && n < 2)) return null
        val w = ss(l.xs)
        return fmtDec(sqrtRatioRound(w, varDen(n.toLong(), k).multiply(pow10(2 * l.s)), d, m), d)
    }

    /** 共分散。件数が違えば INVALID。 */
    @JvmStatic
    fun covariance(xsIn: List<String>, ysIn: List<String>, kind: Int, digits: Int, mode: Int): String? {
        try {
            return covarianceImpl(xsIn, ysIn, kind, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_COVARIANCE, arrayOf<Any?>(xsIn, ysIn, kind, digits, mode))
        }
    }

    private fun covarianceImpl(xsIn: List<String>, ysIn: List<String>, kind: Int, digits: Int, mode: Int): String? {
        val x = parseDlist(xsIn)
        val y = parseDlist(ysIn)
        val k = needFlag(kind)
        val d = pDigits(digits)
        val m = pMode(mode)
        if (x.xs.size != y.xs.size) throw HikariKitError.invalidMsg("件数が違います", StatsErrorCodes.COUNT_MISMATCH)
        val n = x.xs.size
        if (n == 0 || (k == 1 && n < 2)) return null
        var tx = BigInteger.ZERO
        var ty = BigInteger.ZERO
        var q = BigInteger.ZERO
        for (i in 0 until n) {
            val rx = x.xs[i].subtract(x.xs[0])
            val ry = y.xs[i].subtract(y.xs[0])
            tx = tx.add(rx)
            ty = ty.add(ry)
            q = q.add(rx.multiply(ry))
        }
        val num = big(n.toLong()).multiply(q).subtract(tx.multiply(ty))
        return fmtDec(scaledDiv(num, varDen(n.toLong(), k), x.s + y.s, d, m), d)
    }

    /** 加重平均。重みの合計が 0 なら null。 */
    @JvmStatic
    fun weightedMean(values: List<String>, weights: List<String>, digits: Int, mode: Int): String? {
        try {
            return weightedMeanImpl(values, weights, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_WEIGHTED_MEAN, arrayOf<Any?>(values, weights, digits, mode))
        }
    }

    private fun weightedMeanImpl(values: List<String>, weights: List<String>, digits: Int, mode: Int): String? {
        val x = parseDlist(values)
        val w = parseDlist(weights)
        val d = pDigits(digits)
        val m = pMode(mode)
        if (x.xs.size != w.xs.size) throw HikariKitError.invalidMsg("件数が違います", StatsErrorCodes.COUNT_MISMATCH)
        for (v in w.xs) {
            if (v.signum() < 0) throw HikariKitError.invalidMsg("重みが負です", StatsErrorCodes.NEGATIVE_WEIGHT)
        }
        if (x.xs.isEmpty()) return null
        var num = BigInteger.ZERO
        for (i in x.xs.indices) num = num.add(x.xs[i].multiply(w.xs[i]))
        val tw = total(w.xs)
        if (tw.signum() == 0) return null
        return fmtDec(scaledDiv(num, tw, x.s, d, m), d)
    }

    /** 平方根。負の値は INVALID。 */
    @JvmStatic
    fun sqrt(value: String, digits: Int, mode: Int): String {
        try {
            return sqrtImpl(value, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_SQRT, arrayOf<Any?>(value, digits, mode))
        }
    }

    private fun sqrtImpl(value: String, digits: Int, mode: Int): String {
        val v = parseDec(value)
        val d = pDigits(digits)
        val m = pMode(mode)
        if (v.m.signum() < 0) throw HikariKitError.invalidMsg("負の値の平方根です", BizcoreErrorCodes.NEGATIVE_SQRT)
        return fmtDec(sqrtRatioRound(v.m, pow10(v.sc), d, m), d)
    }

    /** 端数処理（小数点以下 digits 桁に）。 */
    @JvmStatic
    fun round(value: String, digits: Int, mode: Int): String {
        try {
            return roundImpl(value, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, StatsErrorCodes.LOOK_BASIC_ROUND, arrayOf<Any?>(value, digits, mode))
        }
    }

    private fun roundImpl(value: String, digits: Int, mode: Int): String {
        val v = parseDec(value)
        val d = pDigits(digits)
        val m = pMode(mode)
        if (d >= v.sc) return fmtDec(ck(v.m.multiply(pow10(d - v.sc))), d)
        return fmtDec(Num.roundDiv(v.m, pow10(v.sc - d), m), d)
    }
}
