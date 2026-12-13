package com.mileagetechno.hikarikit.doitsu;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.Arrays;
import org.junit.jupiter.api.Test;

/** 結果の行の型（値の比べ・文字列化・取り出し）と、電話番号の正規化の分岐。 */
class DoitsuGapTest {
    @Test
    void 束ねの行() {
        GroupRow a = new GroupRow(1, 2, 3, 100, 4, 90);
        GroupRow b = new GroupRow(1, 2, 3, 100, 4, 90);
        assertEquals(1, a.getIndex());
        assertEquals(2, a.getCluster());
        assertEquals(3, a.getRepresentative());
        assertEquals(100, a.getRepresentativeScore());
        assertEquals(4, a.getPartner());
        assertEquals(90, a.getPartnerScore());
        assertEquals(a, b);
        assertEquals(a.hashCode(), b.hashCode());
        assertNotEquals(a, new GroupRow(1, 2, 3, 100, 4, 91));
        assertFalse(a.equals("x"));
        assertEquals("GroupRow(1, 2, 3, 100, 4, 90)", a.toString());
    }

    @Test
    void 組の行() {
        PairRow a = new PairRow(1, 2, 85, "1:85");
        PairRow b = new PairRow(1, 2, 85, "1:85");
        assertEquals(1, a.getA());
        assertEquals(2, a.getB());
        assertEquals(85, a.getScore());
        assertEquals("1:85", a.getDetail());
        assertEquals(a, b);
        assertEquals(a.hashCode(), b.hashCode());
        assertNotEquals(a, new PairRow(1, 3, 85, "1:85"));
        assertFalse(a.equals(null));
        assertEquals("PairRow(1, 2, 85, 1:85)", a.toString());
    }

    @Test
    void 点数の型() {
        PairScore a = new PairScore(90, Arrays.asList(1, 2), Arrays.asList(100, 80));
        PairScore b = new PairScore(90, Arrays.asList(1, 2), Arrays.asList(100, 80));
        assertEquals(Arrays.asList(1, 2), a.getColumns());
        assertEquals(a, b);
        assertEquals(a.hashCode(), b.hashCode());
        assertNotEquals(a, new PairScore(91, Arrays.asList(1, 2), Arrays.asList(100, 80)));
        assertNotEquals(a, new PairScore(90, Arrays.asList(1, 3), Arrays.asList(100, 80)));
        assertNotEquals(a, new PairScore(90, Arrays.asList(1, 2), Arrays.asList(100, 70)));
        assertFalse(a.equals("x"));
        assertTrue(a.toString().startsWith("90|"));
    }

    @Test
    void 電話番号は先頭の空白のあとの国番号を読む() {
        assertEquals("0312345678", Score.normalize("phone", "+81 3-1234-5678"));
        assertEquals("0312345678", Score.normalize("phone", " 　+81 3-1234-5678"));
        assertEquals("0312345678", Score.normalize("phone", "\uFF0B81 3-1234-5678"));
        assertEquals("81312345678", Score.normalize("phone", "81 3-1234-5678"));
    }
}
