Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Stats
Imports Xunit

Namespace HikariKitTests

    Public Class StatsTests
        Private Shared ReadOnly Tables As String() = New String() {"stats_basic.tsv", "stats_dispersion.tsv", "stats_quantile.tsv"}

        <Fact>
        Public Sub 全関数の正解表()
            Dim funcs As New Dictionary(Of String, Entry)()
            RunnerStats.Register(funcs)
            Assert.Equal(17, funcs.Count)
            Dim n As Integer = WireVectors.CheckAll(funcs, Tables)
            Assert.[True](n > 100, "照合した行数: " & n)
        End Sub

        <Fact>
        Public Sub 平均と標準偏差()
            Dim v As String() = New String() {"2", "4", "4", "4", "5", "5", "7", "9"}
            Assert.Equal("5.00", StatsCalc.Mean(v, 2, 1))
            Assert.Equal("2.00", StatsCalc.Stddev(v, 0, 2, 1))
        End Sub

        <Fact>
        Public Sub 途中が64ビットを超えても答えが入れば返す()
            Const m As String = "999999999999999"
            Dim l As List(Of String) = New List(Of String)()
            For i As Integer = 0 To 9299
                l.Add(m)
            Next
            For i As Integer = 0 To 9299
                l.Add("-" & m)
            Next
            l.Add("7")
            Assert.Equal("7", StatsCalc.Sum(l))
            Assert.Equal("250000000000.00", StatsCalc.Variance(New String() {"0", "999999.999999999"}, 0, 2, 1))
            Dim big As List(Of String) = New List(Of String)()
            For i As Integer = 0 To 9299
                big.Add(m)
            Next
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Function() StatsCalc.Sum(big))
            Assert.Equal("!RANGE", e.Code)
        End Sub

        <Fact>
        Public Sub 値なしは_null()
            Assert.Null(StatsCalc.Min(New String(-1) {}))
            Assert.Null(StatsCalc.Mean(New String(-1) {}, 2, 1))
            Assert.Null(StatsCalc.Mode(New String() {"1", "2", "3"}, 0))
        End Sub
    End Class

End Namespace
