package com.mileagetechno.hikarikit.decimalformat

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.ErrorKind
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import java.math.BigInteger

/** ゾーン 10 進（1 バイトに 1 桁。符号は最後の桁）。 */
object Zoned {
    private const val POS_LETTERS = "{ABCDEFGHI"
    private const val NEG_LETTERS = "}JKLMNOPQR"

    /** 符号のゾーン → 1 負・0 正・−1 有効でない。 */
    private fun zoneSign(z: Int, style: Int): Int {
        if (style == 0) return when (z) {
            0xC, 0xF -> 0
            0xD -> 1
            else -> -1
        }
        return when (z) {
            0xA, 0xC, 0xE, 0xF -> 0
            0xB, 0xD -> 1
            else -> -1
        }
    }

    private fun read(data: ByteArray, style: Int, signed: Boolean): Pair<String, Boolean> {
        if (data.isEmpty()) throw HikariKitError.parse("空です", null, DecimalFormatErrorCodes.EMPTY_DATA)
        val digs = StringBuilder()
        var neg = false
        for (i in data.indices) {
            val last = i == data.size - 1
            val b = data[i].toInt() and 0xFF
            val d: Int
            if (style == 0 || style == 1) {
                val z = b shr 4
                d = b and 15
                if (d > 9) throw HikariKitError.parse("桁に 0〜9 以外があります", null, DecimalFormatErrorCodes.BAD_DIGIT_BYTE)
                if (!last || !signed) {
                    if (z != 0xF) throw HikariKitError.parse("ゾーンが F ではありません", null, DecimalFormatErrorCodes.BAD_DIGIT_BYTE)
                } else {
                    val s = zoneSign(z, style)
                    if (s < 0) throw HikariKitError.parse("符号のゾーンが不正です", null, DecimalFormatErrorCodes.BAD_SIGN)
                    neg = s == 1
                }
            } else if (style == 2) {
                if (b in 0x30..0x39) {
                    d = b - 0x30
                } else if (last && signed && b in 0x70..0x79) {
                    d = b - 0x70
                    neg = true
                } else {
                    throw HikariKitError.parse("桁が不正です", null, DecimalFormatErrorCodes.BAD_DIGIT_BYTE)
                }
            } else {
                if (last && signed) {
                    val p = if (b < 128) POS_LETTERS.indexOf(b.toChar()) else -1
                    val n = if (b < 128) NEG_LETTERS.indexOf(b.toChar()) else -1
                    if (p >= 0) {
                        d = p
                    } else if (n >= 0) {
                        d = n
                        neg = true
                    } else {
                        throw HikariKitError.parse("符号の文字が不正です", null, DecimalFormatErrorCodes.BAD_SIGN)
                    }
                } else if (b in 0x30..0x39) {
                    d = b - 0x30
                } else {
                    throw HikariKitError.parse("桁が不正です", null, DecimalFormatErrorCodes.BAD_DIGIT_BYTE)
                }
            }
            digs.append('0' + d)
        }
        return digs.toString() to neg
    }

    /**
     * 値をゾーン 10 進にする。style: 0 EBCDIC（F0〜F9・符号は最後のゾーン C/D/F）・1 EBCDIC 拡張・2 ASCII（負は 0x70〜0x79）・
     * 3 ASCII の文字の符号（正 { A〜I・負 } J〜R）。positiveSign は EBCDIC だけ（0 C・1 F）。digits は桁数（1〜18）。
     */
    @JvmStatic
    fun encode(value: Long, digits: Int, signed: Boolean, style: Int, positiveSign: Int, overflow: Int): ByteArray {
        try {
            return encodeImpl(value, digits, signed, style, positiveSign, overflow)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_ZONED_ENCODE, arrayOf<Any?>(value, digits, signed, style, positiveSign, overflow))
        }
    }

    private fun encodeImpl(value: Long, digits: Int, signed: Boolean, style: Int, positiveSign: Int, overflow: Int): ByteArray {
        Core.checkEnum(style, 4)
        Core.checkEnum(positiveSign, 2)
        Core.checkEnum(overflow, 2)
        Num.checkLongArg(value)
        Core.checkDigits(digits)
        val (mag, neg) = Core.storeMagnitude(value, digits, signed, overflow)
        val ds = mag.toString().padStart(digits, '0')
        val ebcdic = style == 0 || style == 1
        return ByteArray(digits) { i ->
            val last = i == digits - 1
            val d = ds[i] - '0'
            val v: Int = if (ebcdic) {
                var zone = 0xF
                if (last && signed) zone = if (neg) 0xD else if (positiveSign == 0) 0xC else 0xF
                zone * 16 + d
            } else if (style == 2) {
                (if (last && signed && neg) 0x70 else 0x30) + d
            } else if (last && signed) {
                (if (neg) NEG_LETTERS else POS_LETTERS)[d].code
            } else {
                0x30 + d
            }
            v.toByte()
        }
    }

    /** ゾーン 10 進を読む。読めなければ PARSE。31 バイトを超える・18 桁を超える値は RANGE。 */
    @JvmStatic
    fun decode(data: ByteArray, style: Int, signed: Boolean): Long {
        try {
            return decodeImpl(data, style, signed)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_ZONED_DECODE, arrayOf<Any?>(data, style, signed))
        }
    }

    private fun decodeImpl(data: ByteArray, style: Int, signed: Boolean): Long {
        Core.checkEnum(style, 4)
        val (digits, neg) = read(data, style, signed)
        if (data.size > Core.MAX_ZONED_BYTES) throw HikariKitError.range("バイト数が多すぎます", DecimalFormatErrorCodes.TOO_MANY_BYTES)
        val v = BigInteger(digits)
        if (v >= BigInteger.TEN.pow(18)) throw HikariKitError.range("18 桁を超えます", DecimalFormatErrorCodes.VALUE_TOO_MANY_DIGITS)
        return if (neg) -v.toLong() else v.toLong()
    }

    /** ゾーン 10 進として正しいか。形が読めなければ false。style の番号の誤りは INVALID。 */
    @JvmStatic
    fun isValid(data: ByteArray, style: Int, signed: Boolean): Boolean {
        try {
            return isValidImpl(data, style, signed)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_ZONED_IS_VALID, arrayOf<Any?>(data, style, signed))
        }
    }

    private fun isValidImpl(data: ByteArray, style: Int, signed: Boolean): Boolean {
        Core.checkEnum(style, 4)
        try {
            read(data, style, signed)
        } catch (e: HikariKitError) {
            return false // read が投げるのは形の誤り（PARSE）だけ
        }
        return true
    }
}
