package com.mileagetechno.hikarikit.ratio

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Test

/** 比率・伸び率の個別の確かめ（Python の test_ratio.py の API テスト）。 */
class RatioApiTest {
    @Test
    fun 割合と最大剰余法() {
        assertEquals("33.33", Rate.percent("1", "3", 0, 2, 1))
        assertNull(Rate.percent("1", "0", 0, 2, 1))
        assertEquals(listOf("33.34", "33.33", "33.33"), Rate.shareFit(listOf("1", "1", "1"), 2))
    }

    @Test
    fun 達成率の上限は比べるだけ() {
        assertEquals("100.0", Rate.achievement("150", "100", "100", 1, 1))
        assertEquals("100.000000000", Rate.achievement("999999.999999999", "1000000", "1000000000", 9, 1))
        assertEquals("100.000000000", Rate.achievement("999999.999999999", "1000000", "999999999999999", 9, 1))
    }

    @Test
    fun 移動平均() {
        assertEquals(listOf("", "", "2.0", "3.0"), Series.movingAverage(listOf("1", "2", "3", "4"), 3, 0, 1, 1))
    }
}
