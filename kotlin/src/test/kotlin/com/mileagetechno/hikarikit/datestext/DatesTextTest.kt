package com.mileagetechno.hikarikit.datestext

import com.mileagetechno.hikarikit.Vectors
import com.mileagetechno.hikarikit.date.HikariKitDateException
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test
import java.time.LocalDate

/** 日付の読み書きモジュールのテスト（全言語共通の正解表 dates_ext_text_*.tsv を、全関数・全件で照合）。 */
class DatesTextTest {
    @Test
    fun 全関数の正解表() {
        val f = HashMap<String, Vectors.Call>()
        f["dates.text.parse_date"] = Vectors.Call { a, b, c, d, e -> DateText.parseDate(a) }
        f["dates.text.format_date"] = Vectors.Call { a, b, c, d, e -> DateText.formatDate(Vectors.date(a), b) }
        f["dates.text.format_range"] = Vectors.Call { a, b, c, d, e -> DateText.formatRange(Vectors.date(a), Vectors.date(b), c.toInt()) }
        f["dates.text.parse_year_month"] = Vectors.Call { a, b, c, d, e -> DateText.parseYearMonth(a) }
        f["dates.text.format_year_month"] = Vectors.Call { a, b, c, d, e -> DateText.formatYearMonth(a, b.toInt()) }
        assertEquals(5, f.size)
        val n = Vectors.checkExt(f, "dates_ext_text_parse.tsv", "dates_ext_text_format.tsv")
        assertTrue(n > 800, "照合した行数: $n")
        println("dates_text: 5 関数・$n 行を照合")
    }

    @Test
    fun いくつかの値() {
        assertEquals(LocalDate.of(2026, 12, 10), DateText.parseDate("令和8年12月10日(木)"))
        assertEquals(LocalDate.of(2026, 12, 10), DateText.parseDate("２０２６/１２/１０"))
        assertEquals("2026年12月10日", DateText.formatDate(LocalDate.of(2026, 12, 10), "yyyy\"年\"m\"月\"d\"日\""))
        assertEquals("2026-12", DateText.parseYearMonth("令和8年12月"))
        assertEquals("R8.12", DateText.formatYearMonth("2026-12", DateText.YM_ABBR))
    }

    @Test
    fun エラーの種類() {
        var e = assertThrows(HikariKitDateException::class.java) { DateText.parseDate("ほげ") }
        assertEquals(HikariKitDateException.Kind.PARSE, e.kind)
        e = assertThrows(HikariKitDateException::class.java) { DateText.parseDate("2026年2月30日") }
        assertEquals(HikariKitDateException.Kind.INVALID, e.kind)
        e = assertThrows(HikariKitDateException::class.java) { DateText.parseDate("明治5年12月3日") }
        assertEquals(HikariKitDateException.Kind.RANGE, e.kind)
    }
}
