package com.mileagetechno.hikarikit.migrate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_DIGITS
import com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_LEN
import java.math.BigInteger

/** 項目の値の変換: 空・真偽・数のゆれの読み取り、桁数・文字数・型の範囲への収め方、文字列の切り出し（関数 id `migrate.value.*`）。 */
object MigrateValue {
    private fun needMode4(m: Int) {
        if (m < 0 || m > 3) throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM)
    }

    /** 空のゆれ（空・NULL・-・n/a など）かどうか調べる。 */
    @JvmStatic
    fun isBlank(t: String): Boolean = MigrateCore.isBlank(t)

    /** 真偽のゆれ（1・Y・有・○ など）を真偽にする。空のゆれなら null。 */
    @JvmStatic
    fun parseBool(t: String): Boolean? = try {
        parseBoolImpl(t)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_PARSE_BOOL, arrayOf<Any?>(t))
    }

    private fun parseBoolImpl(t: String): Boolean? = MigrateCore.parseBool(t)

    /** 数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする。mode 0 そのまま・1 整数だけ・2 末尾の 0 を落とす。 */
    @JvmStatic
    fun parseNumber(t: String, mode: Int): String {
        try {
            return parseNumberImpl(t, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_PARSE_NUMBER, arrayOf<Any?>(t, mode))
        }
    }

    private fun parseNumberImpl(t: String, mode: Int): String {
        if (mode < 0 || mode > 2) throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM)
        val d = MigrateCore.readNumber(t, mode)
        return MigrateCore.fmtDec(d.v, d.s)
    }

    /** 小数点以下の桁数をそろえる（端数処理を選ぶ）。 */
    @JvmStatic
    fun setScale(t: String, scale: Int, mode: Int): String {
        try {
            return setScaleImpl(t, scale, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_SET_SCALE, arrayOf<Any?>(t, scale, mode))
        }
    }

    private fun setScaleImpl(t: String, scale: Int, mode: Int): String {
        if (scale < 0 || scale > 18) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT)
        needMode4(mode)
        val d = MigrateCore.readNumber(t, 0)
        val r = MigrateCore.rescale(d.v, d.s, scale, mode)
        if (MigrateCore.ndigits(r) > MAX_DIGITS) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.NUMBER_TOO_LONG)
        return MigrateCore.fmtDec(r, scale)
    }

    /** DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り）。 */
    @JvmStatic
    fun fitDecimal(t: String, prec: Int, scale: Int, mode: Int): String {
        try {
            return fitDecimalImpl(t, prec, scale, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_FIT_DECIMAL, arrayOf<Any?>(t, prec, scale, mode))
        }
    }

    private fun fitDecimalImpl(t: String, prec: Int, scale: Int, mode: Int): String {
        if (prec < 1 || prec > MAX_DIGITS || scale < 0 || scale > prec) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT)
        needMode4(mode)
        val d = MigrateCore.readNumber(t, 0)
        val r = MigrateCore.rescale(d.v, d.s, scale, mode)
        // 整数部の桁数（整数部が 0 なら 0 桁）が prec − scale を超えたら範囲外
        val ip = r.abs().divide(BigInteger.TEN.pow(scale))
        val len = if (ip.signum() == 0) 0 else ip.toString().length
        if (len > prec - scale) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.DECIMAL_OVERFLOW)
        return MigrateCore.fmtDec(r, scale)
    }

    /** 整数の型（8・16・32・64 ビット）に収まるか確かめる。 */
    @JvmStatic
    fun fitInt(t: String, bits: Int, signed: Boolean): String {
        try {
            return fitIntImpl(t, bits, signed)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_FIT_INT, arrayOf<Any?>(t, bits, signed))
        }
    }

    private fun fitIntImpl(t: String, bits: Int, signed: Boolean): String {
        if (bits != 8 && bits != 16 && bits != 32 && bits != 64) throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM)
        val d = MigrateCore.readNumber(t, 1)
        val lo: BigInteger
        val hi: BigInteger
        if (signed) {
            lo = BigInteger.ONE.shiftLeft(bits - 1).negate()
            hi = BigInteger.ONE.shiftLeft(bits - 1).subtract(BigInteger.ONE)
        } else {
            lo = BigInteger.ZERO
            hi = BigInteger.ONE.shiftLeft(bits).subtract(BigInteger.ONE)
        }
        if (d.v.compareTo(lo) < 0 || d.v.compareTo(hi) > 0) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.INT_OVERFLOW)
        return d.v.toString()
    }

    /** 文字列の長さを数える（unit 0 文字数・1 CP932 のバイト数・2 UTF-8 のバイト数）。 */
    @JvmStatic
    fun length(t: String, unit: Int): Int {
        try {
            return lengthImpl(t, unit)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_LENGTH, arrayOf<Any?>(t, unit))
        }
    }

    private fun lengthImpl(t: String, unit: Int): Int {
        if (unit < 0 || unit > 2) throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM)
        MigrateCore.surrogateFree(t)
        return MigrateCore.textLength(t, unit)
    }

    /** 文字列を上限の長さに切る（mode 0）／誤りにする（mode 1）。 */
    @JvmStatic
    fun fitText(t: String, mx: Int, unit: Int, mode: Int): String {
        try {
            return fitTextImpl(t, mx, unit, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_FIT_TEXT, arrayOf<Any?>(t, mx, unit, mode))
        }
    }

    private fun fitTextImpl(t: String, mx: Int, unit: Int, mode: Int): String {
        if (mx < 1) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT)
        if (mx > MAX_LEN) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.VALUE_TOO_LARGE)
        if (unit < 0 || unit > 2 || mode < 0 || mode > 1) throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM)
        MigrateCore.surrogateFree(t)
        val cps = ArrayList<Int>()
        val lens = ArrayList<Int>() // CP932 で表せない文字があれば、長さの判定より先に INVALID
        var i = 0
        while (i < t.length) {
            val cp = t.codePointAt(i)
            i += Character.charCount(cp)
            cps.add(cp)
            lens.add(MigrateCore.charLen(cp, unit))
        }
        var total = 0
        var k = 0
        while (k < cps.size && total + lens[k] <= mx) {
            total += lens[k]
            k++
        }
        if (k < cps.size && mode == 1) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.TEXT_TOO_LONG)
        return t.substring(0, t.offsetByCodePoints(0, k))
    }

    /** 決まった幅まで詰める（side 0 は左に詰める・1 は右に詰める）。 */
    @JvmStatic
    fun pad(t: String, w: Int, fill: String, side: Int): String {
        try {
            return padImpl(t, w, fill, side)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_PAD, arrayOf<Any?>(t, w, fill, side))
        }
    }

    private fun padImpl(t: String, w: Int, fill: String, side: Int): String {
        if (w < 0) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT)
        if (w > MAX_LEN) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.VALUE_TOO_LARGE)
        if (MigrateCore.cpLen(fill) != 1 || (side != 0 && side != 1)) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT)
        val n = MigrateCore.cpLen(t)
        if (n >= w) return t
        val sb = StringBuilder()
        if (side == 0) {
            for (i in n until w) sb.append(fill)
            sb.append(t)
        } else {
            sb.append(t)
            for (i in n until w) sb.append(fill)
        }
        return sb.toString()
    }

    /** 文字列を切り出す（1 始まり・文字単位）。 */
    @JvmStatic
    fun substr(t: String, start: Int, ln: Int): String {
        try {
            return substrImpl(t, start, ln)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_SUBSTR, arrayOf<Any?>(t, start, ln))
        }
    }

    private fun substrImpl(t: String, start: Int, ln: Int): String {
        if (start < 1 || ln < 0) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT)
        if (start > MAX_LEN || ln > MAX_LEN) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.VALUE_TOO_LARGE)
        val n = MigrateCore.cpLen(t)
        if (start - 1 >= n) return ""
        val end = minOf(n, start - 1 + ln)
        val a = t.offsetByCodePoints(0, start - 1)
        val b = t.offsetByCodePoints(a, end - (start - 1))
        return t.substring(a, b)
    }

    /** 区切り文字で分けて n 番目（1 始まり）を取る。無ければ空。 */
    @JvmStatic
    fun splitPart(t: String, delim: String, idx: Int): String {
        try {
            return splitPartImpl(t, delim, idx)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_SPLIT_PART, arrayOf<Any?>(t, delim, idx))
        }
    }

    private fun splitPartImpl(t: String, delim: String, idx: Int): String {
        if (delim.isEmpty() || idx < 1) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT)
        if (idx > MAX_LEN) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.VALUE_TOO_LARGE)
        val parts = MigrateCore.splitStr(t, delim)
        return if (idx <= parts.size) parts[idx - 1] else ""
    }
}
