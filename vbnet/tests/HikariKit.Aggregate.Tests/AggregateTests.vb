Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Aggregate
Imports Xunit

Namespace HikariKitTests

    Public Class AggregateTests
        Private Shared ReadOnly Tables As String() = New String() {"aggregate_age.tsv", "aggregate_cross.tsv", "aggregate_histogram.tsv", "aggregate_period.tsv"}

        <Fact>
        Public Sub 全関数の正解表()
            Dim funcs As New Dictionary(Of String, Entry)()
            RunnerAggregate.Register(funcs)
            Assert.Equal(9, funcs.Count)
            Dim n As Integer = WireVectors.CheckAll(funcs, Tables)
            Assert.[True](n > (9 * 3), "照合した行数: " & n)
        End Sub
    End Class

End Namespace
