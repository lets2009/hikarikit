package com.mileagetechno.hikarikit.tree;

import static com.mileagetechno.hikarikit.WireVectors.check;
import static com.mileagetechno.hikarikit.WireVectors.def;
import static com.mileagetechno.hikarikit.WireVectors.b;
import static com.mileagetechno.hikarikit.WireVectors.i;
import static com.mileagetechno.hikarikit.WireVectors.s;
import static com.mileagetechno.hikarikit.WireVectors.table;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.mileagetechno.hikarikit.WireVectors.Def;
import java.util.Map;
import java.util.TreeMap;
import org.junit.jupiter.api.Test;

/** tree モジュールのテスト（全言語共通の正解表 tree_diag.tsv tree_order.tsv tree_query.tsv を、全関数・全件で照合）。表は実行役（TreeFns）と同じ形。 */
class TreeVectorsTest {
    private static Map<String, Def> fns() {
        Map<String, Def> f = new TreeMap<String, Def>();
        f.put("tree.tree.check", def("table", "table", a -> Tree.check(table(a, 0))));
        f.put("tree.tree.has_cycle", def("table", "bool", a -> Tree.hasCycle(table(a, 0))));
        f.put("tree.tree.cycle_members", def("table", "list:string", a -> Tree.cycleMembers(table(a, 0))));
        f.put("tree.tree.roots", def("table", "list:string", a -> Tree.roots(table(a, 0))));
        f.put("tree.tree.orphans", def("table", "list:string", a -> Tree.orphans(table(a, 0))));
        f.put("tree.tree.children", def("table string", "list:string", a -> Tree.children(table(a, 0), s(a, 1))));
        f.put("tree.tree.descendants", def("table string bool", "list:string", a -> Tree.descendants(table(a, 0), s(a, 1), b(a, 2))));
        f.put("tree.tree.ancestors", def("table string", "list:string", a -> Tree.ancestors(table(a, 0), s(a, 1))));
        f.put("tree.tree.path", def("table string string", "string", a -> Tree.path(table(a, 0), s(a, 1), s(a, 2))));
        f.put("tree.tree.depth", def("table string enum", "int", a -> Tree.depth(table(a, 0), s(a, 1), i(a, 2))));
        f.put("tree.tree.is_leaf", def("table string", "bool", a -> Tree.isLeaf(table(a, 0), s(a, 1))));
        f.put("tree.tree.leaves", def("table", "list:string", a -> Tree.leaves(table(a, 0))));
        f.put("tree.tree.subtree_size", def("table string", "int", a -> Tree.subtreeSize(table(a, 0), s(a, 1))));
        f.put("tree.tree.is_descendant", def("table string string", "bool", a -> Tree.isDescendant(table(a, 0), s(a, 1), s(a, 2))));
        f.put("tree.tree.lowest_common_ancestor", def("table string string", "string",
                a -> Tree.lowestCommonAncestor(table(a, 0), s(a, 1), s(a, 2))));
        f.put("tree.tree.would_cycle", def("table string string", "bool", a -> Tree.wouldCycle(table(a, 0), s(a, 1), s(a, 2))));
        f.put("tree.tree.dfs_order", def("table enum", "table", a -> Tree.dfsOrder(table(a, 0), i(a, 1))));
        f.put("tree.tree.rollup", def("table enum", "table", a -> Tree.rollup(table(a, 0), i(a, 1))));
        return f;
    }

    @Test
    void 全関数の正解表() throws Exception {
        Map<String, Def> f = fns();
        assertEquals(18, f.size());
        int n = check(f, "tree_diag.tsv", "tree_order.tsv", "tree_query.tsv");
        assertTrue(n >= 1097, "照合した件数: " + n);
    }
}
