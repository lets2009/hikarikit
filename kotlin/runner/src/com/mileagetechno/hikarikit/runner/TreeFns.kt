package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.tree.Tree

/** tree モジュール（hikarikit.tree）の関数。python/runner/runner.py の表と同じ。 */
object TreeFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("tree.tree.check", "table", "table") { a -> Tree.check(argTable(a, 0)) }
        r.add("tree.tree.has_cycle", "table", "bool") { a -> Tree.hasCycle(argTable(a, 0)) }
        r.add("tree.tree.cycle_members", "table", "list:string") { a -> Tree.cycleMembers(argTable(a, 0)) }
        r.add("tree.tree.roots", "table", "list:string") { a -> Tree.roots(argTable(a, 0)) }
        r.add("tree.tree.orphans", "table", "list:string") { a -> Tree.orphans(argTable(a, 0)) }
        r.add("tree.tree.children", "table string", "list:string") { a -> Tree.children(argTable(a, 0), argS(a, 1)) }
        r.add("tree.tree.descendants", "table string bool", "list:string") { a -> Tree.descendants(argTable(a, 0), argS(a, 1), argB(a, 2)) }
        r.add("tree.tree.ancestors", "table string", "list:string") { a -> Tree.ancestors(argTable(a, 0), argS(a, 1)) }
        r.add("tree.tree.path", "table string string", "string") { a -> Tree.path(argTable(a, 0), argS(a, 1), argS(a, 2)) }
        r.add("tree.tree.depth", "table string enum", "int") { a -> Tree.depth(argTable(a, 0), argS(a, 1), argI(a, 2)) }
        r.add("tree.tree.is_leaf", "table string", "bool") { a -> Tree.isLeaf(argTable(a, 0), argS(a, 1)) }
        r.add("tree.tree.leaves", "table", "list:string") { a -> Tree.leaves(argTable(a, 0)) }
        r.add("tree.tree.subtree_size", "table string", "int") { a -> Tree.subtreeSize(argTable(a, 0), argS(a, 1)) }
        r.add("tree.tree.is_descendant", "table string string", "bool") { a -> Tree.isDescendant(argTable(a, 0), argS(a, 1), argS(a, 2)) }
        r.add("tree.tree.lowest_common_ancestor", "table string string", "string") { a ->
            Tree.lowestCommonAncestor(argTable(a, 0), argS(a, 1), argS(a, 2))
        }
        r.add("tree.tree.would_cycle", "table string string", "bool") { a -> Tree.wouldCycle(argTable(a, 0), argS(a, 1), argS(a, 2)) }
        r.add("tree.tree.dfs_order", "table enum", "table") { a -> Tree.dfsOrder(argTable(a, 0), argI(a, 1)) }
        r.add("tree.tree.rollup", "table enum", "table") { a -> Tree.rollup(argTable(a, 0), argI(a, 1)) }
    }
}
