package com.mileagetechno.hikarikit.ranking

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled
import com.mileagetechno.hikarikit.bizcore.Scaled.DList
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec
import com.mileagetechno.hikarikit.bizcore.Scaled.N_MAX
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
import com.mileagetechno.hikarikit.bizcore.Scaled.scaledDiv
import com.mileagetechno.hikarikit.bizcore.Scaled.sqrtRatioRound
import java.math.BigInteger

/** 順位づけ（ranking.rank.*）。順位・上位 n 件・百分位順位・偏差値。 */
object Rank {
    /** 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ INVALID。 */
    @JvmStatic
    internal fun colDec(rows: List<List<String>>, c: Int): DList {
        val ps = ArrayList<Dec>()
        for (r in rows) {
            if (r.size <= c) throw HikariKitError.invalidMsg("行の列が足りません", RankingErrorCodes.ROW_TOO_SHORT)
            ps.add(parseDec(r[c]))
        }
        if (ps.isEmpty()) return DList(ArrayList(), 0)
        var s = 0
        for (p in ps) s = maxOf(s, p.sc)
        val out = ArrayList<BigInteger>()
        for (p in ps) out.add(rescale(p.m, p.sc, s))
        return DList(out, s)
    }

    private fun need01(v: Int): Int {
        if (v < 0 || v > 1) throw HikariKitError.invalidMsg("0 か 1 です", ComErrorCodes.BAD_ENUM)
        return v
    }

    private fun needTies(v: Int): Int {
        if (v < 0 || v > 3) throw HikariKitError.invalidMsg("同順位の付け方は 0〜3 です", ComErrorCodes.BAD_ENUM)
        return v
    }

    /** 順位づけの並び（順位 1 が先頭）。同じ値は入力の順。 */
    @JvmStatic
    internal fun orderIdx(xs: List<BigInteger>, order: Int): List<Int> {
        val idx = ArrayList<Int>()
        for (i in xs.indices) idx.add(i)
        val desc = order == 0
        idx.sortWith(Comparator { p, q ->
            var c = xs[p].compareTo(xs[q])
            if (desc) c = -c
            if (c != 0) c else p.compareTo(q)
        })
        return idx
    }

    /** 各要素の順位（文字列）を入力の順に、並びと一緒に返す。 */
    private class Ranked(val out: Array<String?>, val idx: List<Int>)

    private fun ranks(xs: List<BigInteger>, order: Int, ties: Int): Ranked {
        val idx = orderIdx(xs, order)
        val out = arrayOfNulls<String>(xs.size)
        var pos = 0
        var dense = 0L
        while (pos < idx.size) {
            var q = pos
            while (q < idx.size && xs[idx[q]] == xs[idx[pos]]) q++
            dense++
            val k = q - pos
            for (t in pos until q) {
                val r: String
                if (ties == 0) {
                    r = (pos + 1L).toString()
                } else if (ties == 1) {
                    r = dense.toString()
                } else if (ties == 2) {
                    val v2 = 2L * (pos + 1) + k - 1
                    r = (v2 / 2).toString() + "." + (if (v2 % 2 != 0L) 5 else 0)
                } else {
                    r = (t + 1L).toString()
                }
                out[idx[t]] = r
            }
            pos = q
        }
        return Ranked(out, idx)
    }

    /** n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）と Σ(x−x0)。 */
    private fun ss(xs: List<BigInteger>): Array<BigInteger> {
        var t = BigInteger.ZERO
        var q = BigInteger.ZERO
        for (x in xs) {
            val r = x.subtract(xs[0])
            t = t.add(r)
            q = q.add(r.multiply(r))
        }
        return arrayOf(BigInteger.valueOf(xs.size.toLong()).multiply(q).subtract(t.multiply(t)), t)
    }

    /** 順位（order 0 は大きい順・1 は小さい順。ties 0〜3 は同順位の付け方）。 */
    @JvmStatic
    fun rank(values: List<String>, order: Int, ties: Int): List<String> {
        try {
            return rankImpl(values, order, ties)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_RANK_RANK, arrayOf<Any?>(values, order, ties))
        }
    }

    private fun rankImpl(values: List<String>, order: Int, ties: Int): List<String> {
        val l = parseDlist(values)
        val o = need01(order)
        val t = needTies(ties)
        return ranks(l.xs, o, t).out.map { it!! }
    }

    /** 表（名前, 値）に順位を付け、順位の順に並べて [名前, 値, 順位] を返す。 */
    @JvmStatic
    fun rankTable(table: List<List<String>>, order: Int, ties: Int): List<List<String>> {
        try {
            return rankTableImpl(table, order, ties)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_RANK_RANK_TABLE, arrayOf<Any?>(table, order, ties))
        }
    }

    private fun rankTableImpl(table: List<List<String>>, order: Int, ties: Int): List<List<String>> {
        val rows = needRows(table)
        val o = need01(order)
        val t = needTies(ties)
        val l = colDec(rows, 1)
        val rk = ranks(l.xs, o, t)
        val out = ArrayList<List<String>>()
        for (i in rk.idx) out.add(arrayListOf(rows[i][0], rows[i][1], rk.out[i]!!))
        return out
    }

    /** 上位 n 件 [順位, 名前, 値]。withTies なら n 件目と同じ値は含める。 */
    @JvmStatic
    fun topN(table: List<List<String>>, n: Int, order: Int, withTies: Boolean): List<List<String>> {
        try {
            return topNImpl(table, n, order, withTies)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_RANK_TOP_N, arrayOf<Any?>(table, n, order, withTies))
        }
    }

    private fun topNImpl(table: List<List<String>>, n: Int, order: Int, withTies: Boolean): List<List<String>> {
        val rows = needRows(table)
        if (n < 0) throw HikariKitError.invalidMsg("件数が負です", RankingErrorCodes.TOP_N_NEGATIVE)
        if (n > N_MAX) throw HikariKitError.range("件数が多すぎます", RankingErrorCodes.TOP_N_TOO_LARGE)
        val o = need01(order)
        val l = colDec(rows, 1)
        val rk = ranks(l.xs, o, 0)
        val out = ArrayList<List<String>>()
        if (n == 0 || rows.isEmpty()) return out
        var cut = minOf(n, rk.idx.size)
        if (withTies) {
            while (cut < rk.idx.size && l.xs[rk.idx[cut]] == l.xs[rk.idx[cut - 1]]) cut++
        }
        for (p in 0 until cut) {
            val i = rk.idx[p]
            out.add(arrayListOf(rk.out[i]!!, rows[i][0], rows[i][1]))
        }
        return out
    }

    /** 百分位順位（value より小さい値の割合。value が一覧に無い・2 件未満は null）。 */
    @JvmStatic
    fun percentRank(values: List<String>, value: String, digits: Int, mode: Int): String? {
        try {
            return percentRankImpl(values, value, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_RANK_PERCENT_RANK, arrayOf<Any?>(values, value, digits, mode))
        }
    }

    private fun percentRankImpl(values: List<String>, value: String, digits: Int, mode: Int): String? {
        val l = parseDlist(values)
        val v = parseDec(value)
        val d = pDigits(digits)
        val m = pMode(mode)
        val s2 = maxOf(l.s, v.sc)
        val xs2 = realign(l.xs, l.s, s2)
        val v2 = rescale(v.m, v.sc, s2)
        val n = xs2.size
        if (n < 2 || !xs2.contains(v2)) return null
        var less = 0L
        for (x in xs2) {
            if (x.compareTo(v2) < 0) less++
        }
        return fmtDec(
            scaledDiv(BigInteger.valueOf(less).multiply(BigInteger.valueOf(100)), BigInteger.valueOf(n - 1L), 0, d, m),
            d,
        )
    }

    /** 偏差値（平均 50・標準偏差 10。母標準偏差）。全部同じ値なら 50。 */
    @JvmStatic
    fun deviationScore(values: List<String>, digits: Int, mode: Int): List<String> {
        try {
            return deviationScoreImpl(values, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RankingErrorCodes.LOOK_RANK_DEVIATION_SCORE, arrayOf<Any?>(values, digits, mode))
        }
    }

    private fun deviationScoreImpl(values: List<String>, digits: Int, mode: Int): List<String> {
        val l = parseDlist(values)
        val d = pDigits(digits)
        val m = pMode(mode)
        val n = l.xs.size
        val out = ArrayList<String>()
        if (n == 0) return out
        val wt = ss(l.xs)
        val w = wt[0]
        val tt = wt[1]
        val base = BigInteger.valueOf(50).multiply(pow10(d))
        val bn = BigInteger.valueOf(n.toLong())
        for (x in l.xs) {
            if (w.signum() == 0) {
                out.add(fmtDec(base, d))
                continue
            }
            val dev = bn.multiply(x.subtract(l.xs[0])).subtract(tt)
            val v = sqrtRatioRound(dev.multiply(dev), w, d + 1, m)
            out.add(fmtAns(base.add(if (dev.signum() < 0) v.negate() else v), d))
        }
        return out
    }
}
