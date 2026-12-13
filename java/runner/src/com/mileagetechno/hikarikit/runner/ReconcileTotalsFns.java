package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.MigrateFns.strs;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;

import com.mileagetechno.hikarikit.reconciletotals.Totals;

/** reconcile_totals モジュール（hikarikit.reconciletotals）の関数。 */
public final class ReconcileTotalsFns {
    private ReconcileTotalsFns() {
    }

    public static void register(Reg r) {
        r.add("reconcile_totals.total.block_hashes", "table int string", "table", a -> Totals.blockHashes(table(a, 0), i(a, 1), s(a, 2)));
        r.add("reconcile_totals.total.column_hash", "table int string", "string", a -> Totals.columnHash(table(a, 0), i(a, 1), s(a, 2)));
        r.add("reconcile_totals.total.column_hash_ordered", "table int string", "string",
                a -> Totals.columnHashOrdered(table(a, 0), i(a, 1), s(a, 2)));
        r.add("reconcile_totals.total.column_sum", "table int string", "string", a -> Totals.columnSum(table(a, 0), i(a, 1), s(a, 2)));
        r.add("reconcile_totals.total.compare_totals", "table table", "table", a -> Totals.compareTotals(table(a, 0), table(a, 1)));
        r.add("reconcile_totals.total.control_totals", "table string string", "table",
                a -> Totals.controlTotals(table(a, 0), s(a, 1), s(a, 2)));
        r.add("reconcile_totals.total.group_totals", "table int int string", "table",
                a -> Totals.groupTotals(table(a, 0), i(a, 1), i(a, 2), s(a, 3)));
        r.add("reconcile_totals.total.row_hash", "list:string string", "string", a -> Totals.rowHash(strs(a, 0), s(a, 1)));
        r.add("reconcile_totals.total.sha256_hex", "string", "string", a -> Totals.sha256Hex(s(a, 0)));
        r.add("reconcile_totals.total.table_hash", "table string", "string", a -> Totals.tableHash(table(a, 0), s(a, 1)));
        r.add("reconcile_totals.total.table_hash_ordered", "table string", "string", a -> Totals.tableHashOrdered(table(a, 0), s(a, 1)));
        r.add("reconcile_totals.total.unmatched_rows", "table table string", "table",
                a -> Totals.unmatchedRows(table(a, 0), table(a, 1), s(a, 2)));
    }
}
