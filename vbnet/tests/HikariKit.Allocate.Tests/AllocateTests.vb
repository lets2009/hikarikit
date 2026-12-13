Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Allocate
Imports MileageTechno.HikariKit.Bizcore
Imports Xunit

Namespace HikariKitTests

    Public Class AllocateTests

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerAllocate.Register(t)
            Assert.Equal(13, t.Count)
            Assert.True(WireVectors.CheckAll(t, New String() {"allocate_split.tsv", "allocate_price.tsv", "allocate_average.tsv"}) > 100)
        End Sub

        <Fact>
        Public Sub 按分の例()
            Assert.Equal(New Long() {34, 33, 33}, Split.Equal(100, 3, 0))
            Assert.Equal(New Long() {3333, 3333, 3334}, Split.ByRatio(10000, New Long() {1, 1, 1}, 2))
            Assert.Equal(New Long() {2, 3, 5}, Split.DiscountShares(New Long() {100, 200, 300}, 10, 0))
            Assert.Equal("12.50", Average.Weighted(New String() {"10", "15"}, New String() {"1", "1"}, 2, 1))
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Function() Split.ByRatio(10, New Long() {}, 0))
            Assert.Equal(HikariKitErrorKind.Invalid, e.Kind)
        End Sub
    End Class

End Namespace
