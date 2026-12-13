Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Aggregate

Namespace HikariKitRunner

    Friend Module RunnerAggregate

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "aggregate.period.period_of", "string enum string", "string", Function(a) Period.PeriodOf(CStr(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "aggregate.period.list_periods", "string string enum string", "list:string",
                Function(a) Period.ListPeriods(CStr(a(0)), CStr(a(1)), CInt(a(2)), CStr(a(3))))
            Add(t, "aggregate.period.by_period", "table enum string", "table", Function(a) Period.ByPeriod(Tbl(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "aggregate.age.age_band", "int int int", "string", Function(a) Age.AgeBand(CInt(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "aggregate.age.by_age_band", "list:string string int int", "table",
                Function(a) Age.ByAgeBand(Strs(a(0)), CStr(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "aggregate.histogram.bins", "list:string string", "table", Function(a) Histogram.Bins(Strs(a(0)), CStr(a(1))))
            Add(t, "aggregate.histogram.class_of", "string string string int", "list:string",
                Function(a) Histogram.ClassOf(CStr(a(0)), CStr(a(1)), CStr(a(2)), CInt(a(3))))
            Add(t, "aggregate.cross.crosstab", "table string", "table", Function(a) Cross.Crosstab(Tbl(a(0)), CStr(a(1))))
            Add(t, "aggregate.group.group_by", "table string", "table", Function(a) Group.GroupBy(Tbl(a(0)), CStr(a(1))))
        End Sub

    End Module

End Namespace
