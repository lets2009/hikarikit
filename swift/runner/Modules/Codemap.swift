#if HAS_CODEMAP
import HikariKit

// Codemap の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func codemapFunctions() -> [String: Entry] {
    return [
        "codemap.map.apply": entryX("string table string", "string") { a in .string(try CodeMap.apply(a.s(0), a.t(1), a.s(2))) },
        "codemap.map.apply_all": entryX("list:string table string", "list:string") { a in .list((try CodeMap.applyAll(a.ls(0), a.t(1), a.s(2))).map { .string($0) }) },
        "codemap.map.apply_column": entryX("table int table string", "table") { a in .table(try CodeMap.applyColumn(a.t(0), a.i(1), a.t(2), a.s(3))) },
        "codemap.map.check": entryX("table string", "table") { a in .table(try CodeMap.check(a.t(0), a.s(1))) },
        "codemap.map.compose": entryX("table table string", "table") { a in .table(try CodeMap.compose(a.t(0), a.t(1), a.s(2))) },
        "codemap.map.find_cycles": entryX("table string", "table") { a in .table(try CodeMap.findCycles(a.t(0), a.s(1))) },
        "codemap.map.invert": entryX("table string", "table") { a in .table(try CodeMap.invert(a.t(0), a.s(1))) },
        "codemap.map.many_to_one": entryX("table string", "table") { a in .table(try CodeMap.manyToOne(a.t(0), a.s(1))) },
        "codemap.map.normalize_key": entryX("string int", "string") { a in .string(try CodeMap.normalizeKey(a.s(0), a.i(1))) },
        "codemap.map.one_to_many": entryX("table string", "table") { a in .table(try CodeMap.oneToMany(a.t(0), a.s(1))) },
        "codemap.map.unmapped": entryX("list:string table string", "list:string") { a in .list((try CodeMap.unmapped(a.ls(0), a.t(1), a.s(2))).map { .string($0) }) },
        "codemap.map.unused": entryX("list:string table string", "list:string") { a in .list((try CodeMap.unused(a.ls(0), a.t(1), a.s(2))).map { .string($0) }) },
    ]
}
#endif
