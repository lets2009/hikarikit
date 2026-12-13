Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Validate
Imports Xunit

Namespace HikariKitTests

    ''' <summary>誤りの一覧の理由ごとの集計。知らない番号の理由は空</summary>
    Public Class SummaryExtraTests
        <Fact>
        Public Sub 知らない番号の理由は空()
            Dim rows As New List(Of String())() From {New String() {"1", "2", "999", "x", "v"}, New String() {"2", "2", "999", "x", "w"}}
            Dim s As IList(Of String()) = TableCheck.Summary(rows)
            Assert.Single(s)
            Assert.Equal("999||2", String.Join("|", s(0)))
        End Sub
    End Class

End Namespace
