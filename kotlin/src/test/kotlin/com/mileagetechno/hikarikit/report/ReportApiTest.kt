package com.mileagetechno.hikarikit.report

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test

/** 帳票の組み立ての個別の確かめ（Python の test_report.py の API テスト）。 */
class ReportApiTest {
    private fun l(vararg s: String): List<String> = listOf(*s)

    @Test
    fun 小計と合計() {
        val rows = listOf(l("甲", "1"), l("甲", "2"), l("乙", "3"))
        val r = Break.insertTotals(rows, "keys=1;sum=2")
        val kinds = ArrayList<String>()
        for (x in r) {
            kinds.add(x[0])
        }
        assertEquals(l("D", "D", "S1", "D", "S1", "G"), kinds)
        assertEquals("6", r[r.size - 1][2])
    }

    @Test
    fun 積み上げの途中が64ビットを超えても出力が入れば返す() {
        val m = "999999999999999"
        val rows = ArrayList<List<String>>()
        for (i in 0 until 9300) {
            rows.add(l("a", m))
        }
        for (i in 0 until 9300) {
            rows.add(l("a", "-$m"))
        }
        assertEquals(listOf(l("G", "", "0")), Break.insertTotals(rows, "sum=2;detail=0"))
    }

    @Test
    fun 表示() {
        assertEquals(8, Format.displayWidth("ｱ日本ABC"))
        assertEquals("   -1,234", Format.amount("-1234", 9, 0, true, false))
    }
}
