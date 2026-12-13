package com.mileagetechno.hikarikit.tree;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import org.junit.jupiter.api.Test;

/** 階層の個別の確かめ（Python の test_tree.py の API テスト）。 */
class TreeApiTest {
    private static List<String> l(String... s) {
        return Arrays.asList(s);
    }

    private static final List<List<String>> T = Arrays.asList(l("a", ""), l("b", "a"), l("c", "a"), l("d", "b"));

    @Test
    void 子孫と深さ() {
        assertEquals(l("b", "d", "c"), Tree.descendants(T, "a", false));
        assertEquals(3, Tree.depth(T, "d", 1));
        assertEquals("a", Tree.lowestCommonAncestor(T, "d", "c"));
    }

    @Test
    void 循環と診断() {
        assertTrue(Tree.hasCycle(Arrays.asList(l("a", "b"), l("b", "a"))));
        assertEquals(Arrays.asList(l("ORPHAN", "c", "zzz")), Tree.check(Arrays.asList(l("a", ""), l("c", "zzz"))));
        assertThrows(HikariKitError.class, () -> Tree.roots(Arrays.asList(l("a", "b"), l("b", "a"))));
    }

    @Test
    void 深い階層でも落ちない() {
        int n = 50000;
        List<List<String>> rows = new ArrayList<List<String>>();
        rows.add(l("n0", ""));
        for (int i = 1; i < n; i++) {
            rows.add(l("n" + i, "n" + (i - 1)));
        }
        assertEquals(n - 1, Tree.depth(rows, "n" + (n - 1), 0));
        assertEquals(n, Tree.subtreeSize(rows, "n0"));
        assertEquals(l("n" + (n - 1)), Tree.leaves(rows));
        assertEquals(n - 1, Tree.ancestors(rows, "n" + (n - 1)).size());
        HikariKitError e = assertThrows(HikariKitError.class, () -> Tree.dfsOrder(rows, 0));
        assertEquals("!RANGE", e.code());
    }
}
