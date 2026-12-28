package com.mileagetechno.hikarikit.encoding

import com.mileagetechno.hikarikit.bizcore.HikariKitError

/** 外字の置き換え表（`U+XXXX=U+YYYY,U+ZZZZ;…`）の読み取り。 */
internal object ReplaceMap {
    /** 置き換え表の項目数の上限。 */
    const val MAX_MAP = 10000

    fun isHex(c: Char): Boolean = (c in '0'..'9') || (c in 'a'..'f') || (c in 'A'..'F')

    /** `U+` と 16 進 4〜6 桁（サロゲートと U+10FFFF 超は不可）。誤りは -1。 */
    private fun parseU(tok: String): Int {
        if (!tok.startsWith("U+")) return -1
        val h = tok.substring(2)
        if (h.length < 4 || h.length > 6) return -1
        for (c in h) {
            if (!isHex(c)) return -1
        }
        val v = h.toInt(16)
        if (v > 0x10FFFF || (v in 0xD800..0xDFFF)) return -1
        return v
    }

    /** 置き換え表 → {元の 1 文字: 置き換えの文字（コードポイントの並び）}。誤りは !INVALID@map:何番目（1 始まり）。 */
    fun parse(m: String): Map<Int, IntArray> {
        val out = HashMap<Int, IntArray>()
        if (m.isEmpty()) return out
        val items = m.split(";")
        if (items.size > MAX_MAP) throw HikariKitError.range("置き換え表の項目が多すぎます", EncodingErrorCodes.TABLE_TOO_LARGE)
        for (n in 1..items.size) {
            val item = items[n - 1]
            val where = "map:$n"
            val eq = item.indexOf('=')
            if (eq < 0) throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_REPLACE_TABLE)
            val src = parseU(item.substring(0, eq))
            if (src < 0) throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_REPLACE_TABLE)
            val right = item.substring(eq + 1)
            var dst = IntArray(0)
            if (right.isNotEmpty()) {
                val toks = right.split(",")
                dst = IntArray(toks.size)
                for (k in toks.indices) {
                    val v = parseU(toks[k])
                    if (v < 0) throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_REPLACE_TABLE)
                    dst[k] = v
                }
            }
            if (dst.size > 8 || out.containsKey(src)) throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_REPLACE_TABLE)
            out[src] = dst
        }
        return out
    }
}
