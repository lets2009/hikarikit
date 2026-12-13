package com.mileagetechno.hikarikit

import java.nio.charset.StandardCharsets
import java.nio.file.Files
import java.nio.file.Path
import java.nio.file.Paths
import java.time.LocalDate

/** 全言語共通の正解表（tests/vectors）を読む。場所は -Dhikarikit.vectors か環境変数 HIKARIKIT_VECTORS、無ければ ../tests/vectors */
object Vectors {
    fun dir(): Path {
        val p = System.getProperty("hikarikit.vectors") ?: System.getenv("HIKARIKIT_VECTORS") ?: "../tests/vectors"
        return Paths.get(p)
    }

    /** CSV（日付モジュール）: 空行・# 行・見出しを除く。末尾の空の列も残す */
    fun readCsv(name: String): List<List<String>> = read(name, ",", true)

    /** TSV（文字・番号モジュール）: # 行・見出しを除く */
    fun readTsv(name: String): List<List<String>> = read(name, "\t", false)

    private fun read(name: String, sep: String, skipEmpty: Boolean): List<List<String>> {
        val rows = ArrayList<List<String>>()
        var header = true
        for (line in Files.readAllLines(dir().resolve(name), StandardCharsets.UTF_8)) {
            if (line.startsWith("#") || (skipEmpty && line.isEmpty())) continue
            if (header) {
                header = false
                continue
            }
            rows.add(line.split(sep))
        }
        return rows
    }

    /** 食い違いがあれば全部まとめて失敗にする */
    fun failIfAny(ng: List<String>, limit: Int = 30) {
        if (ng.isNotEmpty()) {
            org.junit.jupiter.api.Assertions.fail<Unit>("${ng.size} 件の不一致\n" + ng.take(limit).joinToString("\n"))
        }
    }

    fun check(ng: MutableList<String>, expect: Any?, got: Any?, label: String) {
        if (expect.toString() != got.toString()) ng.add("$label 期待=$expect 結果=$got")
    }

    fun parseDates(s: String): Set<LocalDate> =
        if (s.isEmpty()) emptySet() else s.split(";").map { LocalDate.parse(it) }.toSet()

    // ---- 日付の拡充・旧暦（dates_calc・dates_text・dates_calendar・koyomi）の正解表を、関数ごとに引く補助
    /** 形は YYYY-MM-DD だが存在しない日（実行役の取り決めでは !INVALID）。 */
    class ArgInvalid(message: String) : RuntimeException(message) {
        /** 例外の種類（outcome が !INVALID にする） */
        val kind: String get() = "INVALID"
    }

    /** 1 つの関数の呼び出し（引数は表の a〜e の文字列）。 */
    fun interface Call {
        fun call(a: String, b: String, c: String, d: String, e: String): Any?
    }

    /** 見出し `fn a b c d e expected` の TSV。見出しとコメントを除き、7 列にそろえる（足りない末尾は空）。 */
    fun readExt(name: String): List<List<String>> =
        readTsv(name).filter { !(it.size == 1 && it[0].isEmpty()) }.map { r -> List(7) { i -> if (i < r.size) r[i] else "" } }

    /** 正解表の日付の引数 → LocalDate。存在しない日（2100-02-29・0000-01-01）は ArgInvalid。 */
    fun date(s: String): LocalDate {
        try {
            val d = LocalDate.parse(s)
            if (d.year < 1) throw ArgInvalid("存在しない日付です: $s")
            return d
        } catch (e: java.time.DateTimeException) {
            throw ArgInvalid("存在しない日付です: $s")
        }
    }

    private fun cellEscape(s: String): String =
        s.replace("\\", "\\\\").replace(";", "\\;").replace("|", "\\|").replace("\t", "\\t").replace("\n", "\\n")

    /** 戻り値を、実行役の取り決めと同じ書き方の文字列にする（日付は YYYY-MM-DD・真偽は true/false・値なしは !NULL・
     *  一覧は | でつなぐ・表は行を ; 列を | でつなぐ）。 */
    fun wire(v: Any?): String {
        if (v == null) return "!NULL"
        if (v is Boolean) return if (v) "true" else "false"
        if (v is List<*>) {
            return if (v.isNotEmpty() && v[0] is List<*>) {
                v.joinToString(";") { row -> (row as List<*>).joinToString("|") { cellEscape(it.toString()) } }
            } else {
                v.joinToString("|") { wire(it) }
            }
        }
        return v.toString()
    }

    private fun prop(e: Throwable, name: String): Any? =
        try {
            e.javaClass.getMethod(name).invoke(e)
        } catch (ex: ReflectiveOperationException) {
            null
        }

    /** 呼び出しの結果を wire() の書き方で返す。日付モジュールの例外は !RANGE・!INVALID・!PARSE（場所つきは !INVALID@場所）。 */
    fun outcome(c: Call, a: List<String>): String =
        try {
            wire(c.call(a[0], a[1], a[2], a[3], a[4]))
        } catch (e: Exception) {
            val kind = prop(e, "getKind") ?: throw e
            val k = if (kind is Enum<*>) kind.name else kind.toString()
            val where = prop(e, "getWhere")
            "!" + k + (if (where != null) "@$where" else "")
        }

    /**
     * fns（関数 id → 呼び出し）を、正解表 tables の行で全件照合する。どの関数にも 1 行以上あること、不一致が無いことを確かめる。
     * 照合した行の総数を返す。
     */
    fun checkExt(fns: Map<String, Call>, vararg tables: String): Int {
        val all = tables.map { readExt(it) }
        var count = 0
        val ng = ArrayList<String>()
        for ((fid, call) in fns.toSortedMap()) {
            var rows = 0
            for (table in all) {
                for (r in table) {
                    if (r[0] != fid) continue
                    rows++
                    val args = r.subList(1, 6)
                    val got = outcome(call, args)
                    if (got != r[6]) ng.add("$fid $args\n  期待=[${r[6]}]\n  結果=[$got]")
                }
            }
            org.junit.jupiter.api.Assertions.assertTrue(rows > 0, "正解表に行がありません: $fid")
            count += rows
        }
        org.junit.jupiter.api.Assertions.assertEquals(emptyList<String>(), ng.take(10), "${ng.size} 件の不一致（$count 件中）")
        return count
    }
}
