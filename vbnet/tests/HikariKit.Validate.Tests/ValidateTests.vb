Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Validate
Imports Xunit

Namespace HikariKitTests

    Public Class ValidateTests

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerValidate.Register(t)
            Assert.Equal(19, t.Count)
            Assert.True(WireVectors.CheckAll(t, New String() {"validate_value.tsv", "validate_rule.tsv", "validate_table.tsv"}) > 500)
        End Sub

        <Fact>
        Public Sub 値の形()
            Assert.True(ValueCheck.IsDate("2026-12-11", 0))
            Assert.False(ValueCheck.IsDate("2026-02-30", 0))
            Assert.True(ValueCheck.IsDate("20261211", 1))
            Assert.True(ValueCheck.IsDecimal("123.45", 5, 2))
            Assert.True(ValueCheck.MatchesMask("123-4567", "999-9999"))
            Assert.Equal(0, ValueCheck.CompareDecimal("1,000", "1000.00"))
        End Sub

        <Fact>
        Public Sub 規則と表の検査()
            Assert.Equal(0, RuleCheck.CheckValue("12", "int", New String() {}))
            Assert.Equal(111, RuleCheck.CheckValue("1x", "int", New String() {}))
            Dim rules As New List(Of String())
            rules.Add(New String() {"1", "required"})
            rules.Add(New String() {"2", "int"})
            Dim tbl As New List(Of String())
            tbl.Add(New String() {"", "a"})
            Dim errs As List(Of String()) = TableCheck.Check(tbl, rules, "")
            Assert.Equal(2, errs.Count)
            Assert.Equal("101", errs(0)(2))
            Dim bad As New List(Of String())
            bad.Add(New String() {"1"})
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Sub() TableCheck.Summary(bad))
            Assert.Equal(HikariKitErrorKind.Protocol, e.Kind)
        End Sub

        <Fact>
        Public Sub 行の間と合計()
            Dim tbl As New List(Of String())
            tbl.Add(New String() {"7", "3", "4"})
            tbl.Add(New String() {"12", "3", "4"})
            Dim rr As New List(Of String())
            rr.Add(New String() {"sumeq", "1", "2", "3"})
            Dim r As List(Of String()) = TableCheck.CheckRows(tbl, rr, "")
            Assert.Single(r)
            Assert.Equal("2", r(0)(0))
            Assert.Equal("186", r(0)(2))
        End Sub
    End Class

End Namespace
