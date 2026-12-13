package com.mileagetechno.hikarikit.time

import com.mileagetechno.hikarikit.bizcore.Num
import com.mileagetechno.hikarikit.bizcore.Table

/** 読み取りの関数が使う小さな部品（内部用）。 */
internal object TimeText {
    private fun ws(c: Char): Boolean = c == ' ' || c == '\t' || c == '\r' || c == '\n'

    /** 人が書いた文字を読む前の整形：全角英数を半角にして、前後の空白（半角の空白・タブ・CR・LF）を取る（NFKC は使わない）。 */
    fun readText(text: String): String {
        val s = Table.fullwidthAsciiToHalf(text)
        var a = 0
        var b = s.length
        while (a < b && ws(s[a])) a++
        while (b > a && ws(s[b - 1])) b--
        return s.substring(a, b)
    }

    /** ASCII の 0〜9 だけか（空は偽） */
    fun digits(s: String): Boolean = Num.isAsciiDigits(s)

    /** 2 桁以上の 0 埋め */
    fun pad2(v: Long): String = if (v < 10) "0$v" else v.toString()

    fun pad2(v: Int): String = pad2(v.toLong())
}
