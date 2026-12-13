package com.mileagetechno.hikarikit.aggregate

import com.mileagetechno.hikarikit.bizcore.HikariKitError
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Test

/** 期間・分類の集計の個別の確かめ（Python の test_aggregate.py の API テスト）。 */
class AggregateApiTest {
    private fun l(vararg s: String): List<String> = s.toList()

    @Test
    fun 期間の名前() {
        assertEquals("2026-Q3", Period.periodOf("2026-10-20", 3, "start=4"))
        assertEquals("2026-12", Period.periodOf("2026-12-20", 7, "closing=20"))
        assertEquals("2027-01", Period.periodOf("2026-12-21", 7, "closing=20"))
        assertEquals("2026-12", Period.periodOf("2026-12-21", 7, "closing=20;naming=1"))
    }

    @Test
    fun 年齢階級と度数分布() {
        assertEquals("35-39", Age.ageBand(37, 5, 65))
        assertEquals("65+", Age.ageBand(70, 5, 65))
        assertEquals(
            listOf(l("0", "10", "2"), l("10", "20", "2"), l("20", "30", "1")),
            Histogram.bins(l("1", "5", "11", "12", "25"), "width=10"),
        )
    }

    @Test
    fun 月度の指定の誤り() {
        val e = assertThrows(HikariKitError::class.java) { Period.periodOf("2026-12-20", 7, "closing=29;naming=1") }
        assertEquals("!INVALID@naming", e.code())
    }
}
