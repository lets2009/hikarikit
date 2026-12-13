package com.mileagetechno.hikarikit.encoding

/**
 * CP932 の 2 バイト文字の表（Cp932Data の本文から作る。最初に使うときに 1 回だけ読む）。`DEC` は 2 バイトのコード → Unicode（0 は無い）、
 * `ENC` は Unicode（BMP）→ 2 バイトのコード（0 は無い）。同じ字が複数のコードに当たるときは
 * 「JIS の区 → NEC 13 区（87）→ IBM 拡張（FA〜FC）→ NEC 選定 IBM 拡張（ED・EE）」の順で最初のものを使う（Windows と同じ向き）。
 */
internal object Cp932Table {
    val DEC = IntArray(0x10000)
    val ENC = IntArray(0x10000)

    init {
        val t = Cp932Data.text()
        var pos = 0
        val n = t.length
        while (pos < n) {
            var e = t.indexOf('\n', pos)
            if (e < 0) e = n
            if (e > pos) {
                val s1 = t.indexOf(' ', pos)
                val s2 = t.indexOf(' ', s1 + 1)
                val code = t.substring(pos, s1).toInt(16)
                val uni = t.substring(s1 + 1, s2).toInt(16)
                val cnt = t.substring(s2 + 1, e).toInt()
                for (k in 0 until cnt) DEC[code + k] = uni + k
            }
            pos = e + 1
        }
        for (code in 0 until 0x10000) {
            val u = DEC[code]
            if (u != 0) {
                val cur = ENC[u]
                if (cur == 0 || rank(code) < rank(cur) || (rank(code) == rank(cur) && code < cur)) ENC[u] = code
            }
        }
    }

    private fun rank(code: Int): Int {
        val a = code shr 8
        return when {
            a == 0x87 -> 1
            a in 0xFA..0xFC -> 2
            a == 0xED || a == 0xEE -> 3
            else -> 0
        }
    }
}
