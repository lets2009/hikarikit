package com.mileagetechno.hikarikit.report;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import org.junit.jupiter.api.Test;

/** 帳票の組み立ての個別の確かめ（Python の test_report.py の API テスト）。 */
class ReportApiTest {
    private static List<String> l(String... s) {
        return Arrays.asList(s);
    }

    @Test
    void 小計と合計() {
        List<List<String>> rows = Arrays.asList(l("甲", "1"), l("甲", "2"), l("乙", "3"));
        List<List<String>> r = Break.insertTotals(rows, "keys=1;sum=2");
        List<String> kinds = new ArrayList<String>();
        for (List<String> x : r) {
            kinds.add(x.get(0));
        }
        assertEquals(l("D", "D", "S1", "D", "S1", "G"), kinds);
        assertEquals("6", r.get(r.size() - 1).get(2));
    }

    @Test
    void 積み上げの途中が64ビットを超えても出力が入れば返す() {
        String m = "999999999999999";
        List<List<String>> rows = new ArrayList<List<String>>();
        for (int i = 0; i < 9300; i++) {
            rows.add(l("a", m));
        }
        for (int i = 0; i < 9300; i++) {
            rows.add(l("a", "-" + m));
        }
        assertEquals(Arrays.asList(l("G", "", "0")), Break.insertTotals(rows, "sum=2;detail=0"));
    }

    @Test
    void 表示() {
        assertEquals(8, Format.displayWidth("ｱ日本ABC"));
        assertEquals("   -1,234", Format.amount("-1234", 9, 0, true, false));
    }
}
