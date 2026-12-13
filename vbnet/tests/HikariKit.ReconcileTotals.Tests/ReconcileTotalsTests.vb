Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.ReconcileTotals
Imports Xunit

Namespace HikariKitTests

    Public Class ReconcileTotalsTests

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerReconcileTotals.Register(t)
            Assert.Equal(12, t.Count)
            Assert.True(WireVectors.CheckAll(t, New String() {"reconcile_totals_hash.tsv", "reconcile_totals_totals.tsv"}) > 100)
        End Sub

        <Fact>
        Public Sub SHA256の公表値()
            Assert.Equal("e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", Totals.Sha256Hex(""))
            Assert.Equal("ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", Totals.Sha256Hex("abc"))
        End Sub

        <Fact>
        Public Sub 合計と照合()
            Dim t As New List(Of String())
            t.Add(New String() {"A", "1,000.50"})
            t.Add(New String() {"B", "△2.25"})
            t.Add(New String() {"A", ""})
            Assert.Equal("998.25", Totals.ColumnSum(t, 2, ""))
            Dim g As List(Of String()) = Totals.GroupTotals(t, 1, 2, "")
            Assert.Equal("A,2,1000.50", String.Join(",", g(0)))
            Dim a As New List(Of String())
            Dim b As New List(Of String())
            a.Add(New String() {"1", "sum"})
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Function() Totals.CompareTotals(a, b))
            Assert.Equal(HikariKitErrorKind.Protocol, e.Kind)
        End Sub
    End Class

End Namespace
