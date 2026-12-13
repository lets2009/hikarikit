package com.mileagetechno.hikarikit.doitsu

import com.mileagetechno.hikarikit.Vectors
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

/** 全言語共通の正解表（tests/vectors/doitsu_*.tsv）で照合する */
class DoitsuTest {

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

    private fun parseList(s: String): List<String> = if (s.isEmpty()) emptyList() else splitEsc(s, '|').map { unesc(it) }

    private fun parseTable(s: String): List<List<String>> = if (s.isEmpty()) emptyList() else splitEsc(s, ';').map { parseList(it) }

    private fun fmtRows(rows: List<List<String>>): String = rows.joinToString(";") { it.joinToString("|") }

    private fun run(f: () -> String): String =
        try {
            f()
        } catch (e: HikariKitDoitsuException) {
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
    fun 二件の点数() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in read("doitsu_score_pair.tsv")) {
            n++
            check(ng, r[3], run { Score.pair(parseList(r[0]), parseList(r[1]), r[2]).toString() }, "pair spec=${r[2]}")
        }
        done(ng, n)
    }

    @Test
    fun 束ね() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in read("doitsu_cluster_group.tsv")) {
            n++
            check(ng, r[2], run { fmtRows(Cluster.group(parseTable(r[0]), r[1]).map { it.toList() }) }, "group #$n spec=${r[1]}")
        }
        done(ng, n)
    }

    @Test
    fun 比べた組() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in read("doitsu_cluster_pairs.tsv")) {
            n++
            check(ng, r[2], run { fmtRows(Cluster.pairs(parseTable(r[0]), r[1]).map { it.toList() }) }, "pairs #$n spec=${r[1]}")
        }
        done(ng, n)
    }

    @Test
    fun 結果の形() {
        val s = Score.pair(listOf("サンプル商事", "03-0000-1234"), listOf("サンプル商事株式会社", ""), "fields=1:company:1,2:phone:1")
        assertEquals(100, s.score)
        assertEquals(listOf(100, null), s.points)
        assertEquals("1:100,2:-", s.detail())
        val t = listOf(listOf("a"), listOf("a"), listOf("b"))
        assertEquals(
            listOf(GroupRow(1, 1, 1, 100, 2, 100), GroupRow(2, 1, 1, 100, 1, 100), GroupRow(3, 3, 3, 100, 0, 0)),
            Cluster.group(t, "fields=1:exact:1"),
        )
        assertEquals(listOf(PairRow(1, 2, 100, "1:100")), Cluster.pairs(t, "fields=1:exact:1"))
    }
}
