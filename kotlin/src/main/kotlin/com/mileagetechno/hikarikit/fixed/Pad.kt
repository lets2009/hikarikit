package com.mileagetechno.hikarikit.fixed

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.encoding.Cp932
import com.mileagetechno.hikarikit.encoding.codePointCountOf

/** 埋め。overflow は幅を超えたときの扱い: 0 !RANGE・1 切り詰める。 */
object Pad {
    private fun fillWidth(fill: String): Int {
        if (codePointCountOf(fill) != 1) throw HikariKitError.invalidMsg("埋め文字は 1 文字です", FixedErrorCodes.BAD_FILL_LENGTH)
        val w = Cp932.charWidth(fill.codePointAt(0))
        if (w < 0) throw HikariKitError.invalidMsg("埋め文字が CP932 に無い文字です", FixedErrorCodes.FILL_NOT_IN_CP932)
        return w
    }

    private fun pad(str: String, width: Long, fill: String, overflow: Int, other: Int, left: Boolean): String {
        Width.otherOk(other)
        Width.widthArg(width)
        if (overflow != 0 && overflow != 1) throw HikariKitError.invalidMsg("あふれたときの扱いが不正です", ComErrorCodes.BAD_ENUM)
        val fw = fillWidth(fill)
        var s = str
        var n = Width.byteLen(s, other)
        if (n > width) {
            if (overflow == 0) throw HikariKitError.range("幅を超えています", FixedErrorCodes.VALUE_TOO_LONG)
            s = Width.truncateTo(s, width, other)
            n = Width.byteLen(s, other)
        }
        val rem = width - n
        val pad = StringBuilder()
        for (k in 0 until rem / fw) pad.append(fill)
        if (rem % fw != 0L) pad.append(' ') // 全角の埋め文字で 1 バイト余るときは半角空白 1 つ
        return if (left) pad.toString() + s else s + pad
    }

    /** 左に寄せて右を fill で埋める（幅は CP932 のバイト）。全角の fill で 1 バイト余れば、末尾に半角空白を足す。 */
    @JvmStatic
    fun ljust(s: String, width: Long, fill: String, overflow: Int, other: Int): String = try {
        ljustImpl(s, width, fill, overflow, other)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_PAD_LJUST, arrayOf<Any?>(s, width, fill, overflow, other))
    }

    private fun ljustImpl(s: String, width: Long, fill: String, overflow: Int, other: Int): String =
        pad(s, width, fill, overflow, other, false)

    /** 右に寄せて左を fill で埋める。全角の fill で 1 バイト余れば、先頭に半角空白を足す。 */
    @JvmStatic
    fun rjust(s: String, width: Long, fill: String, overflow: Int, other: Int): String = try {
        rjustImpl(s, width, fill, overflow, other)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_PAD_RJUST, arrayOf<Any?>(s, width, fill, overflow, other))
    }

    private fun rjustImpl(s: String, width: Long, fill: String, overflow: Int, other: Int): String =
        pad(s, width, fill, overflow, other, true)

    /** 数を width 桁に 0 埋め。sign 0 負の数は !INVALID・1 先頭に - を付ける（- も 1 桁に数える）。width が 1 未満は !INVALID。 */
    @JvmStatic
    fun zeroPad(n: Long, width: Long, sign: Int): String {
        try {
            return zeroPadImpl(n, width, sign)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_PAD_ZERO_PAD, arrayOf<Any?>(n, width, sign))
        }
    }

    private fun zeroPadImpl(n: Long, width: Long, sign: Int): String {
        Width.widthArg(width)
        if (sign != 0 && sign != 1) throw HikariKitError.invalidMsg("符号の扱いが不正です", ComErrorCodes.BAD_ENUM)
        if (width < 1) throw HikariKitError.invalidMsg("幅は 1 以上です", FixedErrorCodes.BAD_WIDTH)
        val w = width.toInt()
        var d = n.toString()
        val neg = n < 0
        if (neg) {
            if (sign == 0) throw HikariKitError.invalidMsg("負の数です", FixedErrorCodes.NEGATIVE_NOT_ALLOWED)
            d = d.substring(1)
        }
        val need = d.length + (if (neg) 1 else 0)
        if (need > w) throw HikariKitError.range("桁があふれます", FixedErrorCodes.DIGITS_OVERFLOW)
        val sb = StringBuilder(w)
        if (neg) sb.append('-')
        for (k in need until w) sb.append('0')
        return sb.append(d).toString()
    }
}
