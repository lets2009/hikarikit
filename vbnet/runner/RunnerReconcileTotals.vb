Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.ReconcileTotals

Namespace HikariKitRunner

    Friend Module RunnerReconcileTotals

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "reconcile_totals.total.block_hashes", "table int string", "table",
                Function(a) Totals.BlockHashes(ListArgs.Table(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "reconcile_totals.total.column_hash", "table int string", "string",
                Function(a) Totals.ColumnHash(ListArgs.Table(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "reconcile_totals.total.column_hash_ordered", "table int string", "string",
                Function(a) Totals.ColumnHashOrdered(ListArgs.Table(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "reconcile_totals.total.column_sum", "table int string", "string",
                Function(a) Totals.ColumnSum(ListArgs.Table(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "reconcile_totals.total.compare_totals", "table table", "table",
                Function(a) Totals.CompareTotals(ListArgs.Table(a(0)), ListArgs.Table(a(1))))
            Add(t, "reconcile_totals.total.control_totals", "table string string", "table",
                Function(a) Totals.ControlTotals(ListArgs.Table(a(0)), CStr(a(1)), CStr(a(2))))
            Add(t, "reconcile_totals.total.group_totals", "table int int string", "table",
                Function(a) Totals.GroupTotals(ListArgs.Table(a(0)), CInt(a(1)), CInt(a(2)), CStr(a(3))))
            Add(t, "reconcile_totals.total.row_hash", "list:string string", "string",
                Function(a) Totals.RowHash(ListArgs.Strings(a(0)), CStr(a(1))))
            Add(t, "reconcile_totals.total.sha256_hex", "string", "string", Function(a) Totals.Sha256Hex(CStr(a(0))))
            Add(t, "reconcile_totals.total.table_hash", "table string", "string", Function(a) Totals.TableHash(ListArgs.Table(a(0)), CStr(a(1))))
            Add(t, "reconcile_totals.total.table_hash_ordered", "table string", "string",
                Function(a) Totals.TableHashOrdered(ListArgs.Table(a(0)), CStr(a(1))))
            Add(t, "reconcile_totals.total.unmatched_rows", "table table string", "table",
                Function(a) Totals.UnmatchedRows(ListArgs.Table(a(0)), ListArgs.Table(a(1)), CStr(a(2))))
        End Sub
    End Module

End Namespace
