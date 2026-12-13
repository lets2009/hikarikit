Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Ranking
Imports Xunit

Namespace HikariKitTests

    Public Class RankingTests
        Private Shared ReadOnly Tables As String() = New String() {"ranking_abc.tsv", "ranking_rank.tsv"}

        <Fact>
        Public Sub 全関数の正解表()
            Dim funcs As New Dictionary(Of String, Entry)()
            RunnerRanking.Register(funcs)
            Assert.Equal(8, funcs.Count)
            Dim n As Integer = WireVectors.CheckAll(funcs, Tables)
            Assert.[True](n > (8 * 3), "照合した行数: " & n)
        End Sub
    End Class

End Namespace
