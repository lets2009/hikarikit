#if HAS_RECONCILETOTALS
import HikariKit

// ReconcileTotals の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func reconcileTotalsFunctions() -> [String: Entry] {
    return [
        "reconcile_totals.total.block_hashes": entryX("table int string", "table") { a in .table(try ReconcileTotals.blockHashes(a.t(0), a.i(1), a.s(2))) },
        "reconcile_totals.total.column_hash": entryX("table int string", "string") { a in .string(try ReconcileTotals.columnHash(a.t(0), a.i(1), a.s(2))) },
        "reconcile_totals.total.column_hash_ordered": entryX("table int string", "string") { a in .string(try ReconcileTotals.columnHashOrdered(a.t(0), a.i(1), a.s(2))) },
        "reconcile_totals.total.column_sum": entryX("table int string", "string") { a in .string(try ReconcileTotals.columnSum(a.t(0), a.i(1), a.s(2))) },
        "reconcile_totals.total.compare_totals": entryX("table table", "table") { a in .table(try ReconcileTotals.compareTotals(a.t(0), a.t(1))) },
        "reconcile_totals.total.control_totals": entryX("table string string", "table") { a in .table(try ReconcileTotals.controlTotals(a.t(0), a.s(1), a.s(2))) },
        "reconcile_totals.total.group_totals": entryX("table int int string", "table") { a in .table(try ReconcileTotals.groupTotals(a.t(0), a.i(1), a.i(2), a.s(3))) },
        "reconcile_totals.total.row_hash": entryX("list:string string", "string") { a in .string(try ReconcileTotals.rowHash(a.ls(0), a.s(1))) },
        "reconcile_totals.total.sha256_hex": entryX("string", "string") { a in .string(try ReconcileTotals.sha256Hex(a.s(0))) },
        "reconcile_totals.total.table_hash": entryX("table string", "string") { a in .string(try ReconcileTotals.tableHash(a.t(0), a.s(1))) },
        "reconcile_totals.total.table_hash_ordered": entryX("table string", "string") { a in .string(try ReconcileTotals.tableHashOrdered(a.t(0), a.s(1))) },
        "reconcile_totals.total.unmatched_rows": entryX("table table string", "table") { a in .table(try ReconcileTotals.unmatchedRows(a.t(0), a.t(1), a.s(2))) },
    ]
}
#endif
