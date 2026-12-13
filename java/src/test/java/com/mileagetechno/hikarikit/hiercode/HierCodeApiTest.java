package com.mileagetechno.hikarikit.hiercode;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.Arrays;
import java.util.List;
import org.junit.jupiter.api.Test;

/** 階層コードの個別の確かめ（Python の test_hiercode.py の API テスト）。 */
class HierCodeApiTest {
    private static final String SPEC = "widths=2,2,3;sep=-";

    private static List<String> l(String... s) {
        return Arrays.asList(s);
    }

    @Test
    void 分解と結合() {
        assertEquals(l("01", "02", "003"), HierCode.segments("01-02-003", SPEC));
        assertEquals("01-02-003", HierCode.join(l("01", "02", "003"), SPEC));
        assertEquals("01-02", HierCode.parent("01-02-003", SPEC));
        assertNull(HierCode.parent("01", SPEC));
    }

    @Test
    void 次の枝番() {
        assertEquals("01-03", HierCode.nextSibling(l("01", "01-01", "01-02"), "01", SPEC, 0));
    }

    @Test
    void 定義の誤りは場所つき() {
        HikariKitError e = assertThrows(HikariKitError.class, () -> HierCode.level("01", "widths=2,2;pad=2"));
        assertEquals("!INVALID@pad", e.code());
    }
}
