import XCTest
@testable import HikariKit

// tree の単体テスト: 正解表（tree_diag.tsv・tree_order.tsv・tree_query.tsv）を、実行役と同じ関数の表で全件照合する（実行役の runner/Modules/Tree.swift と同じ表。生成）。
final class TreeTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waTreeFunctions(), ["tree_diag.tsv", "tree_order.tsv", "tree_query.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}

func waTreeFunctions() -> [String: WAEntry] {
    var t: [String: WAEntry] = [:]
    t["tree.tree.check"] = waEntryX("table", "table") { a in wrv(try Tree.check(try a.t(0))) }
    t["tree.tree.has_cycle"] = waEntryX("table", "bool") { a in wrv(try Tree.hasCycle(try a.t(0))) }
    t["tree.tree.cycle_members"] = waEntryX("table", "list:string") { a in wrv(try Tree.cycleMembers(try a.t(0))) }
    t["tree.tree.roots"] = waEntryX("table", "list:string") { a in wrv(try Tree.roots(try a.t(0))) }
    t["tree.tree.orphans"] = waEntryX("table", "list:string") { a in wrv(try Tree.orphans(try a.t(0))) }
    t["tree.tree.children"] = waEntryX("table string", "list:string") { a in wrv(try Tree.children(try a.t(0), try a.s(1))) }
    t["tree.tree.descendants"] = waEntryX("table string bool", "list:string") { a in wrv(try Tree.descendants(try a.t(0), try a.s(1), try a.b(2))) }
    t["tree.tree.ancestors"] = waEntryX("table string", "list:string") { a in wrv(try Tree.ancestors(try a.t(0), try a.s(1))) }
    t["tree.tree.path"] = waEntryX("table string string", "string") { a in wrv(try Tree.path(try a.t(0), try a.s(1), try a.s(2))) }
    t["tree.tree.depth"] = waEntryX("table string enum", "int") { a in wrv(try Tree.depth(try a.t(0), try a.s(1), try a.i(2))) }
    t["tree.tree.is_leaf"] = waEntryX("table string", "bool") { a in wrv(try Tree.isLeaf(try a.t(0), try a.s(1))) }
    t["tree.tree.leaves"] = waEntryX("table", "list:string") { a in wrv(try Tree.leaves(try a.t(0))) }
    t["tree.tree.subtree_size"] = waEntryX("table string", "int") { a in wrv(try Tree.subtreeSize(try a.t(0), try a.s(1))) }
    t["tree.tree.is_descendant"] = waEntryX("table string string", "bool") { a in wrv(try Tree.isDescendant(try a.t(0), try a.s(1), try a.s(2))) }
    t["tree.tree.lowest_common_ancestor"] = waEntryX("table string string", "string") { a in wrv(try Tree.lowestCommonAncestor(try a.t(0), try a.s(1), try a.s(2))) }
    t["tree.tree.would_cycle"] = waEntryX("table string string", "bool") { a in wrv(try Tree.wouldCycle(try a.t(0), try a.s(1), try a.s(2))) }
    t["tree.tree.dfs_order"] = waEntryX("table enum", "table") { a in wrv(try Tree.dfsOrder(try a.t(0), try a.i(1))) }
    t["tree.tree.rollup"] = waEntryX("table enum", "table") { a in wrv(try Tree.rollup(try a.t(0), try a.i(1))) }
    return t
}
