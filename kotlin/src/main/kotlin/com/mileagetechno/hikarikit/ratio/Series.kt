package com.mileagetechno.hikarikit.ratio

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled.N_MAX
import com.mileagetechno.hikarikit.bizcore.Scaled.divRound
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns
import com.mileagetechno.hikarikit.bizcore.Scaled.fmtDec
import com.mileagetechno.hikarikit.bizcore.Scaled.pDigits
import com.mileagetechno.hikarikit.bizcore.Scaled.pMode
import com.mileagetechno.hikarikit.bizcore.Scaled.parseDlist
import com.mileagetechno.hikarikit.ratio.RatioUtil.decRatio
import com.mileagetechno.hikarikit.ratio.RatioUtil.needFlag
import com.mileagetechno.hikarikit.ratio.RatioUtil.sum
import java.math.BigInteger

/** 時系列（ratio.series.*）。移動平均・累計・累計構成比・指数。 */
object Series {
    /** 移動平均。window 件の窓。partial 0 は窓がそろうまで空、1 は足りない分だけで平均する。 */
    @JvmStatic
    fun movingAverage(values: List<String>, window: Int, partial: Int, digits: Int, mode: Int): List<String> {
        try {
            return movingAverageImpl(values, window, partial, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_SERIES_MOVING_AVERAGE, arrayOf<Any?>(values, window, partial, digits, mode))
        }
    }

    private fun movingAverageImpl(values: List<String>, window: Int, partial: Int, digits: Int, mode: Int): List<String> {
        val l = parseDlist(values)
        if (window < 1 || window > N_MAX) throw HikariKitError.invalidMsg("窓は 1〜100000 です", RatioErrorCodes.BAD_WINDOW)
        val pt = needFlag(partial)
        val d = pDigits(digits)
        val m = pMode(mode)
        val n = l.xs.size
        val pre = Array<BigInteger>(n + 1) { BigInteger.ZERO }
        for (i in 0 until n) pre[i + 1] = pre[i].add(l.xs[i])
        val out = ArrayList<String>()
        for (i in 0 until n) {
            val lo = maxOf(0, i - window + 1)
            val cnt = i - lo + 1
            if (cnt < window && pt == 0) {
                out.add("")
            } else {
                out.add(fmtDec(divRound(pre[i + 1].subtract(pre[lo]), BigInteger.valueOf(cnt.toLong()), d - l.s, m), d))
            }
        }
        return out
    }

    /** 累計。答えが 64 ビットを超えたら RANGE。 */
    @JvmStatic
    fun cumulative(values: List<String>): List<String> {
        try {
            return cumulativeImpl(values)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_SERIES_CUMULATIVE, arrayOf<Any?>(values))
        }
    }

    private fun cumulativeImpl(values: List<String>): List<String> {
        val l = parseDlist(values)
        val out = ArrayList<String>()
        var t = BigInteger.ZERO
        for (x in l.xs) {
            t = t.add(x)
            out.add(fmtAns(t, l.s))
        }
        return out
    }

    /** 累計構成比（累計 ÷ 合計 × 100）。合計が 0 なら null。 */
    @JvmStatic
    fun cumulativeShare(values: List<String>, digits: Int, mode: Int): List<String>? {
        try {
            return cumulativeShareImpl(values, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_SERIES_CUMULATIVE_SHARE, arrayOf<Any?>(values, digits, mode))
        }
    }

    private fun cumulativeShareImpl(values: List<String>, digits: Int, mode: Int): List<String>? {
        val l = parseDlist(values)
        val d = pDigits(digits)
        val m = pMode(mode)
        val out = ArrayList<String>()
        if (l.xs.isEmpty()) return out
        val total = sum(l.xs)
        if (total.signum() == 0) return null
        var t = BigInteger.ZERO
        for (x in l.xs) {
            t = t.add(x)
            out.add(fmtDec(decRatio(t, l.s, total, l.s, 100, d, m), d))
        }
        return out
    }

    /** 指数（基準の位置（1 始まり）の値を 100 とした各値）。基準が 0 なら null。 */
    @JvmStatic
    fun index(values: List<String>, basePos: Int, digits: Int, mode: Int): List<String>? {
        try {
            return indexImpl(values, basePos, digits, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_SERIES_INDEX, arrayOf<Any?>(values, basePos, digits, mode))
        }
    }

    private fun indexImpl(values: List<String>, basePos: Int, digits: Int, mode: Int): List<String>? {
        val l = parseDlist(values)
        if (basePos < 1) throw HikariKitError.invalidMsg("基準の位置は 1 以上です", RatioErrorCodes.BAD_BASE_POSITION)
        val d = pDigits(digits)
        val m = pMode(mode)
        if (basePos > l.xs.size) throw HikariKitError.invalidMsg("基準の位置が件数を超えています", RatioErrorCodes.BAD_BASE_POSITION)
        val base = l.xs[basePos - 1]
        if (base.signum() == 0) return null
        val out = ArrayList<String>()
        for (x in l.xs) out.add(fmtDec(decRatio(x, l.s, base, l.s, 100, d, m), d))
        return out
    }
}
