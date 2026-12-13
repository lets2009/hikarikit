Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Migrate
Imports Xunit

Namespace HikariKitTests

    Public Class MigrateTests

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerMigrate.Register(t)
            Assert.Equal(18, t.Count)
            Dim n As Integer = WireVectors.CheckAll(t, New String() {
                "migrate_number.tsv", "migrate_text.tsv", "migrate_blank_bool.tsv", "migrate_convert_value.tsv", "migrate_convert_table.tsv"})
            Assert.True(n > 2000)
        End Sub

        <Fact>
        Public Sub 数のゆれ()
            Assert.Equal("-1234.5", MigrateValue.ParseNumber("△1,234.50", 2))
            Assert.Equal("1234", MigrateValue.ParseNumber("￥１，２３４円", 0))
            Assert.Equal("12.35", MigrateValue.SetScale("12.345", 2, 1))
            Assert.True(MigrateValue.IsBlank(" N/A "))
            Assert.True(MigrateValue.ParseBool("○").Value)
            Assert.Null(MigrateValue.ParseBool("-"))
        End Sub

        <Fact>
        Public Sub エラーの種類()
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Sub() MigrateValue.ParseNumber("abc", 0))
            Assert.Equal(HikariKitErrorKind.Parse, e.Kind)
            e = Assert.Throws(Of HikariKitException)(Sub() MigrateValue.FitInt("300", 8, False))
            Assert.Equal(HikariKitErrorKind.Range, e.Kind)
            Dim defs As New List(Of String())() From {New String() {"x", "1", "number"}}
            e = Assert.Throws(Of HikariKitException)(Sub() MigrateConvert.Apply(New List(Of String())() From {New String() {"abc"}}, defs, ""))
            Assert.Equal("1:1", e.Where)
            Assert.Equal("!INVALID@1:1", e.Code)
        End Sub

        <Fact>
        Public Sub 表の一括変換()
            Dim defs As New List(Of String())() From {New String() {"金額", "2", "number", "0"}, New String() {"コード", "1", "pad", "5", "0", "L"}}
            Dim tbl As New List(Of String())() From {New String() {"12", "1,500"}}
            Dim r As List(Of String()) = MigrateConvert.Apply(tbl, defs, "")
            Assert.Equal("1500|00012", String.Join("|", r(0)))
        End Sub
    End Class

End Namespace
