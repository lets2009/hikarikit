package com.mileagetechno.hikarikit.ratio;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import java.util.Arrays;
import org.junit.jupiter.api.Test;

/** 比率・伸び率の個別の確かめ（Python の test_ratio.py の API テスト）。 */
class RatioApiTest {
    @Test
    void 割合と最大剰余法() {
        assertEquals("33.33", Rate.percent("1", "3", 0, 2, 1));
        assertNull(Rate.percent("1", "0", 0, 2, 1));
        assertEquals(Arrays.asList("33.34", "33.33", "33.33"), Rate.shareFit(Arrays.asList("1", "1", "1"), 2));
    }

    @Test
    void 達成率の上限は比べるだけ() {
        assertEquals("100.0", Rate.achievement("150", "100", "100", 1, 1));
        assertEquals("100.000000000", Rate.achievement("999999.999999999", "1000000", "1000000000", 9, 1));
        assertEquals("100.000000000", Rate.achievement("999999.999999999", "1000000", "999999999999999", 9, 1));
    }

    @Test
    void 移動平均() {
        assertEquals(Arrays.asList("", "", "2.0", "3.0"), Series.movingAverage(Arrays.asList("1", "2", "3", "4"), 3, 0, 1, 1));
    }
}
