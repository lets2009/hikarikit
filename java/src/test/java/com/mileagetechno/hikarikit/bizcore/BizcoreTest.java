package com.mileagetechno.hikarikit.bizcore;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.math.BigInteger;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.Map;
import org.junit.jupiter.api.Test;

/** 共通部品（bizcore）のテスト: 端数処理・muldiv・整数と小数の読み取り・spec・表の形（python/tests/test_bizcore.py と同じ）。 */
class BizcoreTest {
    private interface Run {
        void run();
    }

    private static String code(Run f) {
        try {
            f.run();
        } catch (HikariKitError e) {
            return e.code();
        }
        return "OK";
    }

    @Test
    void 端数処理は0を中心に対称() {
        long[][] cases = {{5, 2, 2, 3, 3, 2, 2}, {7, 2, 3, 4, 4, 4, 3}, {-5, 2, -2, -3, -3, -2, -2},
            {-7, 3, -2, -2, -3, -2, -2}, {6, 3, 2, 2, 2, 2, 2}, {0, 7, 0, 0, 0, 0, 0}};
        for (long[] c : cases) {
            for (int m = 0; m < 5; m++) {
                assertEquals(c[2 + m], Num.roundDiv(c[0], c[1], m), c[0] + "/" + c[1] + " mode " + m);
                assertEquals(BigInteger.valueOf(c[2 + m]), Num.roundDiv(BigInteger.valueOf(c[0]), BigInteger.valueOf(c[1]), m));
            }
        }
    }

    @Test
    void 番号の誤りと割る数() {
        assertEquals("!INVALID", code(() -> Num.roundDiv(1, 2, 5)));
        assertEquals("!INVALID", code(() -> Num.roundDiv(1, 0, 0)));
    }

    @Test
    void muldivは答えが入れば返す() {
        long big = 1000000000000000000L;
        assertEquals(big, Num.muldiv(big, big, big, 0));
        assertEquals(Long.MAX_VALUE, Num.muldiv(Long.MAX_VALUE, 3, 3, 0));
        assertEquals("!RANGE", code(() -> Num.muldiv(1L << 62, 4, 2, 0)));
        assertEquals(-3, Num.muldiv(-5, 3, 5, 1));
        assertEquals(334, Num.muldiv(1000, 1, 3, 2));
    }

    @Test
    void 整数はASCIIだけ() {
        assertEquals(-12, Num.parseAsciiInt("-12", "x"));
        StringBuilder many = new StringBuilder();
        for (int i = 0; i < 19; i++) {
            many.append('1');
        }
        for (String bad : Arrays.asList("+1", " 1", "１", "1_0", "", "-", many.toString())) {
            assertEquals("!INVALID@x", code(() -> Num.parseAsciiInt(bad, "x")), bad);
        }
        assertEquals("!RANGE", code(() -> Num.parseAsciiInt("11", null, Long.valueOf(10), "x", true)));
    }

    @Test
    void 小数() {
        assertEquals(1500, Decimal.parseDecimal("1.5", 3, false, null));
        assertEquals(-50, Decimal.parseDecimal("-0.05", 3, true, null));
        for (String bad : Arrays.asList(".5", "5.", "1e3", "１.5", "-1")) {
            assertEquals("!INVALID", code(() -> Decimal.parseDecimal(bad, 3, false, null)), bad);
        }
        assertEquals("!INVALID", code(() -> Decimal.parseDecimal("1.2345", 3, false, null)));
        assertEquals("-1.50", Decimal.formatDecimal(-150, 2));
        assertEquals("1.5", Decimal.formatDecimal(150, 2, true));
        assertEquals("2", Decimal.formatDecimal(200, 2, true));
        assertEquals("0.00", Decimal.formatDecimal(0, 2));
    }

    @Test
    void spec() {
        Map<String, String> want = new LinkedHashMap<String, String>();
        want.put("a", "1");
        want.put("b", "");
        assertEquals(want, Spec.parse("a=1;;b=;", "a", "b"));
        assertEquals("!INVALID@spec", code(() -> Spec.parse("a", "a")));
        assertEquals("!INVALID@spec", code(() -> Spec.parse("=1", "a")));
        assertEquals("!INVALID@c", code(() -> Spec.parse("c=1", "a")));
        assertEquals("!INVALID@a", code(() -> Spec.parse("a=1;a=2", "a")));
        assertEquals("!INVALID@a", code(() -> Spec.parse("", Arrays.asList("a"), Arrays.asList("a"))));
        Map<String, String> sp = new LinkedHashMap<String, String>();
        sp.put("a", " 1");
        assertEquals("!INVALID@a", code(() -> Spec.specInt(sp, "a", null, null)));
        assertEquals(5, Spec.specInt(new LinkedHashMap<String, String>(), "a", null, null, 5));
    }

    @Test
    void 表の形と全角() {
        Table.needColumns(Arrays.asList(Arrays.asList("1", "2")), 2);
        HikariKitError e = assertThrows(HikariKitError.class, () -> Table.needColumns(Arrays.asList(Arrays.asList("1")), 2));
        assertEquals(ErrorKind.PROTOCOL, e.getKind());
        assertEquals("AB 12", Table.fullwidthAsciiToHalf("ＡＢ　１２"));
    }
}
