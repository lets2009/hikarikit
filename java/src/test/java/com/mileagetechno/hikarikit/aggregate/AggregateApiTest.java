package com.mileagetechno.hikarikit.aggregate;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.Arrays;
import java.util.List;
import org.junit.jupiter.api.Test;

/** 期間・分類の集計の個別の確かめ（Python の test_aggregate.py の API テスト）。 */
class AggregateApiTest {
    private static List<String> l(String... s) {
        return Arrays.asList(s);
    }

    @Test
    void 期間の名前() {
        assertEquals("2026-Q3", Period.periodOf("2026-10-20", 3, "start=4"));
        assertEquals("2026-12", Period.periodOf("2026-12-20", 7, "closing=20"));
        assertEquals("2027-01", Period.periodOf("2026-12-21", 7, "closing=20"));
        assertEquals("2026-12", Period.periodOf("2026-12-21", 7, "closing=20;naming=1"));
    }

    @Test
    void 年齢階級と度数分布() {
        assertEquals("35-39", Age.ageBand(37, 5, 65));
        assertEquals("65+", Age.ageBand(70, 5, 65));
        assertEquals(Arrays.asList(l("0", "10", "2"), l("10", "20", "2"), l("20", "30", "1")),
                Histogram.bins(l("1", "5", "11", "12", "25"), "width=10"));
    }

    @Test
    void 月度の指定の誤り() {
        HikariKitError e = assertThrows(HikariKitError.class, () -> Period.periodOf("2026-12-20", 7, "closing=29;naming=1"));
        assertEquals("!INVALID@naming", e.code());
    }
}
