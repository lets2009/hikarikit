Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Csv
Imports Xunit

Namespace HikariKitTests

    Public Class CsvTests

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerCsv.Register(t)
            Assert.Equal(16, t.Count)
            Assert.True(WireVectors.CheckAll(t, New String() {"csv_cell.tsv", "csv_line.tsv", "csv_sheet.tsv"}) > 100)
        End Sub

        <Fact>
        Public Sub 読み書き()
            Dim r As List(Of String()) = Sheet.Parse("a,""b,""""c""""""" & vbCrLf & "1,2", 0, False)
            Assert.Equal(2, r.Count)
            Assert.Equal("b,""c""", r(0)(1))
            Assert.Equal("a,""b,""""c""""""" & vbLf & "1,2", Sheet.Format(r, 0, 1, 0, 0))
            Assert.Equal(1, Sheet.DetectDelimiter("a" & vbTab & "b" & vbTab & "c"))
            Assert.Null(Sheet.GetCell("a,b", 0, 2, 1))
        End Sub

        <Fact>
        Public Sub セル番地とエラー()
            Assert.Equal(16384, Cell.ColumnToNumber("XFD"))
            Assert.Equal("$B$2", Cell.FormatRef(2, 2, 1))
            Assert.Equal(New Integer() {1, 1, 3, 3}, Cell.ParseRange("C3:A1"))
            Dim e1 As HikariKitException = Assert.Throws(Of HikariKitException)(Sub() Sheet.Parse("""a", 0, False))
            Assert.Equal("!PARSE", e1.Code)
            Dim e2 As HikariKitException = Assert.Throws(Of HikariKitException)(Function() Cell.ColumnToNumber("XFE"))
            Assert.Equal("!RANGE", e2.Code)
        End Sub
    End Class

End Namespace
