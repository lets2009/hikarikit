package com.mileagetechno.hikarikit.runner

import java.nio.charset.StandardCharsets
import java.nio.file.Files
import java.nio.file.Path
import java.nio.file.Paths
import java.util.TreeMap
import java.util.TreeSet
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.DynamicTest
import org.junit.jupiter.api.TestFactory

/**
 * 拡充の新しいモジュール（docs/porting-guide-4.md）の正解表（tests/vectors の `<モジュール>_*.tsv`）を、
 * 実行役（[Runner]）の入口から全件照合する。引数は見出しの `a`〜`h` の列を関数の引数の数だけ左から使い、
 * 値は実行役の書き方のまま（docs/runner-protocol.md）。実行役が呼べない関数（このビルドに無いモジュール）の行は照合しない。
 * システムプロパティ `hikarikit.modules`（カンマ区切り）で、照合するモジュールを絞れる。
 */
class ExpansionVectorsTest {
    class Row(val file: String, val fn: String, val args: List<String>, val expected: String)

    companion object {
        /** 拡充の新しいモジュール。ファイル名の先頭（`<モジュール>_`）の長いものから当てる。 */
        val MODULES = listOf(
            "time", "dates_terms", "kintai", "encoding", "text_check", "fixed", "csv", "numtext", "allocate",
            "kinshu", "decimal_format", "units", "migrate", "codemap", "reconcile_totals", "delta", "validate", "stats", "ranking",
            "aggregate", "ratio", "tree", "bom", "hiercode", "report", "chihouzei", "kokuho", "fukushi", "gyousei", "shuunou",
            "koumuin_kyuyo", "koumuin_teate", "kimatsu_kinben", "kyousai", "taishoku_teate", "tokubetsushoku", "shaho", "zaiko", "kessai",
            "tsuhan", "yoyaku", "compound",
        )

        fun dir(): Path {
            val p = System.getProperty("hikarikit.vectors") ?: System.getenv("HIKARIKIT_VECTORS") ?: "../tests/vectors"
            return Paths.get(p)
        }

        /** 関数 id のモジュール（先頭の語。dates.terms.* だけ dates_terms）。 */
        fun moduleOf(fn: String): String {
            if (fn.startsWith("dates.terms.")) return "dates_terms"
            val i = fn.indexOf('.')
            return if (i < 0) fn else fn.substring(0, i)
        }

        fun moduleOfFile(name: String): String? {
            var best: String? = null
            for (m in MODULES) if (name.startsWith(m + "_") && (best == null || m.length > best.length)) best = m
            return best
        }

        fun read(file: Path): List<Row> {
            val out = ArrayList<Row>()
            var header: List<String>? = null
            val text = String(Files.readAllBytes(file), StandardCharsets.UTF_8)
            for (raw in text.split("\n")) {
                val line = if (raw.endsWith("\r")) raw.substring(0, raw.length - 1) else raw
                if (line.startsWith("#") || (line.isEmpty() && header != null)) continue
                val cols = line.split("\t")
                if (header == null) {
                    header = cols
                    continue
                }
                val d = HashMap<String, String>()
                for (i in header.indices) d[header[i]] = if (i < cols.size) cols[i] else ""
                val args = ArrayList<String>()
                for (c in "abcdefgh") if (d.containsKey(c.toString())) args.add(d[c.toString()]!!)
                out.add(Row(file.fileName.toString(), d["fn"] ?: "", args, d["expected"] ?: ""))
            }
            return out
        }

        /** 実行役に 1 行流して、答え（エラーは !RANGE・!INVALID@場所 など）を返す。 */
        fun run(r: Runner, row: Row, nargs: Int): String {
            val sb = StringBuilder(row.fn)
            for (i in 0 until nargs) sb.append('\t').append(if (i < row.args.size) row.args[i] else "")
            val res = r.handle(sb.toString())!!
            if (res.startsWith("OK\t")) return res.substring(3)
            return res.split("\t", limit = 3)[1]
        }

        fun check(runner: Runner, module: String, rows: List<Row>) {
            val table = runner.table()
            val mine = TreeSet<String>()
            for (id in table.keys) if (moduleOf(id) == module) mine.add(id)
            if (mine.isEmpty()) return // このビルドに無いモジュール
            val counts = TreeMap<String, Int>()
            val ng = ArrayList<String>()
            val unknown = TreeSet<String>()
            var total = 0
            for (row in rows) {
                val en = table[row.fn]
                if (en == null) {
                    unknown.add(row.fn)
                    continue
                }
                total++
                counts.merge(row.fn, 1) { a, b -> a + b }
                val got = run(runner, row, en.types.size)
                if (got != row.expected) ng.add("${row.fn} ${row.args}\n  期待=[${row.expected}]\n  結果=[$got]")
            }
            assertEquals(ArrayList<String>(), ng.take(10), "$module: ${ng.size} 件の不一致（$total 件中）")
            for (id in mine) assertTrue(counts.containsKey(id), "正解表に行がありません: $id")
            assertEquals(TreeSet<String>(), unknown, "$module: 正解表にあるのに実行役に無い関数")
        }
    }

    @TestFactory
    fun 拡充のモジュールの正解表(): List<DynamicTest> {
        val runner = Runner()
        val sel = System.getProperty("hikarikit.modules")
        val only: List<String>? = if (sel == null || sel.isEmpty()) null else sel.split(",")
        val byModule = TreeMap<String, MutableList<Row>>()
        if (!Files.isDirectory(dir())) return ArrayList() // 正解表を書き出していない（bizcore だけを選んだときなど）
        val files = ArrayList<Path>()
        Files.newDirectoryStream(dir(), "*.tsv").use { ds -> for (p in ds) files.add(p) }
        files.sort()
        for (p in files) {
            val m = moduleOfFile(p.fileName.toString())
            if (m == null || (only != null && !only.contains(m))) continue
            byModule.getOrPut(m) { ArrayList() }.addAll(read(p))
        }
        return byModule.map { (module, rows) -> DynamicTest.dynamicTest(module) { check(runner, module, rows) } }
    }
}
