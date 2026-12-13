package com.mileagetechno.hikarikit.bizcore

/** 表（行 × 文字列の列）・一覧の引数の確かめと、文字の小さな部品。 */
object Table {
    /**
     * 表の各行の列の数が ncols のどれかでなければ、表の形の誤り（実行役では !PROTOCOL。§2.1）。行を上から順に確かめる。
     */
    fun <T : List<String>> needColumns(rows: List<T>, vararg ncols: Int): List<T> {
        for (r in rows) {
            var ok = false
            for (n in ncols) {
                if (r.size == n) {
                    ok = true
                    break
                }
            }
            if (!ok) {
                val sb = StringBuilder()
                for (i in ncols.indices) sb.append(if (i > 0) "・" else "").append(ncols[i])
                throw HikariKitError.shape("表の列の数が $sb ではありません")
            }
        }
        return rows
    }

    /** 全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする（NFKC は使わない）。 */
    fun fullwidthAsciiToHalf(s: String): String {
        var sb: StringBuilder? = null
        for (i in 0 until s.length) {
            val c = s[i]
            var r = c
            if (c.code in 0xFF01..0xFF5E) {
                r = (c.code - 0xFEE0).toChar()
            } else if (c.code == 0x3000) {
                r = ' '
            }
            if (r != c && sb == null) {
                sb = StringBuilder(s.length)
                sb.append(s, 0, i)
            }
            if (sb != null) sb.append(r)
        }
        return if (sb == null) s else sb.toString()
    }
}
