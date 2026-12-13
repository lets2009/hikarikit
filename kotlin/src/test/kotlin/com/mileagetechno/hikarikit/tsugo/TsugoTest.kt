package com.mileagetechno.hikarikit.tsugo

import com.mileagetechno.hikarikit.Vectors
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

/** 全言語共通の正解表（tests/vectors/tsugo_*.tsv）で照合する */
class TsugoTest {

    private fun read(name: String): List<List<String>> = Vectors.readTsv(name).filter { !(it.size == 1 && it[0].isEmpty()) }

    /** 表の書き方（行 ; 列 |。セルの中の ; | \ は \ で逃がす）で区切る。「\」で始まる 2 文字は 1 つとして扱う。 */
    private fun splitEsc(s: String, sep: Char): List<String> {
        val parts = ArrayList<String>()
        val cur = StringBuilder()
        var i = 0
        while (i < s.length) {
            val c = s[i]
            if (c == '\\' && i + 1 < s.length) {
                cur.append(s, i, i + 2)
                i += 2
            } else if (c == sep) {
                parts.add(cur.toString())
                cur.setLength(0)
                i++
            } else {
                cur.append(c)
                i++
            }
        }
        parts.add(cur.toString())
        return parts
    }

    private fun unesc(s: String): String {
        val out = StringBuilder()
        var i = 0
        while (i < s.length) {
            if (s[i] == '\\' && i + 1 < s.length) {
                out.append(s[i + 1])
                i += 2
            } else {
                out.append(s[i])
                i++
            }
        }
        return out.toString()
    }

    private fun parseTable(s: String): List<List<String>> =
        if (s.isEmpty()) emptyList() else splitEsc(s, ';').map { r -> splitEsc(r, '|').map { unesc(it) } }

    private fun fmt(result: List<MatchRow>): String = result.joinToString(";") { it.toList().joinToString("|") }

    private fun run(f: () -> String): String =
        try {
            f()
        } catch (e: HikariKitTsugoException) {
            "!INVALID"
        }

    private fun check(ng: MutableList<String>, expect: String, got: String, label: String) {
        if (expect != got) ng.add("$label\n  期待=[$expect]\n  結果=[$got]")
    }

    private fun done(ng: List<String>, count: Int) {
        assertTrue(count > 0)
        assertTrue(ng.isEmpty(), "${ng.size} 件の不一致\n" + ng.take(10).joinToString("\n"))
    }

    @Test
    fun 突合() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in read("tsugo_reconcile.tsv")) {
            n++
            check(ng, r[3], run { fmt(Match.reconcile(parseTable(r[0]), parseTable(r[1]), r[2])) }, "reconcile spec=${r[2]}")
        }
        done(ng, n)
    }

    @Test
    fun 件数() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in read("tsugo_summary.tsv")) {
            n++
            check(ng, r[1], run { Match.summary(parseTable(r[0]).map { MatchRow(it[0], 0, 0, "") }) }, "summary [${r[0]}]")
        }
        done(ng, n)
    }

    @Test
    fun 合算() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in read("tsugo_find.tsv")) {
            n++
            check(ng, r[3], run {
                val amounts = if (r[0].isEmpty()) emptyList() else r[0].split("|").map { it.toLong() }
                Combination.find(amounts, r[1].toLong(), r[2]).joinToString("|")
            }, "find ${r[0]} -> ${r[1]} spec=${r[2]}")
        }
        done(ng, n)
    }

    @Test
    fun 結果の行() {
        val l = listOf(listOf("A", "1"))
        val r = listOf(listOf("A", "2"), listOf("B", "1"))
        val res = Match.reconcile(l, r, "key=1:1;cmp=2:2:amount:0")
        assertEquals(listOf(MatchRow("DIFF", 1, 1, "1"), MatchRow("RIGHT", 0, 2, "")), res)
        assertEquals("DIFF", res[0].status)
        assertEquals(listOf("DIFF", "1", "1", "1"), res[0].toList())
    }
}
