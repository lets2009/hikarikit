package com.mileagetechno.hikarikit.hiercode

import com.mileagetechno.hikarikit.bizcore.HikariKitError
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Test

/** 階層コードの個別の確かめ（Python の test_hiercode.py の API テスト）。 */
class HierCodeApiTest {
    private val spec = "widths=2,2,3;sep=-"

    private fun l(vararg s: String): List<String> = listOf(*s)

    @Test
    fun 分解と結合() {
        assertEquals(l("01", "02", "003"), HierCode.segments("01-02-003", spec))
        assertEquals("01-02-003", HierCode.join(l("01", "02", "003"), spec))
        assertEquals("01-02", HierCode.parent("01-02-003", spec))
        assertNull(HierCode.parent("01", spec))
    }

    @Test
    fun 次の枝番() {
        assertEquals("01-03", HierCode.nextSibling(l("01", "01-01", "01-02"), "01", spec, 0))
    }

    @Test
    fun 定義の誤りは場所つき() {
        val e = assertThrows(HikariKitError::class.java) { HierCode.level("01", "widths=2,2;pad=2") }
        assertEquals("!INVALID@pad", e.code())
    }
}
