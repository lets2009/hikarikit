#if HAS_HIERCODE
import HikariKit

// 実行役の関数の表（tools/ の生成ではなく、Python 版の実行役 python/runner/runner.py の _hiercode() に合わせた手書きの対応）。
func hierCodeFunctions() -> [String: Entry] {
    var t: [String: Entry] = [:]
    t["hiercode.code.validate"] = entryX("string string", "bool") { a in rv(try HierCode.validate(try a.s(0), try a.s(1))) }
    t["hiercode.code.level"] = entryX("string string", "int") { a in rv(try HierCode.level(try a.s(0), try a.s(1))) }
    t["hiercode.code.segments"] = entryX("string string", "list:string") { a in rv(try HierCode.segments(try a.s(0), try a.s(1))) }
    t["hiercode.code.join"] = entryX("list:string string", "string") { a in rv(try HierCode.join(try a.ls(0), try a.s(1))) }
    t["hiercode.code.parent"] = entryX("string string", "string") { a in rv(try HierCode.parent(try a.s(0), try a.s(1))) }
    t["hiercode.code.ancestors"] = entryX("string string", "list:string") { a in rv(try HierCode.ancestors(try a.s(0), try a.s(1))) }
    t["hiercode.code.is_ancestor"] = entryX("string string string", "bool") { a in rv(try HierCode.isAncestor(try a.s(0), try a.s(1), try a.s(2))) }
    t["hiercode.code.sort"] = entryX("list:string string", "list:string") { a in rv(try HierCode.sort(try a.ls(0), try a.s(1))) }
    t["hiercode.code.to_table"] = entryX("list:string string", "table") { a in rv(try HierCode.toTable(try a.ls(0), try a.s(1))) }
    t["hiercode.code.from_table"] = entryX("table string", "table") { a in rv(try HierCode.fromTable(try a.t(0), try a.s(1))) }
    t["hiercode.code.next_sibling"] = entryX("list:string string string enum", "string") { a in rv(try HierCode.nextSibling(try a.ls(0), try a.s(1), try a.s(2), try a.i(3))) }
    return t
}
#endif
