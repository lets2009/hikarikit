package com.mileagetechno.hikarikit.ranking

import com.mileagetechno.hikarikit.bizcore.HikariKitError
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Test

/** 順位・ABC 分析の個別の確かめ（Python の test_ranking.py の API テスト）。 */
class RankingApiTest {
    private fun l(vararg s: String): List<String> = s.toList()

    @Test
    fun 順位() {
        assertEquals(l("1", "2", "2", "4"), Rank.rank(l("5", "20", "20", "50"), 1, 0))
        assertEquals(l("1.0", "2.5", "2.5", "4.0"), Rank.rank(l("50", "20", "20", "5"), 0, 2))
    }

    @Test
    fun abc分析() {
        val r = Abc.classify(listOf(l("a", "500"), l("b", "300"), l("c", "100"), l("d", "60"), l("e", "40")), "a=70;b=90")
        val sb = StringBuilder()
        for (x in r) sb.append(x[5])
        assertEquals("ABBCC", sb.toString())
        val e = assertThrows(HikariKitError::class.java) { Abc.classify(listOf(l("a", "1")), "a=70") }
        assertEquals("!INVALID@b", e.code())
    }
}
