package com.mileagetechno.hikarikit.nayose

import com.mileagetechno.hikarikit.Vectors
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

/** 全言語共通の正解表（tests/vectors/nayose_*.tsv）で照合する */
class NayoseTest {

    private fun read(name: String): List<List<String>> = Vectors.readTsv(name).filter { !(it.size == 1 && it[0].isEmpty()) }

    /** 成功なら結果、HikariKitNayoseException なら "!INVALID" */
    private fun run(f: () -> String): String =
        try {
            f()
        } catch (e: HikariKitNayoseException) {
            "!INVALID"
        }

    private fun check(ng: MutableList<String>, expect: String, got: String, label: String) {
        if (expect != got) ng.add("$label\n  期待=[$expect]\n  結果=[$got]")
    }

    private fun done(ng: List<String>, count: Int) {
        assertTrue(count > 0)
        assertTrue(ng.isEmpty(), "${ng.size} 件の不一致\n" + ng.take(20).joinToString("\n"))
    }

    @Test
    fun 定数() {
        assertEquals(63, Nayose.STANDARD)
        assertEquals(255, Nayose.LOOSE)
        assertEquals(Nayose.WIDTH or Nayose.COMPAT or Nayose.KANJI or Nayose.SPACE or Nayose.CASE or Nayose.HYPHEN, Nayose.STANDARD)
        assertEquals(Nayose.STANDARD or Nayose.SYMBOL or Nayose.KANA_LOOSE, Nayose.LOOSE)
    }

    @Test
    fun テキストのそろえ() {
        val ng = ArrayList<String>()
        var n = 0
        for (file in listOf("nayose_text.tsv", "nayose_text_table.tsv")) {
            for (r in read(file)) {
                n++
                check(ng, r[2], run { Nayose.normalizeText(r[0], r[1].toInt()) }, "$file [${r[0]}] flags=${r[1]}")
            }
        }
        done(ng, n)
    }

    @Test
    fun 標準の漢字() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in read("nayose_kanji.tsv")) {
            n++
            check(ng, r[1], Nayose.standardKanji(r[0]), "kanji [${r[0]}]")
        }
        done(ng, n)
    }

    @Test
    fun 会社名() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in read("nayose_company.tsv")) {
            n++
            check(ng, r[3], run { Nayose.normalizeCompany(r[0], r[1].toInt(), r[2].toInt()) }, "company [${r[0]}] flags=${r[1]} mode=${r[2]}")
        }
        done(ng, n)
    }

    @Test
    fun 法人格の分解() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in read("nayose_company_parts.tsv")) {
            n++
            val p = Nayose.companyParts(r[0])
            check(ng, "${r[1]}\t${r[2]}\t${r[3]}", "${p.type}\t${p.position}\t${p.body}", "parts [${r[0]}]")
        }
        done(ng, n)
    }

    @Test
    fun 氏名() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in read("nayose_person.tsv")) {
            n++
            check(ng, r[2], run { Nayose.normalizePerson(r[0], r[1].toInt()) }, "person [${r[0]}] flags=${r[1]}")
        }
        done(ng, n)
    }

    @Test
    fun 読みのカナ() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in read("nayose_kana.tsv")) {
            n++
            check(ng, r[2], run { Nayose.normalizeKana(r[0], r[1].toInt()) }, "kana [${r[0]}] flags=${r[1]}")
        }
        done(ng, n)
    }

    @Test
    fun 住所() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in read("nayose_address.tsv")) {
            n++
            check(ng, r[2], run { Nayose.normalizeAddress(r[0], r[1].toInt()) }, "address [${r[0]}] flags=${r[1]}")
        }
        done(ng, n)
    }

    @Test
    fun 範囲外はエラー() {
        assertThrows(HikariKitNayoseException::class.java) { Nayose.normalizeText("a", -1) }
        assertThrows(HikariKitNayoseException::class.java) { Nayose.normalizeText("a", 256) }
        assertThrows(HikariKitNayoseException::class.java) { Nayose.normalizeCompany("a", 0, 3) }
        assertThrows(HikariKitNayoseException::class.java) { Nayose.normalizeCompany("a", 0, -1) }
        assertEquals("", Nayose.normalizeText("", 255))
    }

    @Test
    fun タブと改行も空白として取り除く() {
        assertEquals("山田太郎花子", Nayose.normalizeText("山田\t太郎\n花子", Nayose.SPACE))
        assertEquals("山田 太郎", Nayose.normalizePerson("\t山田 太郎\r\n", 0))
    }
}
