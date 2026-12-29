package com.mileagetechno.hikarikit.encoding

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError

/**
 * 利用者の変換表（JEF・KEIS・JIPS などを利用者が渡す）。書き方:
 * `so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1`。
 * `s:` は 1 バイト・`d:` は 2 バイト。`|1` は Unicode→バイトだけ・`|3` はバイト→Unicode だけ（省略は往復）。
 * 誤りは !INVALID@table:何番目。
 */
object Custom {
    /** 項目数の上限。 */
    private const val MAX_TABLE = 100000

    private fun hex(tok: String, n: Int): Int {
        if (tok.length != n) return -1
        for (c in tok) {
            if (!ReplaceMap.isHex(c)) return -1
        }
        return tok.toInt(16)
    }

    private fun parse(table: String): TableCodec {
        val items = if (table.isEmpty()) emptyList() else table.split(";")
        if (items.size > MAX_TABLE) throw HikariKitError.range("変換表の項目が多すぎます", EncodingErrorCodes.TABLE_TOO_LARGE)
        var so = -1
        var si = -1
        var soSet = false
        var siSet = false
        val sent = ArrayList<TableEntry>()
        val dent = ArrayList<TableEntry>()
        val seenS = HashSet<Int>()
        val seenD = HashSet<Int>()
        for (n in 1..items.size) {
            val item = items[n - 1]
            val where = "table:$n"
            if (item.startsWith("so=") || item.startsWith("si=")) {
                val v = hex(item.substring(3), 2)
                if (v < 0) throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE)
                if (item[1] == 'o') {
                    if (soSet) throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE)
                    so = v
                    soSet = true
                } else {
                    if (siSet) throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE)
                    si = v
                    siSet = true
                }
                continue
            }
            if (item.length < 3 || item[1] != ':' || (item[0] != 's' && item[0] != 'd') || item.indexOf('=') < 0) {
                throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE)
            }
            val single = item[0] == 's'
            val body = item.substring(2)
            val eq = body.indexOf('=')
            val left = body.substring(0, eq)
            var right = body.substring(eq + 1)
            var flag = 0
            val bar = right.indexOf('|')
            if (bar >= 0) {
                val fl = right.substring(bar + 1)
                right = right.substring(0, bar)
                if (fl != "0" && fl != "1" && fl != "3") throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE)
                flag = fl.toInt()
            }
            val code = hex(left, if (single) 2 else 4)
            if (code < 0 || !right.startsWith("U+")) throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE)
            val hs = right.substring(2).split("+")
            val cps = IntArray(hs.size)
            for (k in hs.indices) {
                val h = hs[k]
                val v = if (h.length in 4..6) hex(h, h.length) else -1
                if (v < 0 || v > 0x10FFFF || (v in 0xD800..0xDFFF)) throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE)
                cps[k] = v
            }
            if (cps.size > 2) throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE)
            val seen = if (single) seenS else seenD
            if (flag == 0 || flag == 3) {
                if (seen.contains(code)) throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE)
                seen.add(code)
            }
            (if (single) sent else dent).add(TableEntry(code, cps, flag))
        }
        if (soSet != siSet || (soSet && so == si)) throw HikariKitError.invalid("table:so", "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE)
        val sbytes = HashSet<Int>()
        for (e in sent) sbytes.add(e.code)
        if (soSet && (sbytes.contains(so) || sbytes.contains(si))) throw HikariKitError.invalid("table:so", "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE)
        if (!soSet) {
            for (e in dent) {
                if (sbytes.contains(e.code shr 8)) throw HikariKitError.invalid("table:lead", "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE)
            }
        }
        return TableCodec(sent, dent, if (soSet) so else -1, if (siSet) si else -1)
    }

    /** 表を読んで検査し、変換の項目数（so・si を除く）を返す。 */
    @JvmStatic
    fun checkTable(table: String): Long {
        try {
            return checkTableImpl(table)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CUSTOM_CHECK_TABLE, arrayOf<Any?>(table))
        }
    }

    private fun checkTableImpl(table: String): Long {
        parse(table)
        var cnt = 0L
        if (table.isNotEmpty()) {
            for (x in table.split(";")) {
                if (!x.startsWith("so=") && !x.startsWith("si=")) cnt++
            }
        }
        return cnt
    }

    /**
     * 文字列 → バイト列。
     *
     * @param onError 0 エラー・1 代わりの文字（3F）・2 読み飛ばす
     */
    @JvmStatic
    fun encode(s: String, table: String, onError: Int): ByteArray {
        try {
            return encodeImpl(s, table, onError)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CUSTOM_ENCODE, arrayOf<Any?>(s, table, onError))
        }
    }

    private fun encodeImpl(s: String, table: String, onError: Int): ByteArray {
        val c = parse(table)
        if (onError < 0 || onError > 2) throw HikariKitError.invalidMsg("変換できない文字の扱いが不正です", ComErrorCodes.BAD_ENUM)
        return c.encode(codePointsOf(s), onError)
    }

    /**
     * バイト列 → 文字列。
     *
     * @param onError 0 エラー・1 U+FFFD・2 読み飛ばす
     */
    @JvmStatic
    fun decode(data: ByteArray, table: String, onError: Int): String {
        try {
            return decodeImpl(data, table, onError)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CUSTOM_DECODE, arrayOf<Any?>(data, table, onError))
        }
    }

    private fun decodeImpl(data: ByteArray, table: String, onError: Int): String {
        val c = parse(table)
        if (onError < 0 || onError > 2) throw HikariKitError.invalidMsg("読めないバイトの扱いが不正です", ComErrorCodes.BAD_ENUM)
        return c.decode(data, onError)
    }
}
