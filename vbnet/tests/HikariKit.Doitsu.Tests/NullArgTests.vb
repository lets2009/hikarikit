Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports Xunit

Namespace MileageTechno.HikariKit.Doitsu.Tests

    ''' <summary>null を渡したときの誤り</summary>
    Public Class NullArgTests
        <Fact>
        Public Sub 表やspecがNothingなら誤り()
            Assert.Throws(Of ArgumentNullException)(Function() Cluster.Group(Nothing, "fields=1:exact:1"))
            Assert.Throws(Of ArgumentNullException)(Function() Cluster.Pairs(Nothing, "fields=1:exact:1"))
            Assert.Throws(Of ArgumentNullException)(Function() Score.Pair(Nothing, New List(Of String)(), "fields=1:exact:1"))
            Assert.Throws(Of ArgumentNullException)(Function() Score.Pair(New List(Of String)(), Nothing, "fields=1:exact:1"))
            Assert.Throws(Of HikariKitDoitsuException)(Function() Score.Pair(New List(Of String)(), New List(Of String)(), Nothing))
        End Sub

        <Fact>
        Public Sub 補助面の文字を含む束ねのキーと短い行とNothingの詳細()
            Dim rows As New List(Of IReadOnlyList(Of String)) From {
                New List(Of String) From {ChrW(&HD842) & ChrW(&HDFB7) & "田太郎", "a"},
                New List(Of String) From {ChrW(&HD842) & ChrW(&HDFB7) & "田花子"},
                New List(Of String) From {Nothing, "a"}
            }
            Dim g As IReadOnlyList(Of GroupRow) = Cluster.Group(rows, "fields=2:exact:1;threshold=1;block=1:exact:2")
            Assert.Equal(3, g.Count)
            Assert.Equal(New PairRow(1, 2, 3, Nothing).GetHashCode(), New PairRow(1, 2, 3, Nothing).GetHashCode())
        End Sub

        <Fact>
        Public Sub 点数の等価は列の数と列の番号も見る()
            Dim x As New List(Of String) From {"a", "a"}
            Dim whole As PairScore = Score.Pair(x, x, "fields=1:exact:100")
            Dim second As PairScore = Score.Pair(x, x, "fields=2:exact:100")
            Dim split As PairScore = Score.Pair(x, x, "fields=1:exact:50,2:exact:50")
            Assert.False(whole.Equals(second))
            Assert.False(whole.Equals(split))
            Assert.False(whole.Equals(CType(Nothing, PairScore)))
        End Sub
    End Class

End Namespace
