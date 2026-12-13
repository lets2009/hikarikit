Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Ranking

Namespace HikariKitRunner

    Friend Module RunnerRanking

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "ranking.rank.rank", "list:string enum enum", "list:string", Function(a) Rank.RankOf(Strs(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "ranking.rank.rank_table", "table enum enum", "table", Function(a) Rank.RankTable(Tbl(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "ranking.rank.top_n", "table int enum bool", "table", Function(a) Rank.TopN(Tbl(a(0)), CInt(a(1)), CInt(a(2)), CBool(a(3))))
            Add(t, "ranking.rank.percent_rank", "list:string string int enum", "string",
                Function(a) Rank.PercentRank(Strs(a(0)), CStr(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "ranking.rank.deviation_score", "list:string int enum", "list:string",
                Function(a) Rank.DeviationScore(Strs(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "ranking.abc.classify", "table string", "table", Function(a) Abc.Classify(Tbl(a(0)), CStr(a(1))))
            Add(t, "ranking.abc.summary", "table int enum", "table", Function(a) Abc.Summary(Tbl(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "ranking.abc.pareto_count", "list:string string", "int", Function(a) Abc.ParetoCount(Strs(a(0)), CStr(a(1))))
        End Sub

    End Module

End Namespace
