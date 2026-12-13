Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Delta

Namespace HikariKitRunner

    Friend Module RunnerDelta

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "delta.diff.added", "table table string", "table",
                Function(a) DeltaDiff.Added(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "delta.diff.changed_columns", "table table string", "table",
                Function(a) DeltaDiff.ChangedColumns(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "delta.diff.changed_rows", "table table string", "table",
                Function(a) DeltaDiff.ChangedRows(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "delta.diff.deleted", "table table string", "table",
                Function(a) DeltaDiff.Deleted(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "delta.diff.diff", "table table string", "table",
                Function(a) DeltaDiff.Diff(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "delta.diff.is_same", "table table string", "bool",
                Function(a) DeltaDiff.IsSame(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
            Add(t, "delta.diff.summary", "table table string", "list:int",
                Function(a) DeltaDiff.Summary(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
        End Sub
    End Module

End Namespace
