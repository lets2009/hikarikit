package com.mileagetechno.hikarikit.aggregate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns
import com.mileagetechno.hikarikit.bizcore.Scaled.parseDec
import com.mileagetechno.hikarikit.bizcore.Scaled.parseDlist
import com.mileagetechno.hikarikit.bizcore.Scaled.realign
import com.mileagetechno.hikarikit.bizcore.Scaled.rescale
import com.mileagetechno.hikarikit.bizcore.Scaled.sDec
import com.mileagetechno.hikarikit.bizcore.Spec
import java.math.BigInteger

/** 度数分布（aggregate.histogram.*）。 */
object Histogram {
    private const val HIST_MAX = 10000
    private val KNOWN = listOf("width", "start", "right")

    /** 階級の番号。right 0 は [下限, 上限)、1 は (下限, 上限]。 */
    private fun classIndex(x: BigInteger, w: BigInteger, st: BigInteger, right: Int): BigInteger {
        val q = x.subtract(st)
        if (right == 0) return Num.floorDiv(q, w)
        return Num.floorDiv(q.negate(), w).negate().subtract(BigInteger.ONE)
    }

    /** 度数分布 [下限, 上限, 件数]（空の階級も補う）。階級が 10,000 を超えたら RANGE。 */
    @JvmStatic
    fun bins(values: List<String>, spec: String): List<List<String>> {
        try {
            return binsImpl(values, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_HISTOGRAM_BINS, arrayOf<Any?>(values, spec))
        }
    }

    private fun binsImpl(values: List<String>, spec: String): List<List<String>> {
        val l = parseDlist(values)
        val sp = Spec.parse(spec, KNOWN, listOf("width"))
        val w0 = sDec(sp, "width")
        val s0 = if (sp.containsKey("start")) sDec(sp, "start") else Dec(BigInteger.ZERO, 0)
        val right = Spec.specInt(sp, "right", 0L, 1L, 0L).toInt()
        if (w0.m.signum() <= 0) throw HikariKitError.invalid("width", "階級の幅は正です", AggregateErrorCodes.BAD_CLASS_WIDTH)
        val out = ArrayList<List<String>>()
        if (l.xs.isEmpty()) return out
        val sh = maxOf(l.s, maxOf(w0.sc, s0.sc))
        val xs2 = realign(l.xs, l.s, sh)
        val w = rescale(w0.m, w0.sc, sh)
        val st = rescale(s0.m, s0.sc, sh)
        val ks = ArrayList<BigInteger>()
        var k0: BigInteger? = null
        var k1: BigInteger? = null
        for (x in xs2) {
            val k = classIndex(x, w, st, right)
            ks.add(k)
            k0 = if (k0 == null || k < k0) k else k0
            k1 = if (k1 == null || k > k1) k else k1
        }
        val lo0 = k0!!
        val hi1 = k1!!
        if (hi1.subtract(lo0).add(BigInteger.ONE) > BigInteger.valueOf(HIST_MAX.toLong())) {
            throw HikariKitError.range("階級が多すぎます", AggregateErrorCodes.TOO_MANY_CLASSES)
        }
        val cnt = HashMap<BigInteger, Int>()
        for (k in ks) {
            val c = cnt[k]
            cnt[k] = if (c == null) 1 else c + 1
        }
        var k = lo0
        while (k <= hi1) {
            val lo = st.add(k.multiply(w))
            val c = cnt[k]
            out.add(arrayListOf(fmtAns(lo, sh), fmtAns(lo.add(w), sh), (c ?: 0).toString()))
            k = k.add(BigInteger.ONE)
        }
        return out
    }

    /** 値 value の階級 [下限, 上限]。 */
    @JvmStatic
    fun classOf(value: String, width: String, start: String, right: Int): List<String> {
        try {
            return classOfImpl(value, width, start, right)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_HISTOGRAM_CLASS_OF, arrayOf<Any?>(value, width, start, right))
        }
    }

    private fun classOfImpl(value: String, width: String, start: String, right: Int): List<String> {
        val v = parseDec(value)
        val w0 = parseDec(width)
        val s0 = parseDec(start)
        if (right < 0 || right > 1) throw HikariKitError.invalidMsg("right は 0 か 1 です", ComErrorCodes.BAD_ENUM)
        if (w0.m.signum() <= 0) throw HikariKitError.invalidMsg("階級の幅は正です", AggregateErrorCodes.BAD_CLASS_WIDTH)
        val sh = maxOf(v.sc, maxOf(w0.sc, s0.sc))
        val x = rescale(v.m, v.sc, sh)
        val w = rescale(w0.m, w0.sc, sh)
        val st = rescale(s0.m, s0.sc, sh)
        val k = classIndex(x, w, st, right)
        val lo = st.add(k.multiply(w))
        return arrayListOf(fmtAns(lo, sh), fmtAns(lo.add(w), sh))
    }
}
