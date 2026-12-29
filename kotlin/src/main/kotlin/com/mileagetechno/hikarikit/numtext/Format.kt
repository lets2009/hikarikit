package com.mileagetechno.hikarikit.numtext

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import java.math.BigInteger

/** 固定小数・負の金額・万億の形・単位の書き出しと換算。 */
object Format {
    private val VALUE_LIMIT: BigInteger = BigInteger.TEN.pow(16)
    private val UNIT_FACTOR = longArrayOf(1L, 1000L, 10000L, 1000000L, 10000000L, 100000000L)

    private fun absDigits(v: Long): String = BigInteger.valueOf(v).abs().toString()

    /**
     * 固定小数（整数・小数点以下 scale 桁）を小数の文字列にする。scale は 0〜18（外は INVALID）。withComma なら整数部を 3 桁区切り。
     * -123450・scale 2・区切りあり → `-1,234.50`。
     */
    @JvmStatic
    fun fixed(value: Long, scale: Int, withComma: Boolean): String {
        try {
            return fixedImpl(value, scale, withComma)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_FORMAT_FIXED, arrayOf<Any?>(value, scale, withComma))
        }
    }

    private fun fixedImpl(value: Long, scale: Int, withComma: Boolean): String {
        Num.checkLongArg(value)
        if (scale < 0 || scale > 18) throw HikariKitError.invalidMsg("小数点以下の桁数が 0〜18 の外です", NumtextErrorCodes.SCALE_OUT_OF_RANGE)
        val str = absDigits(value).padStart(scale + 1, '0')
        var ip = if (scale > 0) str.substring(0, str.length - scale) else str
        val fp = if (scale > 0) str.substring(str.length - scale) else ""
        if (withComma) ip = Check.commas(ip)
        return (if (value < 0) "-" else "") + ip + (if (scale > 0) ".$fp" else "")
    }

    /** 負の金額の書き方（3 桁区切りつき）。style: 0 `-1,234`・1 `▲1,234`・2 `△1,234`・3 `(1,234)`。0 以上は符号なし。 */
    @JvmStatic
    fun negative(amount: Long, style: Int): String {
        try {
            return negativeImpl(amount, style)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_FORMAT_NEGATIVE, arrayOf<Any?>(amount, style))
        }
    }

    private fun negativeImpl(amount: Long, style: Int): String {
        Check.enumRange(style, 4)
        Num.checkLongArg(amount)
        val s = Check.commas(absDigits(amount))
        if (amount >= 0) return s
        return when (style) {
            0 -> "-$s"
            1 -> "▲$s"
            2 -> "△$s"
            else -> "($s)"
        }
    }

    /** `3億5,000万` の形にする。style: 0 そのまま・1 末尾に 円。絶対値が 1 京未満（外は RANGE）。 */
    @JvmStatic
    fun manOku(amount: Long, style: Int): String {
        try {
            return manOkuImpl(amount, style)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_FORMAT_MAN_OKU, arrayOf<Any?>(amount, style))
        }
    }

    private fun manOkuImpl(amount: Long, style: Int): String {
        Check.enumRange(style, 2)
        Num.checkLongArg(amount)
        val a = Math.abs(amount)
        if (BigInteger.valueOf(a) >= VALUE_LIMIT) throw HikariKitError.range("範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE)
        val vals = longArrayOf(a / 1000000000000L, a / 100000000L % 10000L, a / 10000L % 10000L, a % 10000L)
        val units = arrayOf("兆", "億", "万", "")
        val sb = StringBuilder()
        for (i in 0 until 4) if (vals[i] != 0L) sb.append(Check.commas(vals[i].toString())).append(units[i])
        var s = if (sb.isEmpty()) "0" else sb.toString()
        if (style == 1) s += "円"
        return (if (amount < 0) "-" else "") + s
    }

    /**
     * 金額（円）を千円・万円などの単位にする（結果は小数点以下 scale 桁の固定小数）。unit: 0 円・1 千円・2 万円・3 百万円・4 千万円・5 億円。
     * |amount| が 10^15 以上・結果が 10^18 以上は RANGE。途中の最大は 10^15 × 10^9。
     */
    @JvmStatic
    fun toUnit(amount: Long, unit: Int, scale: Int, rounding: Int): Long {
        try {
            return toUnitImpl(amount, unit, scale, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_FORMAT_TO_UNIT, arrayOf<Any?>(amount, unit, scale, rounding))
        }
    }

    private fun toUnitImpl(amount: Long, unit: Int, scale: Int, rounding: Int): Long {
        Check.enumRange(unit, 6)
        Check.mode(rounding)
        Num.checkLongArg(amount)
        if (scale < 0 || scale > 9) throw HikariKitError.invalidMsg("小数点以下の桁数が 0〜9 の外です", BizcoreErrorCodes.BAD_DIGITS)
        val a = BigInteger.valueOf(amount)
        if (a.abs() >= Check.AMOUNT_LIMIT) throw HikariKitError.range("金額が範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE)
        val v = Num.roundDiv(a.multiply(Num.pow10(scale)), BigInteger.valueOf(UNIT_FACTOR[unit]), rounding)
        if (v.abs() >= Check.FIXED_LIMIT) throw HikariKitError.range("結果が範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE)
        return v.toLong()
    }

    /** 単位つきの固定小数（value・小数点以下 scale 桁）を円にする。toUnit の逆。|value| が 10^18 以上・結果が 10^15 以上は RANGE。 */
    @JvmStatic
    fun fromUnit(value: Long, scale: Int, unit: Int, rounding: Int): Long {
        try {
            return fromUnitImpl(value, scale, unit, rounding)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_FORMAT_FROM_UNIT, arrayOf<Any?>(value, scale, unit, rounding))
        }
    }

    private fun fromUnitImpl(value: Long, scale: Int, unit: Int, rounding: Int): Long {
        Check.enumRange(unit, 6)
        Check.mode(rounding)
        Num.checkLongArg(value)
        if (scale < 0 || scale > 9) throw HikariKitError.invalidMsg("小数点以下の桁数が 0〜9 の外です", BizcoreErrorCodes.BAD_DIGITS)
        val a = BigInteger.valueOf(value)
        if (a.abs() >= Check.FIXED_LIMIT) throw HikariKitError.range("値が範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE)
        val v = Num.roundDiv(a.multiply(BigInteger.valueOf(UNIT_FACTOR[unit])), Num.pow10(scale), rounding)
        if (v.abs() >= Check.AMOUNT_LIMIT) throw HikariKitError.range("結果が範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE)
        return v.toLong()
    }
}
