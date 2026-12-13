import XCTest
@testable import HikariKit

// 正解表（delta_diff.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/Delta.swift と同じ表（生成）。
final class DeltaTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waDeltaFunctions(), ["delta_diff.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// Delta の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waDeltaFunctions() -> [String: WAEntry] {
    return [
        "delta.diff.added": waEntryX("table table string", "table") { a in .table(try DeltaDiff.added(a.t(0), a.t(1), a.s(2))) },
        "delta.diff.changed_columns": waEntryX("table table string", "table") { a in .table(try DeltaDiff.changedColumns(a.t(0), a.t(1), a.s(2))) },
        "delta.diff.changed_rows": waEntryX("table table string", "table") { a in .table(try DeltaDiff.changedRows(a.t(0), a.t(1), a.s(2))) },
        "delta.diff.deleted": waEntryX("table table string", "table") { a in .table(try DeltaDiff.deleted(a.t(0), a.t(1), a.s(2))) },
        "delta.diff.diff": waEntryX("table table string", "table") { a in .table(try DeltaDiff.diff(a.t(0), a.t(1), a.s(2))) },
        "delta.diff.is_same": waEntryX("table table string", "bool") { a in .bool(try DeltaDiff.isSame(a.t(0), a.t(1), a.s(2))) },
        "delta.diff.summary": waEntryX("table table string", "list:int") { a in .list((try DeltaDiff.summary(a.t(0), a.t(1), a.s(2))).map { .int($0) }) },
    ]
}
