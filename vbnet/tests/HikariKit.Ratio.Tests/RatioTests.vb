Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Ratio
Imports Xunit

Namespace HikariKitTests

    Public Class RatioTests
        Private Shared ReadOnly Tables As String() = New String() {"ratio_rate.tsv", "ratio_series.tsv"}

        <Fact>
        Public Sub 全関数の正解表()
            Dim funcs As New Dictionary(Of String, Entry)()
            RunnerRatio.Register(funcs)
            Assert.Equal(11, funcs.Count)
            Dim n As Integer = WireVectors.CheckAll(funcs, Tables)
            Assert.[True](n > (11 * 3), "照合した行数: " & n)
        End Sub
    End Class

End Namespace
