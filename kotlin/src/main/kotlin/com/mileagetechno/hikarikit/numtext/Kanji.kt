package com.mileagetechno.hikarikit.numtext

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import java.math.BigInteger

/** 漢数字・大字を数にする・位取りの漢数字（二〇二六）にする。 */
object Kanji {
    private const val KANJI_MAX = 60
    private val VALUE_LIMIT: BigInteger = BigInteger.TEN.pow(16)
    private const val DIGITS = "〇一二三四五六七八九"

    /** 数字の字の値。数字でなければ −1。壱弐参も 1 2 3。 */
    private fun digit(c: Char): Int {
        val k = DIGITS.indexOf(c)
        if (k >= 0) return k
        return when (c) {
            '壱' -> 1
            '弐' -> 2
            '参' -> 3
            else -> -1
        }
    }

    private fun smallOrder(c: Char): Int = when (c) {
        '十', '拾' -> 1
        '百' -> 2
        '千' -> 3
        else -> -1
    }

    private fun bigOrder(c: Char): Int = when (c) {
        '万' -> 1
        '億' -> 2
        '兆' -> 3
        else -> -1
    }

    /**
     * 漢数字・大字（一万二千・壱万弐千・金壱万円也・二〇二六）を数にする。money の書き出しの逆。読めなければ PARSE（60 文字まで）。
     * 位取りの書き方（二〇二六）は 16 桁を超えると RANGE。
     */
    @JvmStatic
    fun parse(text: String): Long {
        try {
            return parseImpl(text)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_KANJI_PARSE, arrayOf<Any?>(text))
        }
    }

    private fun parseImpl(text: String): Long {
        if (text.codePointCount(0, text.length) > KANJI_MAX) throw HikariKitError.parse("文字列が長すぎます", null, NumtextErrorCodes.TEXT_TOO_LONG)
        var t = text
        if (t.startsWith("金")) t = t.substring(1)
        if (t.endsWith("円也")) t = t.substring(0, t.length - 2) else if (t.endsWith("円")) t = t.substring(0, t.length - 1)
        if (t.isEmpty()) throw HikariKitError.parse("数字がありません", null, NumtextErrorCodes.NOT_A_NUMBER)
        if (t == "零") return 0
        if (t.all { digit(it) >= 0 }) {
            if (t.length > 16) throw HikariKitError.range("桁数が多すぎます", NumtextErrorCodes.TOO_MANY_DIGITS)
            var v = 0L
            for (c in t) v = v * 10 + digit(c)
            return v
        }
        var pos = 0
        val n = t.length
        var lastBig = 4
        var total = BigInteger.ZERO
        while (true) {
            var sec = BigInteger.ZERO
            var lastSmall = 4
            var anyTerm = false
            while (true) {
                var d = -1
                if (pos < n && digit(t[pos]) >= 0 && t[pos] != '〇') {
                    d = digit(t[pos])
                    pos++
                }
                if (pos < n && smallOrder(t[pos]) > 0) {
                    val o = smallOrder(t[pos])
                    if (o >= lastSmall) throw HikariKitError.parse("単位の順序が不正です", null, NumtextErrorCodes.BAD_UNIT_ORDER)
                    sec = sec.add(BigInteger.valueOf((if (d < 0) 1 else d).toLong()).multiply(Num.pow10(o)))
                    lastSmall = o
                    pos++
                    anyTerm = true
                    continue
                }
                if (d >= 0) {
                    sec = sec.add(BigInteger.valueOf(d.toLong()))
                    anyTerm = true
                }
                break
            }
            if (!anyTerm) throw HikariKitError.parse("数字がありません", null, NumtextErrorCodes.NOT_A_NUMBER)
            if (pos < n && bigOrder(t[pos]) > 0) {
                val o = bigOrder(t[pos])
                if (o >= lastBig) throw HikariKitError.parse("単位の順序が不正です", null, NumtextErrorCodes.BAD_UNIT_ORDER)
                total = total.add(sec.multiply(Num.pow10(4 * o)))
                lastBig = o
                pos++
                if (pos == n) break
                continue
            }
            total = total.add(sec)
            if (pos != n) throw HikariKitError.parse("読めない文字があります", null, NumtextErrorCodes.NOT_A_NUMBER)
            break
        }
        return total.toLong()
    }

    /** 数を位取りの漢数字（2026 → 二〇二六）にする。0 以上 1 京未満。外は RANGE。 */
    @JvmStatic
    fun toPositional(number: Long): String {
        try {
            return toPositionalImpl(number)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_KANJI_TO_POSITIONAL, arrayOf<Any?>(number))
        }
    }

    private fun toPositionalImpl(number: Long): String {
        Num.checkLongArg(number)
        if (number < 0 || BigInteger.valueOf(number) >= VALUE_LIMIT) throw HikariKitError.range("範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE)
        return number.toString().map { DIGITS[it - '0'] }.joinToString("")
    }
}
