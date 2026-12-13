package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;

import com.mileagetechno.hikarikit.delta.Diff;

/** delta モジュール（hikarikit.delta）の関数。 */
public final class DeltaFns {
    private DeltaFns() {
    }

    public static void register(Reg r) {
        r.add("delta.diff.added", "table table string", "table", a -> Diff.added(table(a, 0), table(a, 1), s(a, 2)));
        r.add("delta.diff.changed_columns", "table table string", "table", a -> Diff.changedColumns(table(a, 0), table(a, 1), s(a, 2)));
        r.add("delta.diff.changed_rows", "table table string", "table", a -> Diff.changedRows(table(a, 0), table(a, 1), s(a, 2)));
        r.add("delta.diff.deleted", "table table string", "table", a -> Diff.deleted(table(a, 0), table(a, 1), s(a, 2)));
        r.add("delta.diff.diff", "table table string", "table", a -> Diff.diff(table(a, 0), table(a, 1), s(a, 2)));
        r.add("delta.diff.is_same", "table table string", "bool", a -> Diff.isSame(table(a, 0), table(a, 1), s(a, 2)));
        r.add("delta.diff.summary", "table table string", "list:int", a -> Diff.summary(table(a, 0), table(a, 1), s(a, 2)));
    }
}
