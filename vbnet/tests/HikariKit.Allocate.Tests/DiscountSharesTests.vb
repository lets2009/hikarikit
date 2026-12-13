Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Allocate
Imports MileageTechno.HikariKit.Bizcore
Imports Xunit

Namespace HikariKitTests

    ''' <summary>明細ごとの値引き額（tsuhan が使う内部 API）の誤り</summary>
    Public Class DiscountSharesTests
        <Fact>
        Public Sub 値引きが合計を超えると誤り()
            Assert.Throws(Of HikariKitException)(Function() Split.DiscountShares(New Long() {100, 200}, 301, 0))
            Assert.Throws(Of HikariKitException)(Function() Split.DiscountShares(New Long() {100, 200}, -1, 0))
            Assert.Throws(Of HikariKitException)(Function() Split.DiscountShares(New Long() {}, 0, 0))
            Dim s As Long = 0
            For Each x As Long In Split.DiscountShares(New Long() {100, 200}, 300, 0)
                s += x
            Next
            Assert.Equal(300L, s)
        End Sub
    End Class

End Namespace
