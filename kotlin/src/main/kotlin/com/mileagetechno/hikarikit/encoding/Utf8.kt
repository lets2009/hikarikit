package com.mileagetechno.hikarikit.encoding

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import java.io.ByteArrayOutputStream

/** UTF-8（言語の標準の変換は使わない。厳密な規則を自前で持つ）。 */
object Utf8 {
    /** 文字列 → UTF-8 のバイト列（BOM は付けない）。 */
    @JvmStatic
    fun encode(s: String): ByteArray {
        val out = ByteArrayOutputStream(s.length + 16)
        for (o in codePointsOf(s)) {
            when {
                o < 0x80 -> out.write(o)
                o < 0x800 -> {
                    out.write(0xC0 or (o shr 6))
                    out.write(0x80 or (o and 0x3F))
                }
                o < 0x10000 -> {
                    out.write(0xE0 or (o shr 12))
                    out.write(0x80 or ((o shr 6) and 0x3F))
                    out.write(0x80 or (o and 0x3F))
                }
                else -> {
                    out.write(0xF0 or (o shr 18))
                    out.write(0x80 or ((o shr 12) and 0x3F))
                    out.write(0x80 or ((o shr 6) and 0x3F))
                    out.write(0x80 or (o and 0x3F))
                }
            }
        }
        return out.toByteArray()
    }

    /**
     * 厳密な UTF-8 の復号。最短形でないもの・サロゲート・U+10FFFF 超・途中で切れた並びは !INVALID@不正な並びの先頭のバイト位置。
     * BOM は文字 U+FEFF として残す。
     */
    @JvmStatic
    fun decode(d: ByteArray): String {
        try {
            return decodeImpl(d)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_UTF8_DECODE, arrayOf<Any?>(d))
        }
    }

    private fun decodeImpl(d: ByteArray): String {
        val out = StringBuilder(d.size)
        var i = 0
        val n = d.size
        while (i < n) {
            val b = d[i].toInt() and 0xFF
            if (b < 0x80) {
                out.append(b.toChar())
                i++
                continue
            }
            val need: Int
            val lo: Int
            val hi: Int
            when {
                b in 0xC2..0xDF -> { need = 1; lo = 0x80; hi = 0xBF }
                b == 0xE0 -> { need = 2; lo = 0xA0; hi = 0xBF }
                (b in 0xE1..0xEC) || b == 0xEE || b == 0xEF -> { need = 2; lo = 0x80; hi = 0xBF }
                b == 0xED -> { need = 2; lo = 0x80; hi = 0x9F }
                b == 0xF0 -> { need = 3; lo = 0x90; hi = 0xBF }
                b in 0xF1..0xF3 -> { need = 3; lo = 0x80; hi = 0xBF }
                b == 0xF4 -> { need = 3; lo = 0x80; hi = 0x8F }
                else -> throw HikariKitError.invalid(i.toString(), "不正な値です", EncodingErrorCodes.BAD_UTF8)
            }
            if (i + need >= n) throw HikariKitError.invalid(i.toString(), "不正な値です", EncodingErrorCodes.BAD_UTF8)
            val b1 = d[i + 1].toInt() and 0xFF
            if (b1 < lo || b1 > hi) throw HikariKitError.invalid(i.toString(), "不正な値です", EncodingErrorCodes.BAD_UTF8)
            for (k in 2..need) {
                val bk = d[i + k].toInt() and 0xFF
                if (bk < 0x80 || bk > 0xBF) throw HikariKitError.invalid(i.toString(), "不正な値です", EncodingErrorCodes.BAD_UTF8)
            }
            val o = when (need) {
                1 -> ((b and 0x1F) shl 6) or (b1 and 0x3F)
                2 -> ((b and 0x0F) shl 12) or ((b1 and 0x3F) shl 6) or (d[i + 2].toInt() and 0x3F)
                else -> ((b and 0x07) shl 18) or ((b1 and 0x3F) shl 12) or ((d[i + 2].toInt() and 0x3F) shl 6) or
                    (d[i + 3].toInt() and 0x3F)
            }
            out.appendCodePoint(o)
            i += need + 1
        }
        return out.toString()
    }

    /** UTF-8 として正しいか（[decode] が成功するか）。 */
    @JvmStatic
    fun isValid(d: ByteArray): Boolean = try {
        decode(d)
        true
    } catch (e: HikariKitError) {
        false
    }
}
