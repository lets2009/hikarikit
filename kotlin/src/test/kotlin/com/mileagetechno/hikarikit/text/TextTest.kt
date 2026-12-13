package com.mileagetechno.hikarikit.text

import com.mileagetechno.hikarikit.Vectors
import com.mileagetechno.hikarikit.Vectors.check
import com.mileagetechno.hikarikit.Vectors.failIfAny
import org.junit.jupiter.api.Assertions.assertArrayEquals
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertNotNull
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test
import java.nio.charset.Charset

/** 全言語共通の正解表（tests/vectors/text_*.tsv）で照合する */
class TextTest {

    /** 成功なら結果、HikariKitTextException なら "!INVALID@位置" */
    private fun run(f: () -> String): String =
        try {
            f()
        } catch (e: HikariKitTextException) {
            "!INVALID@${e.index}"
        }

    private fun hex(b: ByteArray): String = b.joinToString("") { (it.toInt() and 0xFF).toString(16).uppercase().padStart(2, '0') }

    @Test
    fun 全角から半角() {
        val ng = ArrayList<String>()
        val rows = Vectors.readTsv("text_hankaku.tsv")
        for (r in rows) check(ng, r[2], Kana.toHankaku(r[0], r[1].toInt()), "hankaku [${r[0]}] flags=${r[1]}")
        assertTrue(rows.isNotEmpty())
        failIfAny(ng)
    }

    @Test
    fun 半角から全角() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("text_zenkaku.tsv")) check(ng, r[2], Kana.toZenkaku(r[0], r[1].toInt()), "zenkaku [${r[0]}] flags=${r[1]}")
        failIfAny(ng)
    }

    @Test
    fun ひらがなとカタカナ() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("text_kana.tsv")) {
            check(ng, r[1], Kana.hiraganaToKatakana(r[0]), "hira→kata [${r[0]}]")
            check(ng, r[2], Kana.katakanaToHiragana(r[0]), "kata→hira [${r[0]}]")
        }
        failIfAny(ng)
    }

    @Test
    fun 全銀カナ() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("text_zengin.tsv")) {
            val ext = r[1] == "1"
            check(ng, r[2], run { Zengin.toZengin(r[0], ext) }, "zengin [${r[0]}] ext=${r[1]}")
            check(ng, r[3], run { hex(Zengin.toZenginBytes(r[0], ext)) }, "zenginBytes [${r[0]}]")
        }
        failIfAny(ng)
    }

    @Test
    fun 口座名義の略語() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("text_zengin_name.tsv")) {
            check(ng, r[2], run { Zengin.accountName(r[0], r[1] == "1") }, "accountName [${r[0]}] ext=${r[1]}")
        }
        failIfAny(ng)
    }

    @Test
    fun CP932() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("text_cp932.tsv")) {
            check(ng, r[1], Cp932.findNonCp932(r[0]), "find [${r[0]}]")
            check(ng, r[2], Cp932.toCp932Safe(r[0]), "safe [${r[0]}]")
            check(ng, r[3], Cp932.findNonCp932(Cp932.toCp932Safe(r[0])), "safe→find [${r[0]}]")
            check(ng, r[1] == "-1", Cp932.isCp932(r[0]), "is [${r[0]}]")
        }
        failIfAny(ng)
    }

    @Test
    fun CP932の表はJavaのMS932と一致する() {
        // JVM の MS932 で「変換して読み戻して同じ」になる BMP の文字と、表が全部一致するか
        val ms932 = Charset.forName("MS932")
        val ng = ArrayList<String>()
        for (c in 0..0xFFFF) {
            if (c in 0xD800..0xDFFF) {
                assertFalse(Cp932.isCp932Char(c))
                continue
            }
            val s = c.toChar().toString()
            val roundTrip = ms932.newEncoder().canEncode(s) && String(s.toByteArray(ms932), ms932) == s
            if (roundTrip != Cp932.isCp932Char(c)) {
                ng.add("U+" + c.toString(16).uppercase().padStart(4, '0') + " 表=${Cp932.isCp932Char(c)} MS932=$roundTrip")
            }
        }
        failIfAny(ng)
    }

    @Test
    fun その他() {
        // タブは TSV に書けないのでここで
        assertEquals(5, assertThrows(HikariKitTextException::class.java) { Zengin.toZengin("ﾔﾏﾀﾞ \tﾀﾛｳ", false) }.index)
        // サロゲートペアを壊さない・位置はコードポイントで数える
        assertEquals("𠮷ABC", Kana.toHankaku("𠮷ＡＢＣ", Kana.ALL))
        assertEquals(2, assertThrows(HikariKitTextException::class.java) { Zengin.toZengin("ヤマ𠮷", false) }.index)
        assertEquals(2, Cp932.findNonCp932("あい𠮷う"))
        // 略語表
        assertEquals("ｶ", Zengin.findAbbreviation("株式会社")!!.kana)
        assertEquals(Zengin.Category.BUSINESS, Zengin.findAbbreviation("生命保険")!!.category)
        assertNull(Zengin.findAbbreviation("株式"))
        assertEquals(64, Zengin.abbreviations().size)
        // 全銀の結果は必ず MS932 の 1 バイト文字
        val b = Zengin.toZenginBytes("ヤマダ￥タロウ", true)
        val ms = Charset.forName("MS932")
        assertArrayEquals(b, String(b, ms).replace('¥', '\\').toByteArray(ms))
        assertNotNull(Kana.toZenkaku("", Kana.ALL))
    }
}
