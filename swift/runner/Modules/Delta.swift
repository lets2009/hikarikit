#if HAS_DELTA
import HikariKit

// Delta の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func deltaFunctions() -> [String: Entry] {
    return [
        "delta.diff.added": entryX("table table string", "table") { a in .table(try DeltaDiff.added(a.t(0), a.t(1), a.s(2))) },
        "delta.diff.changed_columns": entryX("table table string", "table") { a in .table(try DeltaDiff.changedColumns(a.t(0), a.t(1), a.s(2))) },
        "delta.diff.changed_rows": entryX("table table string", "table") { a in .table(try DeltaDiff.changedRows(a.t(0), a.t(1), a.s(2))) },
        "delta.diff.deleted": entryX("table table string", "table") { a in .table(try DeltaDiff.deleted(a.t(0), a.t(1), a.s(2))) },
        "delta.diff.diff": entryX("table table string", "table") { a in .table(try DeltaDiff.diff(a.t(0), a.t(1), a.s(2))) },
        "delta.diff.is_same": entryX("table table string", "bool") { a in .bool(try DeltaDiff.isSame(a.t(0), a.t(1), a.s(2))) },
        "delta.diff.summary": entryX("table table string", "list:int") { a in .list((try DeltaDiff.summary(a.t(0), a.t(1), a.s(2))).map { .int($0) }) },
    ]
}
#endif
