package com.mileagetechno.hikarikit.encoding

/** 文字列 → コードポイントの並び（サロゲートの組を 1 文字に。対のないサロゲートはそのまま 1 文字）。 */
internal fun codePointsOf(s: String): IntArray {
    var n = 0
    var i = 0
    while (i < s.length) {
        i += Character.charCount(s.codePointAt(i))
        n++
    }
    val out = IntArray(n)
    i = 0
    var k = 0
    while (i < s.length) {
        val cp = s.codePointAt(i)
        out[k++] = cp
        i += Character.charCount(cp)
    }
    return out
}

/** コードポイントの数（サロゲートの組を 1 文字に数える）。 */
internal fun codePointCountOf(s: String): Int = s.codePointCount(0, s.length)
