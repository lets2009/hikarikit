package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.delta.Diff

/** delta モジュール（hikarikit.delta）の関数。 */
object DeltaFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("delta.diff.added", "table table string", "table") { a -> Diff.added(argTable(a, 0), argTable(a, 1), argS(a, 2)) }
        r.add("delta.diff.changed_columns", "table table string", "table") { a ->
            Diff.changedColumns(argTable(a, 0), argTable(a, 1), argS(a, 2))
        }
        r.add("delta.diff.changed_rows", "table table string", "table") { a -> Diff.changedRows(argTable(a, 0), argTable(a, 1), argS(a, 2)) }
        r.add("delta.diff.deleted", "table table string", "table") { a -> Diff.deleted(argTable(a, 0), argTable(a, 1), argS(a, 2)) }
        r.add("delta.diff.diff", "table table string", "table") { a -> Diff.diff(argTable(a, 0), argTable(a, 1), argS(a, 2)) }
        r.add("delta.diff.is_same", "table table string", "bool") { a -> Diff.isSame(argTable(a, 0), argTable(a, 1), argS(a, 2)) }
        r.add("delta.diff.summary", "table table string", "list:int") { a -> Diff.summary(argTable(a, 0), argTable(a, 1), argS(a, 2)) }
    }
}
