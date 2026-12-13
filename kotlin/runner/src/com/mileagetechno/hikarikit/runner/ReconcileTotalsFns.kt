package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.reconciletotals.Totals

/** reconcile_totals モジュール（hikarikit.reconciletotals）の関数。 */
object ReconcileTotalsFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("reconcile_totals.total.block_hashes", "table int string", "table") { a -> Totals.blockHashes(argTable(a, 0), argI(a, 1), argS(a, 2)) }
        r.add("reconcile_totals.total.column_hash", "table int string", "string") { a -> Totals.columnHash(argTable(a, 0), argI(a, 1), argS(a, 2)) }
        r.add("reconcile_totals.total.column_hash_ordered", "table int string", "string") { a ->
            Totals.columnHashOrdered(argTable(a, 0), argI(a, 1), argS(a, 2))
        }
        r.add("reconcile_totals.total.column_sum", "table int string", "string") { a -> Totals.columnSum(argTable(a, 0), argI(a, 1), argS(a, 2)) }
        r.add("reconcile_totals.total.compare_totals", "table table", "table") { a -> Totals.compareTotals(argTable(a, 0), argTable(a, 1)) }
        r.add("reconcile_totals.total.control_totals", "table string string", "table") { a ->
            Totals.controlTotals(argTable(a, 0), argS(a, 1), argS(a, 2))
        }
        r.add("reconcile_totals.total.group_totals", "table int int string", "table") { a ->
            Totals.groupTotals(argTable(a, 0), argI(a, 1), argI(a, 2), argS(a, 3))
        }
        r.add("reconcile_totals.total.row_hash", "list:string string", "string") { a -> Totals.rowHash(argStrs(a, 0), argS(a, 1)) }
        r.add("reconcile_totals.total.sha256_hex", "string", "string") { a -> Totals.sha256Hex(argS(a, 0)) }
        r.add("reconcile_totals.total.table_hash", "table string", "string") { a -> Totals.tableHash(argTable(a, 0), argS(a, 1)) }
        r.add("reconcile_totals.total.table_hash_ordered", "table string", "string") { a -> Totals.tableHashOrdered(argTable(a, 0), argS(a, 1)) }
        r.add("reconcile_totals.total.unmatched_rows", "table table string", "table") { a ->
            Totals.unmatchedRows(argTable(a, 0), argTable(a, 1), argS(a, 2))
        }
    }
}
