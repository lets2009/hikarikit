import XCTest
@testable import HikariKit

// 正解表（reconcile_totals_hash.tsv, reconcile_totals_totals.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/ReconcileTotals.swift と同じ表（生成）。
final class ReconcileTotalsTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waReconcileTotalsFunctions(), ["reconcile_totals_hash.tsv", "reconcile_totals_totals.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// ReconcileTotals の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waReconcileTotalsFunctions() -> [String: WAEntry] {
    return [
        "reconcile_totals.total.block_hashes": waEntryX("table int string", "table") { a in .table(try ReconcileTotals.blockHashes(a.t(0), a.i(1), a.s(2))) },
        "reconcile_totals.total.column_hash": waEntryX("table int string", "string") { a in .string(try ReconcileTotals.columnHash(a.t(0), a.i(1), a.s(2))) },
        "reconcile_totals.total.column_hash_ordered": waEntryX("table int string", "string") { a in .string(try ReconcileTotals.columnHashOrdered(a.t(0), a.i(1), a.s(2))) },
        "reconcile_totals.total.column_sum": waEntryX("table int string", "string") { a in .string(try ReconcileTotals.columnSum(a.t(0), a.i(1), a.s(2))) },
        "reconcile_totals.total.compare_totals": waEntryX("table table", "table") { a in .table(try ReconcileTotals.compareTotals(a.t(0), a.t(1))) },
        "reconcile_totals.total.control_totals": waEntryX("table string string", "table") { a in .table(try ReconcileTotals.controlTotals(a.t(0), a.s(1), a.s(2))) },
        "reconcile_totals.total.group_totals": waEntryX("table int int string", "table") { a in .table(try ReconcileTotals.groupTotals(a.t(0), a.i(1), a.i(2), a.s(3))) },
        "reconcile_totals.total.row_hash": waEntryX("list:string string", "string") { a in .string(try ReconcileTotals.rowHash(a.ls(0), a.s(1))) },
        "reconcile_totals.total.sha256_hex": waEntryX("string", "string") { a in .string(try ReconcileTotals.sha256Hex(a.s(0))) },
        "reconcile_totals.total.table_hash": waEntryX("table string", "string") { a in .string(try ReconcileTotals.tableHash(a.t(0), a.s(1))) },
        "reconcile_totals.total.table_hash_ordered": waEntryX("table string", "string") { a in .string(try ReconcileTotals.tableHashOrdered(a.t(0), a.s(1))) },
        "reconcile_totals.total.unmatched_rows": waEntryX("table table string", "table") { a in .table(try ReconcileTotals.unmatchedRows(a.t(0), a.t(1), a.s(2))) },
    ]
}
