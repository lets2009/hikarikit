Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Report
Imports Xunit

Namespace HikariKitTests

    Public Class ReportTests
        Private Shared ReadOnly Tables As String() = New String() {"report_break.tsv", "report_format.tsv", "report_page.tsv"}

        <Fact>
        Public Sub 全関数の正解表()
            Dim funcs As New Dictionary(Of String, Entry)()
            RunnerReport.Register(funcs)
            Assert.Equal(10, funcs.Count)
            Dim n As Integer = WireVectors.CheckAll(funcs, Tables)
            Assert.[True](n > (10 * 3), "照合した行数: " & n)
        End Sub
    End Class

End Namespace
