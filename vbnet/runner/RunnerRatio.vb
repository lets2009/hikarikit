Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Ratio

Namespace HikariKitRunner

    Friend Module RunnerRatio

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "ratio.rate.percent", "string string enum int enum", "string",
                Function(a) Rate.Percent(CStr(a(0)), CStr(a(1)), CInt(a(2)), CInt(a(3)), CInt(a(4))))
            Add(t, "ratio.rate.share", "list:string int enum", "list:string", Function(a) Rate.Share(Strs(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "ratio.rate.share_fit", "list:string int", "list:string", Function(a) Rate.ShareFit(Strs(a(0)), CInt(a(1))))
            Add(t, "ratio.rate.growth", "string string int enum", "string", Function(a) Rate.Growth(CStr(a(0)), CStr(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "ratio.rate.achievement", "string string string int enum", "string",
                Function(a) Rate.Achievement(CStr(a(0)), CStr(a(1)), CStr(a(2)), CInt(a(3)), CInt(a(4))))
            Add(t, "ratio.rate.contribution", "list:string list:string enum int enum", "list:string",
                Function(a) Rate.Contribution(Strs(a(0)), Strs(a(1)), CInt(a(2)), CInt(a(3)), CInt(a(4))))
            Add(t, "ratio.rate.series_change", "table int int enum", "table",
                Function(a) Rate.SeriesChange(Tbl(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "ratio.series.moving_average", "list:string int int int enum", "list:string",
                Function(a) Series.MovingAverage(Strs(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3)), CInt(a(4))))
            Add(t, "ratio.series.cumulative", "list:string", "list:string", Function(a) Series.Cumulative(Strs(a(0))))
            Add(t, "ratio.series.cumulative_share", "list:string int enum", "list:string",
                Function(a) Series.CumulativeShare(Strs(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "ratio.series.index", "list:string int int enum", "list:string",
                Function(a) Series.Index(Strs(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
        End Sub

    End Module

End Namespace
