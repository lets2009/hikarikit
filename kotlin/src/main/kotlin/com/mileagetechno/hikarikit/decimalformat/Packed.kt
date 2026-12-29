package com.mileagetechno.hikarikit.decimalformat

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.ErrorKind
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import java.math.BigInteger

/** パック 10 進（COMP-3）。1 バイトに 2 桁、最後の半バイトが符号。桁数が偶数なら先頭に 0 の半バイトを足す。 */
object Packed {
    /** 符号の半バイト → 1 負・0 正・−1 有効でない。 */
    private fun packedSign(sign: Int, style: Int, signed: Boolean): Int {
        if (style == 2) return if (sign == 0xD) 1 else 0
        if (!signed) return if (sign == 0xF) 0 else -1
        if (style == 0) return when (sign) {
            0xC, 0xF -> 0
            0xD -> 1
            else -> -1
        }
        return when (sign) {
            0xA, 0xC, 0xE, 0xF -> 0
            0xB, 0xD -> 1
            else -> -1
        }
    }

    /** 桁の文字列と負かを返す。形が読めなければ PARSE。 */
    private fun read(data: ByteArray, style: Int, signed: Boolean): Pair<String, Boolean> {
        if (data.isEmpty()) throw HikariKitError.parse("空です", null, DecimalFormatErrorCodes.EMPTY_DATA)
        val nib = Core.nibbles(data)
        val last = nib.size - 1
        val sb = StringBuilder()
        for (i in 0 until last) {
            if (nib[i] > 9) throw HikariKitError.parse("桁に 0〜9 以外があります", null, DecimalFormatErrorCodes.BAD_DIGIT_BYTE)
            sb.append('0' + nib[i])
        }
        val neg = packedSign(nib[last], style, signed)
        if (neg < 0) throw HikariKitError.parse("符号の半バイトが不正です", null, DecimalFormatErrorCodes.BAD_SIGN)
        return sb.toString() to (neg == 1)
    }

    /**
     * 値をパック 10 進にする。positiveSign: 0 は C・1 は F（符号つきの正）。overflow: 0 は入らなければ RANGE・1 は桁数で上位を切り捨てる。
     * 符号なしは符号の半バイトが F。digits は桁数（1〜18）。
     */
    @JvmStatic
    fun encode(value: Long, digits: Int, signed: Boolean, positiveSign: Int, overflow: Int): ByteArray {
        try {
            return encodeImpl(value, digits, signed, positiveSign, overflow)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_PACKED_ENCODE, arrayOf<Any?>(value, digits, signed, positiveSign, overflow))
        }
    }

    private fun encodeImpl(value: Long, digits: Int, signed: Boolean, positiveSign: Int, overflow: Int): ByteArray {
        Core.checkEnum(positiveSign, 2)
        Core.checkEnum(overflow, 2)
        Num.checkLongArg(value)
        Core.checkDigits(digits)
        val (mag, neg) = Core.storeMagnitude(value, digits, signed, overflow)
        val sign = if (!signed) 0xF else if (neg) 0xD else if (positiveSign == 0) 0xC else 0xF
        var nibbles = mag.toString().padStart(digits, '0')
        if (digits % 2 == 0) nibbles = "0$nibbles"
        val n = nibbles.length + 1
        val out = ByteArray(n / 2)
        for (i in 0 until n) {
            val v = if (i < n - 1) nibbles[i] - '0' else sign
            out[i / 2] = (out[i / 2].toInt() or (if (i % 2 == 0) v shl 4 else v)).toByte()
        }
        return out
    }

    /**
     * パック 10 進を読む。style: 0 IBM（C・D・F）・1 IBM 拡張（A〜F）・2 GnuCOBOL（D だけ負）。
     * 読めなければ PARSE。16 バイトを超える・18 桁を超える値は RANGE。
     */
    @JvmStatic
    fun decode(data: ByteArray, style: Int, signed: Boolean): Long {
        try {
            return decodeImpl(data, style, signed)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_PACKED_DECODE, arrayOf<Any?>(data, style, signed))
        }
    }

    private fun decodeImpl(data: ByteArray, style: Int, signed: Boolean): Long {
        Core.checkEnum(style, 3)
        val (digits, neg) = read(data, style, signed)
        if (data.size > Core.MAX_PACKED_BYTES) throw HikariKitError.range("バイト数が多すぎます", DecimalFormatErrorCodes.TOO_MANY_BYTES)
        val v = BigInteger(digits) // 1 バイト以上なので、桁は 1 つ以上ある
        if (v >= BigInteger.TEN.pow(18)) throw HikariKitError.range("18 桁を超えます", DecimalFormatErrorCodes.VALUE_TOO_MANY_DIGITS)
        return if (neg) -v.toLong() else v.toLong()
    }

    /** パック 10 進として正しいか（数値クラステスト）。形が読めなければ false。style の番号の誤りは INVALID。 */
    @JvmStatic
    fun isValid(data: ByteArray, style: Int, signed: Boolean): Boolean {
        try {
            return isValidImpl(data, style, signed)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_PACKED_IS_VALID, arrayOf<Any?>(data, style, signed))
        }
    }

    private fun isValidImpl(data: ByteArray, style: Int, signed: Boolean): Boolean {
        Core.checkEnum(style, 3)
        try {
            read(data, style, signed)
        } catch (e: HikariKitError) {
            return false // read が投げるのは形の誤り（PARSE）だけ
        }
        return true
    }
}
