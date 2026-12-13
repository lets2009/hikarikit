import XCTest
@testable import HikariKit

// 正解表（codemap_apply.tsv, codemap_check.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/Codemap.swift と同じ表（生成）。
final class CodemapTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waCodemapFunctions(), ["codemap_apply.tsv", "codemap_check.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// Codemap の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waCodemapFunctions() -> [String: WAEntry] {
    return [
        "codemap.map.apply": waEntryX("string table string", "string") { a in .string(try CodeMap.apply(a.s(0), a.t(1), a.s(2))) },
        "codemap.map.apply_all": waEntryX("list:string table string", "list:string") { a in .list((try CodeMap.applyAll(a.ls(0), a.t(1), a.s(2))).map { .string($0) }) },
        "codemap.map.apply_column": waEntryX("table int table string", "table") { a in .table(try CodeMap.applyColumn(a.t(0), a.i(1), a.t(2), a.s(3))) },
        "codemap.map.check": waEntryX("table string", "table") { a in .table(try CodeMap.check(a.t(0), a.s(1))) },
        "codemap.map.compose": waEntryX("table table string", "table") { a in .table(try CodeMap.compose(a.t(0), a.t(1), a.s(2))) },
        "codemap.map.find_cycles": waEntryX("table string", "table") { a in .table(try CodeMap.findCycles(a.t(0), a.s(1))) },
        "codemap.map.invert": waEntryX("table string", "table") { a in .table(try CodeMap.invert(a.t(0), a.s(1))) },
        "codemap.map.many_to_one": waEntryX("table string", "table") { a in .table(try CodeMap.manyToOne(a.t(0), a.s(1))) },
        "codemap.map.normalize_key": waEntryX("string int", "string") { a in .string(try CodeMap.normalizeKey(a.s(0), a.i(1))) },
        "codemap.map.one_to_many": waEntryX("table string", "table") { a in .table(try CodeMap.oneToMany(a.t(0), a.s(1))) },
        "codemap.map.unmapped": waEntryX("list:string table string", "list:string") { a in .list((try CodeMap.unmapped(a.ls(0), a.t(1), a.s(2))).map { .string($0) }) },
        "codemap.map.unused": waEntryX("list:string table string", "list:string") { a in .list((try CodeMap.unused(a.ls(0), a.t(1), a.s(2))).map { .string($0) }) },
    ]
}
