package com.mileagetechno.hikarikit.numtext

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import java.math.BigInteger

/** 固定小数の桁数を変える。 */
object Fixed {
    /**
     * 固定小数の桁数を変える。桁を減らすときだけ端数処理。|value|・結果が 10^18 以上は RANGE。途中の最大は 10^18 × 10^18。
     * value は固定小数の整数、fromScale は今の小数点以下の桁数（0〜18）、toScale は変えたあとの桁数（0〜18）。
     */
    @JvmStatic
    fun rescale(value: Long, fromScale: Int, toScale: Int, rounding: Int): Long {
        try {
            return rescaleImpl(value, fromScale, toScale, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_FIXED_RESCALE, arrayOf<Any?>(value, fromScale, toScale, rounding))
        }
    }

    private fun rescaleImpl(value: Long, fromScale: Int, toScale: Int, rounding: Int): Long {
        Check.mode(rounding)
        Num.checkLongArg(value)
        if (fromScale < 0 || fromScale > 18 || toScale < 0 || toScale > 18) throw HikariKitError.invalidMsg("小数点以下の桁数が 0〜18 の外です", NumtextErrorCodes.SCALE_OUT_OF_RANGE)
        val a = BigInteger.valueOf(value)
        if (a.abs() >= Check.FIXED_LIMIT) throw HikariKitError.range("値が範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE)
        val v = if (toScale >= fromScale) a.multiply(Num.pow10(toScale - fromScale)) else Num.roundDiv(a, Num.pow10(fromScale - toScale), rounding)
        if (v.abs() >= Check.FIXED_LIMIT) throw HikariKitError.range("結果が範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE)
        return v.toLong()
    }
}
