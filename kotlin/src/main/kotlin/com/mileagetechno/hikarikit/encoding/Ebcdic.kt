package com.mileagetechno.hikarikit.encoding

import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError

/**
 * IBM の EBCDIC（日本語）。ccsid は 37・290・930・939・1390・1399（それ以外は !INVALID）。
 * 漢字混在の表はシフトコード（0E で入り 0F で戻る）。埋め込んだ表だけで変換する。
 */
object Ebcdic {
    /**
     * 文字列 → EBCDIC のバイト列。
     *
     * @param onError 0 エラー（!INVALID@位置）・1 代わりの文字（3F）・2 読み飛ばす
     */
    @JvmStatic
    fun encode(s: String, ccsid: Int, onError: Int): ByteArray {
        val c = EbcdicTables.codec(ccsid)
        if (onError < 0 || onError > 2) throw HikariKitError.invalidMsg("変換できない文字の扱いが不正です", ComErrorCodes.BAD_ENUM)
        return c.encode(codePointsOf(s), onError)
    }

    /**
     * EBCDIC のバイト列 → 文字列。
     *
     * @param onError 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす
     */
    @JvmStatic
    fun decode(data: ByteArray, ccsid: Int, onError: Int): String {
        val c = EbcdicTables.codec(ccsid)
        if (onError < 0 || onError > 2) throw HikariKitError.invalidMsg("読めないバイトの扱いが不正です", ComErrorCodes.BAD_ENUM)
        return c.decode(data, onError)
    }

    /** 変換できない最初の文字の位置（結合の並びは 1 つの単位）。無ければ -1。 */
    @JvmStatic
    fun findUnconvertible(s: String, ccsid: Int): Long {
        val c = EbcdicTables.codec(ccsid)
        val cps = codePointsOf(s)
        var i = 0
        while (i < cps.size) {
            val r = c.find(cps, i) ?: return i.toLong()
            i += r.length
        }
        return -1
    }

    /** EBCDIC として読めるか（シフトの閉じ忘れも誤り）。 */
    @JvmStatic
    fun isValid(data: ByteArray, ccsid: Int): Boolean {
        val c = EbcdicTables.codec(ccsid)
        return try {
            c.decode(data, 0)
            true
        } catch (e: HikariKitError) {
            false
        }
    }
}
