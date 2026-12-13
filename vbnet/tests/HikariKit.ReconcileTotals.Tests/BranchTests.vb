Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.ReconcileTotals
Imports Xunit

Namespace HikariKitTests

    ''' <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    Public Class ReconcileTotalsBranchTests
        <Fact>
        Public Sub 列の指定に種類が無いと誤り()
            Dim table As New List(Of String()) From {New String() {"1"}}
            Assert.Throws(Of HikariKitException)(Function() Totals.ControlTotals(table, "cols=1", ""))
            Assert.NotNull(Totals.ControlTotals(table, "cols=1:sum", ""))
        End Sub
    End Class

End Namespace
