package com.mileagetechno.hikarikit.money

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes

/**
 * 数を漢数字・大字で書く。0 以上 1 京（10^16）未満。
 *
 * - 漢数字: 12345 → 一万二千三百四十五（十・百・千の前の 一 は書かない。万・億・兆の前は書く）
 * - 大字: 12345 → 壱万弐千参百四拾五（壱 弐 参 拾 を使い、十・百・千の前の 1 も書く。書き換えを防ぐため）
 */
object KanjiNumbers {
    private const val DIGITS = "〇一二三四五六七八九"
    private val GROUP_UNITS = arrayOf("", "万", "億", "兆")
    private const val MAX = 10_000_000_000_000_000L

    /** 漢数字。0 は「零」 */
    fun toKanji(n: Long): String = try {
        toKanjiImpl(n)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_KANJI_NUMBERS_TO_KANJI, arrayOf<Any?>(n))
    }

    private fun toKanjiImpl(n: Long): String = build(n, false)

    /** 大字（壱 弐 参 拾）。0 は「零」 */
    fun toDaiji(n: Long): String = try {
        toDaijiImpl(n)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_KANJI_NUMBERS_TO_DAIJI, arrayOf<Any?>(n))
    }

    private fun toDaijiImpl(n: Long): String = build(n, true)

    /** 領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上） */
    fun receiptAmount(n: Long): String {
        try {
            return receiptAmountImpl(n)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT, arrayOf<Any?>(n))
        }
    }

    private fun receiptAmountImpl(n: Long): String {
        if (n <= 0 || n >= MAX) throw HikariKitMoneyException("金額が範囲外です（1 以上 1 京未満）", MoneyErrorCodes.RECEIPT_AMOUNT_OUT_OF_RANGE)
        return "金" + toDaiji(n) + "円也"
    }

    /** 3 桁区切り（-1234567 → -1,234,567） */
    fun withCommas(n: Long): String {
        try {
            return withCommasImpl(n)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_KANJI_NUMBERS_WITH_COMMAS, arrayOf<Any?>(n))
        }
    }

    private fun withCommasImpl(n: Long): String {
        if (n == Long.MIN_VALUE) throw HikariKitMoneyException("範囲外です", ComErrorCodes.INT64_MIN)
        val s = Math.abs(n).toString()
        val sb = StringBuilder()
        val first = if (s.length % 3 == 0) 3 else s.length % 3
        sb.append(s, 0, first)
        var i = first
        while (i < s.length) {
            sb.append(',').append(s, i, i + 3)
            i += 3
        }
        return (if (n < 0) "-" else "") + sb
    }

    private fun build(n: Long, daiji: Boolean): String {
        if (n < 0 || n >= MAX) throw HikariKitMoneyException("範囲外です（0 以上 1 京未満）", MoneyErrorCodes.KANJI_OUT_OF_RANGE)
        if (n == 0L) return "零"
        val sb = StringBuilder()
        val pow = longArrayOf(1L, 10_000L, 100_000_000L, 1_000_000_000_000L)
        val vals = intArrayOf(1000, 100, 10, 1)
        val units = arrayOf("千", "百", "十", "")
        for (gi in 3 downTo 0) {
            val g = (n / pow[gi] % 10000).toInt()
            if (g == 0) continue
            for (k in 0 until 4) {
                val d = g / vals[k] % 10
                if (d == 0) continue
                if (!(d == 1 && k < 3 && !daiji)) sb.append(digit(d, daiji))
                sb.append(if (daiji && k == 2) "拾" else units[k])
            }
            sb.append(GROUP_UNITS[gi])
        }
        return sb.toString()
    }

    private fun digit(d: Int, daiji: Boolean): Char {
        if (daiji) {
            when (d) {
                1 -> return '壱'
                2 -> return '弐'
                3 -> return '参'
            }
        }
        return DIGITS[d]
    }
}
