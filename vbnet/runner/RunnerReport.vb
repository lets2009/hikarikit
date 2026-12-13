Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Report

Namespace HikariKitRunner

    Friend Module RunnerReport

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "report.break.insert_totals", "table string", "table", Function(a) Break.InsertTotals(Tbl(a(0)), CStr(a(1))))
            Add(t, "report.break.break_levels", "table string", "list:int", Function(a) Break.BreakLevels(Tbl(a(0)), CStr(a(1))))
            Add(t, "report.break.running_total", "table string", "list:string", Function(a) Break.RunningTotal(Tbl(a(0)), CStr(a(1))))
            Add(t, "report.page.breaks", "list:string int string", "list:int", Function(a) Page.Breaks(Strs(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "report.page.numbers", "list:string int string", "list:int", Function(a) Page.Numbers(Strs(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "report.page.carry", "list:string list:int", "table", Function(a) Page.Carry(Strs(a(0)), ListArgs.Longs(a(1))))
            Add(t, "report.format.blank_repeats", "table string", "table", Function(a) Format.BlankRepeats(Tbl(a(0)), CStr(a(1))))
            Add(t, "report.format.display_width", "string", "int", Function(a) Format.DisplayWidth(CStr(a(0))))
            Add(t, "report.format.fit", "string int enum enum", "string", Function(a) Format.Fit(CStr(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "report.format.amount", "string int enum bool bool", "string",
                Function(a) Format.Amount(CStr(a(0)), CInt(a(1)), CInt(a(2)), CBool(a(3)), CBool(a(4))))
        End Sub

    End Module

End Namespace
