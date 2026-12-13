Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports Xunit

Namespace MileageTechno.HikariKit.Tsugo.Tests

    ''' <summary>null を渡したときの誤り</summary>
    Public Class NullArgTests
        <Fact>
        Public Sub 引数がNothingなら誤り()
            Assert.Throws(Of ArgumentNullException)(Function() Combination.Find(Nothing, 1, ""))
            Assert.Throws(Of ArgumentNullException)(Function() Combination.Find(New List(Of Long)(), 1, Nothing))
            Dim rows As New List(Of IReadOnlyList(Of String))()
            Assert.Throws(Of ArgumentNullException)(Function() Match.Reconcile(Nothing, rows, "x"))
            Assert.Throws(Of ArgumentNullException)(Function() Match.Reconcile(rows, Nothing, "x"))
            Assert.Throws(Of ArgumentNullException)(Function() Match.Reconcile(rows, rows, Nothing))
            Assert.Throws(Of ArgumentNullException)(Function() Match.Summary(Nothing))
        End Sub

        Private Shared Function T(ParamArray rows As String()()) As IReadOnlyList(Of IReadOnlyList(Of String))
            Dim l As New List(Of IReadOnlyList(Of String))()
            For Each r As String() In rows
                l.Add(r)
            Next
            Return l
        End Function

        <Fact>
        Public Sub 桁が多すぎるnormは誤り()
            Assert.Throws(Of HikariKitTsugoException)(Function() Match.Reconcile(T(), T(), "key=1:1;norm=1000"))
            Assert.Throws(Of HikariKitTsugoException)(Function() Match.Reconcile(T(), T(), "key=1:1;norm=256"))
        End Sub

        <Fact>
        Public Sub 日付の桁が数字でなければ読めない列と短い行とNothingの列()
            Dim r As IReadOnlyList(Of MatchRow) = Match.Reconcile(
                T(New String() {"A", "2026-11-3 "}, New String() {"B", "2026-11-3a"}, New String() {"C"}, New String() {"D", Nothing}),
                T(New String() {"A", "2026-11-30"}, New String() {"B", "2026-11-30"}, New String() {"C", "2026-11-30"}, New String() {"D", "2026-11-30"}),
                "key=1:1;cmp=2:2:date:0")
            Assert.Equal(4, r.Count)
            For Each x As MatchRow In r
                Assert.Equal("BAD", x.Status)
            Next
        End Sub
    End Class

End Namespace
