package com.mileagetechno.hikarikit.encoding

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import java.io.ByteArrayOutputStream

/**
 * CP932（Windows の Shift_JIS）。埋め込んだ表だけで変換する（言語の Charset は使わない）。
 * 同じ字が複数のコードに当たるときは Windows と同じ向き（髙=FBFC・①=8740）。
 * 位置は、文字列は文字（コードポイント）の 0 始まり、バイト列はバイトの 0 始まり。
 */
object Cp932 {
    /** [decodeAt] の結果。[cp] は読めた文字（読めないときは -1）、[len] は使うバイト数。 */
    class At internal constructor(val cp: Int, val len: Int)

    /** 1 文字 → CP932 のバイト列。表せなければ null。 */
    @JvmStatic
    fun encodeChar(cp: Int): ByteArray? {
        if (cp in 0..0x7F) return byteArrayOf(cp.toByte())
        if (cp in 0xFF61..0xFF9F) return byteArrayOf((cp - 0xFF61 + 0xA1).toByte())
        if (cp < 0 || cp > 0xFFFF) return null
        val code = Cp932Table.ENC[cp]
        if (code == 0) return null
        return byteArrayOf((code shr 8).toByte(), (code and 0xFF).toByte())
    }

    /** 1 文字の CP932 のバイト数（1 か 2）。表せなければ -1。 */
    @JvmStatic
    fun charWidth(cp: Int): Int {
        if (cp in 0..0x7F || cp in 0xFF61..0xFF9F) return 1
        if (cp in 0..0xFFFF && Cp932Table.ENC[cp] != 0) return 2
        return -1
    }

    private fun isLead(b: Int): Boolean = (b in 0x81..0x9F) || (b in 0xE0..0xFC)

    private fun isTrail(b: Int): Boolean = (b in 0x40..0x7E) || (b in 0x80..0xFC)

    /** data[index] からの先頭の 1 文字を読む。読めないときは cp が -1（len は読み飛ばす長さ）。 */
    @JvmStatic
    fun decodeAt(data: ByteArray, index: Int): At {
        val b = data[index].toInt() and 0xFF
        if (b < 0x80) return At(b, 1)
        if (b in 0xA1..0xDF) return At(b - 0xA1 + 0xFF61, 1)
        if (isLead(b)) {
            if (index + 1 >= data.size) return At(-1, 1)
            val t = data[index + 1].toInt() and 0xFF
            if (!isTrail(t)) return At(-1, 1)
            val u = Cp932Table.DEC[(b shl 8) or t]
            if (u == 0) return At(-1, 2)
            return At(u, 2)
        }
        return At(-1, 1)
    }

    /** (元の位置, 置き換えたあとの文字) の並び。 */
    private class Pieces(val pos: IntArray, val cp: IntArray)

    private fun pieces(s: String, mp: Map<Int, IntArray>): Pieces {
        val cps = codePointsOf(s)
        var total = 0
        for (cp in cps) {
            val r = if (mp.isEmpty()) null else mp[cp]
            total += r?.size ?: 1
        }
        val pos = IntArray(total)
        val out = IntArray(total)
        var k = 0
        for (i in cps.indices) {
            val r = if (mp.isEmpty()) null else mp[cps[i]]
            if (r == null) {
                pos[k] = i
                out[k] = cps[i]
                k++
            } else {
                for (rc in r) {
                    pos[k] = i
                    out[k] = rc
                    k++
                }
            }
        }
        return Pieces(pos, out)
    }

    /**
     * 文字列 → CP932 のバイト列。置き換え表を先に適用する。
     *
     * @param onError 変換できない文字: 0 エラー（!INVALID@位置）・1 `?`・2 `〓`・3 読み飛ばす
     * @param replaceMap 置き換え表（空文字なら無し）
     */
    @JvmStatic
    fun encode(s: String, onError: Int, replaceMap: String): ByteArray {
        try {
            return encodeImpl(s, onError, replaceMap)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CP932_ENCODE, arrayOf<Any?>(s, onError, replaceMap))
        }
    }

    private fun encodeImpl(s: String, onError: Int, replaceMap: String): ByteArray {
        if (onError < 0 || onError > 3) throw HikariKitError.invalidMsg("変換できない文字の扱いが不正です", ComErrorCodes.BAD_ENUM)
        val pc = pieces(s, ReplaceMap.parse(replaceMap))
        val out = ByteArrayOutputStream()
        for (k in pc.pos.indices) {
            var b = encodeChar(pc.cp[k])
            if (b == null) {
                when (onError) {
                    0 -> throw HikariKitError.invalid(pc.pos[k].toString(), "不正な値です", EncodingErrorCodes.CHAR_NOT_CONVERTIBLE)
                    1 -> b = byteArrayOf('?'.code.toByte())
                    2 -> b = encodeChar(0x3013)
                    else -> continue
                }
            }
            out.write(b!!, 0, b.size)
        }
        return out.toByteArray()
    }

    /** CP932 に変換できない最初の文字の（元の）位置（置き換え表を適用したあと）。無ければ -1。 */
    @JvmStatic
    fun findUnconvertible(s: String, replaceMap: String): Long {
        try {
            return findUnconvertibleImpl(s, replaceMap)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CP932_FIND_UNCONVERTIBLE, arrayOf<Any?>(s, replaceMap))
        }
    }

    private fun findUnconvertibleImpl(s: String, replaceMap: String): Long {
        val pc = pieces(s, ReplaceMap.parse(replaceMap))
        for (k in pc.pos.indices) {
            if (encodeChar(pc.cp[k]) == null) return pc.pos[k].toLong()
        }
        return -1
    }

    /**
     * CP932 のバイト列 → 文字列。
     *
     * @param onError 読めないバイト: 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす
     */
    @JvmStatic
    fun decode(data: ByteArray, onError: Int): String {
        try {
            return decodeImpl(data, onError)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CP932_DECODE, arrayOf<Any?>(data, onError))
        }
    }

    private fun decodeImpl(data: ByteArray, onError: Int): String {
        if (onError < 0 || onError > 2) throw HikariKitError.invalidMsg("読めないバイトの扱いが不正です", ComErrorCodes.BAD_ENUM)
        val out = StringBuilder()
        var i = 0
        while (i < data.size) {
            val a = decodeAt(data, i)
            if (a.cp < 0) {
                if (onError == 0) throw HikariKitError.invalid(i.toString(), "不正な値です", EncodingErrorCodes.BAD_BYTES)
                if (onError == 1) out.append('�')
            } else {
                out.appendCodePoint(a.cp)
            }
            i += a.len
        }
        return out.toString()
    }
}
