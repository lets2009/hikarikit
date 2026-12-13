package com.mileagetechno.hikarikit.tsugo;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;

import java.util.Arrays;
import org.junit.jupiter.api.Test;

class TsugoGapTest {
    @Test
    void 既定のspecで組み合わせを探す() {
        assertEquals(Arrays.asList(1, 3), Combination.find(Arrays.asList(100L, 200L, 300L), 400L));
        assertEquals(Arrays.<Integer>asList(), Combination.find(Arrays.asList(100L, 200L), 1L));
    }

    @Test
    void 突合の行() {
        MatchRow a = new MatchRow(MatchRow.DIFF, 1, 2, "3");
        MatchRow b = new MatchRow(MatchRow.DIFF, 1, 2, "3");
        assertEquals(MatchRow.DIFF, a.getStatus());
        assertEquals(1, a.getLeft());
        assertEquals(2, a.getRight());
        assertEquals("3", a.getColumns());
        assertEquals(Arrays.asList("DIFF", "1", "2", "3"), a.toList());
        assertEquals(a, b);
        assertEquals(a.hashCode(), b.hashCode());
        assertNotEquals(a, new MatchRow(MatchRow.MATCH, 1, 2, "3"));
        assertFalse(a.equals("x"));
        assertEquals("MatchRow(DIFF, 1, 2, 3)", a.toString());
    }
}
