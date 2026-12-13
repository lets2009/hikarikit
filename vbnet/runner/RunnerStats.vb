Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Stats

Namespace HikariKitRunner

    Friend Module RunnerStats

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "stats.basic.count", "list:string", "int", Function(a) StatsCalc.Count(Strs(a(0))))
            Add(t, "stats.basic.sum", "list:string", "string", Function(a) StatsCalc.Sum(Strs(a(0))))
            Add(t, "stats.basic.min", "list:string", "string", Function(a) StatsCalc.Min(Strs(a(0))))
            Add(t, "stats.basic.max", "list:string", "string", Function(a) StatsCalc.Max(Strs(a(0))))
            Add(t, "stats.basic.range", "list:string", "string", Function(a) StatsCalc.Range(Strs(a(0))))
            Add(t, "stats.basic.mean", "list:string int enum", "string", Function(a) StatsCalc.Mean(Strs(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "stats.basic.median", "list:string int enum", "string", Function(a) StatsCalc.Median(Strs(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "stats.basic.mode", "list:string enum", "string", Function(a) StatsCalc.Mode(Strs(a(0)), CInt(a(1))))
            Add(t, "stats.basic.modes", "list:string", "list:string", Function(a) StatsCalc.Modes(Strs(a(0))))
            Add(t, "stats.basic.quantile", "list:string string enum int enum", "string",
                Function(a) StatsCalc.Quantile(Strs(a(0)), CStr(a(1)), CInt(a(2)), CInt(a(3)), CInt(a(4))))
            Add(t, "stats.basic.iqr", "list:string enum int enum", "string",
                Function(a) StatsCalc.Iqr(Strs(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "stats.basic.variance", "list:string enum int enum", "string",
                Function(a) StatsCalc.Variance(Strs(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "stats.basic.stddev", "list:string enum int enum", "string",
                Function(a) StatsCalc.Stddev(Strs(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "stats.basic.covariance", "list:string list:string enum int enum", "string",
                Function(a) StatsCalc.Covariance(Strs(a(0)), Strs(a(1)), CInt(a(2)), CInt(a(3)), CInt(a(4))))
            Add(t, "stats.basic.weighted_mean", "list:string list:string int enum", "string",
                Function(a) StatsCalc.WeightedMean(Strs(a(0)), Strs(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "stats.basic.sqrt", "string int enum", "string", Function(a) StatsCalc.Sqrt(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "stats.basic.round", "string int enum", "string", Function(a) StatsCalc.Round(CStr(a(0)), CInt(a(1)), CInt(a(2))))
        End Sub

    End Module

End Namespace
