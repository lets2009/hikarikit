package com.mileagetechno.hikarikit.money

import com.mileagetechno.hikarikit.Vectors
import com.mileagetechno.hikarikit.Vectors.check
import com.mileagetechno.hikarikit.Vectors.failIfAny
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

/** 全言語共通の正解表（tests/vectors/money_*.tsv）で照合する */
class MoneyTest {

    private fun run(f: () -> Any?): String =
        try {
            f().toString()
        } catch (e: HikariKitMoneyException) {
            "!INVALID"
        }

    @Test
    fun 端数処理() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in Vectors.readTsv("money_round.tsv")) {
            for (m in 0 until 4) {
                val mode = Rounding.ofCode(m)
                check(ng, r[2 + m], run { Tax.round(r[0].toLong(), r[1].toLong(), mode) }, "round ${r[0]}/${r[1]} $mode")
                n++
            }
        }
        println("端数処理 $n 件")
        failIfAny(ng)
    }

    @Test
    fun 外税() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("money_tax.tsv")) {
            for (m in 0 until 4) {
                val mode = Rounding.ofCode(m)
                val net = r[0].toLong()
                val rate = r[1].toInt()
                check(ng, r[2 + m], run { Tax.taxOfNet(net, rate, mode) }, "tax $net $rate% $mode")
                if (!r[2 + m].startsWith("!")) {
                    check(ng, (net + r[2 + m].toLong()).toString(), run { Tax.grossOfNet(net, rate, mode) }, "gross $net")
                }
            }
        }
        failIfAny(ng)
    }

    @Test
    fun 内税() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("money_tax_included.tsv")) {
            for (m in 0 until 4) {
                val mode = Rounding.ofCode(m)
                val gross = r[0].toLong()
                val rate = r[1].toInt()
                check(ng, r[2 + m], run { Tax.taxInGross(gross, rate, mode) }, "taxIn $gross $rate% $mode")
                if (!r[2 + m].startsWith("!")) {
                    check(ng, (gross - r[2 + m].toLong()).toString(), run { Tax.netOfGross(gross, rate, mode) }, "net $gross")
                }
            }
        }
        failIfAny(ng)
    }

    @Test
    fun インボイス() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("money_invoice.tsv")) {
            val lines = ArrayList<Tax.Line>()
            for (p in r[0].split(";")) {
                if (p.isNotEmpty()) {
                    val x = p.split(":")
                    lines.add(Tax.Line(x[0].toInt(), x[1].toLong()))
                }
            }
            val inclusive = r[1] == "1"
            val mode = Rounding.ofCode(r[2].toInt())
            check(ng, r[3], run {
                Tax.invoice(lines, inclusive, mode).joinToString(";") { "${it.rate}:${it.net}:${it.tax}:${it.gross}" }
            }, "invoice [${r[0]}] inclusive=${r[1]} mode=${r[2]}")
        }
        failIfAny(ng)
    }

    @Test
    fun 漢数字と大字() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("money_kanji.tsv")) {
            val n = r[0].toLong()
            check(ng, r[1], run { KanjiNumbers.toKanji(n) }, "kanji $n")
            check(ng, r[2], run { KanjiNumbers.toDaiji(n) }, "daiji $n")
            check(ng, r[3], run { KanjiNumbers.receiptAmount(n) }, "receipt $n")
        }
        for (r in Vectors.readTsv("money_commas.tsv")) check(ng, r[1], run { KanjiNumbers.withCommas(r[0].toLong()) }, "commas ${r[0]}")
        failIfAny(ng)
    }

    @Test
    fun その他() {
        assertThrows(HikariKitMoneyException::class.java) { Rounding.ofCode(4) }
        assertThrows(HikariKitMoneyException::class.java) { Tax.round(1, 0, Rounding.DOWN) }
        assertEquals(-2L, Tax.round(-3, 2, Rounding.HALF_UP))
        // 端数処理の境目: 大きな数でも桁あふれしない
        assertEquals(Long.MAX_VALUE / 2 + 1, Tax.round(Long.MAX_VALUE, 2, Rounding.HALF_UP))
        assertTrue(Rounding.HALF_EVEN.code == 3)
    }
}
