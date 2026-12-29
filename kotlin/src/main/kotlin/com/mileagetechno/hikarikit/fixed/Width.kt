package com.mileagetechno.hikarikit.fixed

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.encoding.Cp932

/**
 * 文字列の幅（CP932 のバイト数。全角＝2・半角＝1）。`other` は CP932 に無い文字の扱い:
 * 0 エラー（!INVALID@位置）・1 1 バイトと数える・2 2 バイトと数える。
 */
object Width {
    /** 幅・レコードの長さの上限（バイト）。 */
    internal const val MAX_WIDTH = 100000

    /** 1 文字の幅。pos は文字の位置。 */
    internal fun w(cp: Int, other: Int, pos: Int): Int {
        val w = Cp932.charWidth(cp)
        if (w < 0) {
            if (other == 0) throw HikariKitError.invalid(pos.toString(), "不正な値です", FixedErrorCodes.CHAR_NOT_IN_CP932)
            return other
        }
        return w
    }

    internal fun otherOk(other: Int) {
        if (other < 0 || other > 2) throw HikariKitError.invalidMsg("CP932 に無い文字の扱いが不正です", ComErrorCodes.BAD_ENUM)
    }

    internal fun widthArg(width: Long) {
        if (width < 0) throw HikariKitError.invalidMsg("幅が負です", FixedErrorCodes.BAD_WIDTH)
        if (width > MAX_WIDTH) throw HikariKitError.range("幅が大きすぎます", FixedErrorCodes.WIDTH_TOO_LARGE)
    }

    internal fun byteLen(s: String, other: Int): Long {
        var tot = 0L
        var i = 0
        var pos = 0
        while (i < s.length) {
            val cp = s.codePointAt(i)
            i += Character.charCount(cp)
            tot += w(cp, other, pos)
            pos++
        }
        return tot
    }

    internal fun truncateTo(s: String, width: Long, other: Int): String {
        var tot = 0L
        var i = 0
        var pos = 0
        while (i < s.length) {
            val cp = s.codePointAt(i)
            val w = w(cp, other, pos)
            if (tot + w > width) return s.substring(0, i)
            tot += w
            i += Character.charCount(cp)
            pos++
        }
        return s
    }

    /** CP932 に直したときのバイト数（表示幅も同じ）。 */
    @JvmStatic
    fun byteLength(s: String, other: Int): Long {
        try {
            return byteLengthImpl(s, other)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_WIDTH_BYTE_LENGTH, arrayOf<Any?>(s, other))
        }
    }

    private fun byteLengthImpl(s: String, other: Int): Long {
        otherOk(other)
        return byteLen(s, other)
    }

    /** width バイトに収まるか。width が負は !INVALID・100000 超は !RANGE。 */
    @JvmStatic
    fun fits(s: String, width: Long, other: Int): Boolean {
        try {
            return fitsImpl(s, width, other)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_WIDTH_FITS, arrayOf<Any?>(s, width, other))
        }
    }

    private fun fitsImpl(s: String, width: Long, other: Int): Boolean {
        otherOk(other)
        widthArg(width)
        return byteLen(s, other) <= width
    }

    /** width バイトに収まる先頭の部分（全角を半分に切らない）。 */
    @JvmStatic
    fun truncate(s: String, width: Long, other: Int): String {
        try {
            return truncateImpl(s, width, other)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_WIDTH_TRUNCATE, arrayOf<Any?>(s, width, other))
        }
    }

    private fun truncateImpl(s: String, width: Long, other: Int): String {
        otherOk(other)
        widthArg(width)
        return truncateTo(s, width, other)
    }
}
