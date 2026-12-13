import XCTest
@testable import HikariKit

// hiercode の単体テスト: 正解表（hiercode_basic.tsv・hiercode_convert.tsv）を、実行役と同じ関数の表で全件照合する（実行役の runner/Modules/HierCode.swift と同じ表。生成）。
final class HierCodeTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waHierCodeFunctions(), ["hiercode_basic.tsv", "hiercode_convert.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}

func waHierCodeFunctions() -> [String: WAEntry] {
    var t: [String: WAEntry] = [:]
    t["hiercode.code.validate"] = waEntryX("string string", "bool") { a in wrv(try HierCode.validate(try a.s(0), try a.s(1))) }
    t["hiercode.code.level"] = waEntryX("string string", "int") { a in wrv(try HierCode.level(try a.s(0), try a.s(1))) }
    t["hiercode.code.segments"] = waEntryX("string string", "list:string") { a in wrv(try HierCode.segments(try a.s(0), try a.s(1))) }
    t["hiercode.code.join"] = waEntryX("list:string string", "string") { a in wrv(try HierCode.join(try a.ls(0), try a.s(1))) }
    t["hiercode.code.parent"] = waEntryX("string string", "string") { a in wrv(try HierCode.parent(try a.s(0), try a.s(1))) }
    t["hiercode.code.ancestors"] = waEntryX("string string", "list:string") { a in wrv(try HierCode.ancestors(try a.s(0), try a.s(1))) }
    t["hiercode.code.is_ancestor"] = waEntryX("string string string", "bool") { a in wrv(try HierCode.isAncestor(try a.s(0), try a.s(1), try a.s(2))) }
    t["hiercode.code.sort"] = waEntryX("list:string string", "list:string") { a in wrv(try HierCode.sort(try a.ls(0), try a.s(1))) }
    t["hiercode.code.to_table"] = waEntryX("list:string string", "table") { a in wrv(try HierCode.toTable(try a.ls(0), try a.s(1))) }
    t["hiercode.code.from_table"] = waEntryX("table string", "table") { a in wrv(try HierCode.fromTable(try a.t(0), try a.s(1))) }
    t["hiercode.code.next_sibling"] = waEntryX("list:string string string enum", "string") { a in wrv(try HierCode.nextSibling(try a.ls(0), try a.s(1), try a.s(2), try a.i(3))) }
    return t
}
