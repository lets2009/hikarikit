package com.mileagetechno.hikarikit.encoding

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import java.io.ByteArrayOutputStream

/** UTF-16（言語の標準の変換は使わない）。endian 0 ビッグ・1 リトル（decode だけ 2 は先頭の BOM で判定）。 */
object Utf16 {
    private fun unit(out: ByteArrayOutputStream, u: Int, endian: Int) {
        if (endian == 0) {
            out.write(u shr 8)
            out.write(u and 0xFF)
        } else {
            out.write(u and 0xFF)
            out.write(u shr 8)
        }
    }

    /** 文字列 → UTF-16 のバイト列。bom が true なら先頭に BOM（U+FEFF）を付ける。 */
    @JvmStatic
    fun encode(s: String, endian: Int, bom: Boolean): ByteArray {
        try {
            return encodeImpl(s, endian, bom)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_UTF16_ENCODE, arrayOf<Any?>(s, endian, bom))
        }
    }

    private fun encodeImpl(s: String, endian: Int, bom: Boolean): ByteArray {
        if (endian != 0 && endian != 1) throw HikariKitError.invalidMsg("バイト順が不正です", ComErrorCodes.BAD_ENUM)
        val out = ByteArrayOutputStream(s.length * 2 + 4)
        if (bom) unit(out, 0xFEFF, endian)
        for (cp in codePointsOf(s)) {
            if (cp >= 0x10000) {
                val o = cp - 0x10000
                unit(out, 0xD800 or (o shr 10), endian)
                unit(out, 0xDC00 or (o and 0x3FF), endian)
            } else {
                unit(out, cp, endian)
            }
        }
        return out.toByteArray()
    }

    private fun at(d: ByteArray, i: Int, endian: Int): Int =
        if (endian == 0) ((d[i].toInt() and 0xFF) shl 8) or (d[i + 1].toInt() and 0xFF)
        else ((d[i + 1].toInt() and 0xFF) shl 8) or (d[i].toInt() and 0xFF)

    /**
     * UTF-16 のバイト列 → 文字列。対のないサロゲート・奇数の長さは !INVALID@バイト位置。
     * endian 2 は先頭の BOM で判定して取り除く（無ければ !INVALID@0）。
     */
    @JvmStatic
    fun decode(d: ByteArray, endian: Int): String {
        try {
            return decodeImpl(d, endian)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_UTF16_DECODE, arrayOf<Any?>(d, endian))
        }
    }

    private fun decodeImpl(d: ByteArray, endian: Int): String {
        if (endian < 0 || endian > 2) throw HikariKitError.invalidMsg("バイト順が不正です", ComErrorCodes.BAD_ENUM)
        var en = endian
        var start = 0
        if (en == 2) {
            en = if (d.size >= 2 && (d[0].toInt() and 0xFF) == 0xFE && (d[1].toInt() and 0xFF) == 0xFF) {
                0
            } else if (d.size >= 2 && (d[0].toInt() and 0xFF) == 0xFF && (d[1].toInt() and 0xFF) == 0xFE) {
                1
            } else {
                throw HikariKitError.invalid("0", "不正な値です", EncodingErrorCodes.NO_BOM)
            }
            start = 2
        }
        val out = StringBuilder(d.size / 2)
        var i = start
        val n = d.size
        while (i < n) {
            if (i + 1 >= n) throw HikariKitError.invalid(i.toString(), "不正な値です", EncodingErrorCodes.BAD_UTF16)
            val u = at(d, i, en)
            if (u in 0xD800..0xDBFF) {
                if (i + 3 >= n) throw HikariKitError.invalid(i.toString(), "不正な値です", EncodingErrorCodes.BAD_UTF16)
                val v = at(d, i + 2, en)
                if (v < 0xDC00 || v > 0xDFFF) throw HikariKitError.invalid(i.toString(), "不正な値です", EncodingErrorCodes.BAD_UTF16)
                out.appendCodePoint(0x10000 + ((u - 0xD800) shl 10) + (v - 0xDC00))
                i += 4
            } else if (u in 0xDC00..0xDFFF) {
                throw HikariKitError.invalid(i.toString(), "不正な値です", EncodingErrorCodes.BAD_UTF16)
            } else {
                out.append(u.toChar())
                i += 2
            }
        }
        return out.toString()
    }
}
