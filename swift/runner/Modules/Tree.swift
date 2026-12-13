#if HAS_TREE
import HikariKit

// 実行役の関数の表（tools/ の生成ではなく、Python 版の実行役 python/runner/runner.py の _tree() に合わせた手書きの対応）。
func treeFunctions() -> [String: Entry] {
    var t: [String: Entry] = [:]
    t["tree.tree.check"] = entryX("table", "table") { a in rv(try Tree.check(try a.t(0))) }
    t["tree.tree.has_cycle"] = entryX("table", "bool") { a in rv(try Tree.hasCycle(try a.t(0))) }
    t["tree.tree.cycle_members"] = entryX("table", "list:string") { a in rv(try Tree.cycleMembers(try a.t(0))) }
    t["tree.tree.roots"] = entryX("table", "list:string") { a in rv(try Tree.roots(try a.t(0))) }
    t["tree.tree.orphans"] = entryX("table", "list:string") { a in rv(try Tree.orphans(try a.t(0))) }
    t["tree.tree.children"] = entryX("table string", "list:string") { a in rv(try Tree.children(try a.t(0), try a.s(1))) }
    t["tree.tree.descendants"] = entryX("table string bool", "list:string") { a in rv(try Tree.descendants(try a.t(0), try a.s(1), try a.b(2))) }
    t["tree.tree.ancestors"] = entryX("table string", "list:string") { a in rv(try Tree.ancestors(try a.t(0), try a.s(1))) }
    t["tree.tree.path"] = entryX("table string string", "string") { a in rv(try Tree.path(try a.t(0), try a.s(1), try a.s(2))) }
    t["tree.tree.depth"] = entryX("table string enum", "int") { a in rv(try Tree.depth(try a.t(0), try a.s(1), try a.i(2))) }
    t["tree.tree.is_leaf"] = entryX("table string", "bool") { a in rv(try Tree.isLeaf(try a.t(0), try a.s(1))) }
    t["tree.tree.leaves"] = entryX("table", "list:string") { a in rv(try Tree.leaves(try a.t(0))) }
    t["tree.tree.subtree_size"] = entryX("table string", "int") { a in rv(try Tree.subtreeSize(try a.t(0), try a.s(1))) }
    t["tree.tree.is_descendant"] = entryX("table string string", "bool") { a in rv(try Tree.isDescendant(try a.t(0), try a.s(1), try a.s(2))) }
    t["tree.tree.lowest_common_ancestor"] = entryX("table string string", "string") { a in rv(try Tree.lowestCommonAncestor(try a.t(0), try a.s(1), try a.s(2))) }
    t["tree.tree.would_cycle"] = entryX("table string string", "bool") { a in rv(try Tree.wouldCycle(try a.t(0), try a.s(1), try a.s(2))) }
    t["tree.tree.dfs_order"] = entryX("table enum", "table") { a in rv(try Tree.dfsOrder(try a.t(0), try a.i(1))) }
    t["tree.tree.rollup"] = entryX("table enum", "table") { a in rv(try Tree.rollup(try a.t(0), try a.i(1))) }
    return t
}
#endif
