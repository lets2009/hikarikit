package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;

import com.mileagetechno.hikarikit.tree.Tree;

/** tree モジュール（hikarikit.tree）の関数。python/runner/runner.py の表と同じ。 */
public final class TreeFns {
    private TreeFns() {
    }

    public static void register(Reg r) {
        r.add("tree.tree.check", "table", "table", a -> Tree.check(table(a, 0)));
        r.add("tree.tree.has_cycle", "table", "bool", a -> Tree.hasCycle(table(a, 0)));
        r.add("tree.tree.cycle_members", "table", "list:string", a -> Tree.cycleMembers(table(a, 0)));
        r.add("tree.tree.roots", "table", "list:string", a -> Tree.roots(table(a, 0)));
        r.add("tree.tree.orphans", "table", "list:string", a -> Tree.orphans(table(a, 0)));
        r.add("tree.tree.children", "table string", "list:string", a -> Tree.children(table(a, 0), s(a, 1)));
        r.add("tree.tree.descendants", "table string bool", "list:string", a -> Tree.descendants(table(a, 0), s(a, 1), b(a, 2)));
        r.add("tree.tree.ancestors", "table string", "list:string", a -> Tree.ancestors(table(a, 0), s(a, 1)));
        r.add("tree.tree.path", "table string string", "string", a -> Tree.path(table(a, 0), s(a, 1), s(a, 2)));
        r.add("tree.tree.depth", "table string enum", "int", a -> Tree.depth(table(a, 0), s(a, 1), i(a, 2)));
        r.add("tree.tree.is_leaf", "table string", "bool", a -> Tree.isLeaf(table(a, 0), s(a, 1)));
        r.add("tree.tree.leaves", "table", "list:string", a -> Tree.leaves(table(a, 0)));
        r.add("tree.tree.subtree_size", "table string", "int", a -> Tree.subtreeSize(table(a, 0), s(a, 1)));
        r.add("tree.tree.is_descendant", "table string string", "bool", a -> Tree.isDescendant(table(a, 0), s(a, 1), s(a, 2)));
        r.add("tree.tree.lowest_common_ancestor", "table string string", "string",
                a -> Tree.lowestCommonAncestor(table(a, 0), s(a, 1), s(a, 2)));
        r.add("tree.tree.would_cycle", "table string string", "bool", a -> Tree.wouldCycle(table(a, 0), s(a, 1), s(a, 2)));
        r.add("tree.tree.dfs_order", "table enum", "table", a -> Tree.dfsOrder(table(a, 0), i(a, 1)));
        r.add("tree.tree.rollup", "table enum", "table", a -> Tree.rollup(table(a, 0), i(a, 1)));
    }
}
