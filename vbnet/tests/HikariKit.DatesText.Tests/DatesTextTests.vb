Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Dates
Imports MileageTechno.HikariKit.DatesText
Imports Xunit

Namespace MileageTechno.HikariKit.DatesText.Tests

    Public Class DatesTextTests

        Private Shared ReadOnly Tables As String() = New String() {
            "dates_ext_text_parse.tsv",
            "dates_ext_text_format.tsv"
        }

        Private Shared Function BuildFns() As SortedDictionary(Of String, Func(Of String(), Object))
            Dim f As New SortedDictionary(Of String, Func(Of String(), Object))(StringComparer.Ordinal)
            f("dates.text.parse_date") = Function(r) DateText.ParseDate(r(0))
            f("dates.text.format_date") = Function(r) DateText.FormatDate(Vectors.D(r(0)), r(1))
            f("dates.text.format_range") = Function(r) DateText.FormatRange(Vectors.D(r(0)), Vectors.D(r(1)), Vectors.I(r(2)))
            f("dates.text.parse_year_month") = Function(r) DateText.ParseYearMonth(r(0))
            f("dates.text.format_year_month") = Function(r) DateText.FormatYearMonth(r(0), Vectors.I(r(1)))
            Return f
        End Function

        <Fact>
        Public Sub 全関数の正解表()
            Dim fns As SortedDictionary(Of String, Func(Of String(), Object)) = BuildFns()
            Assert.Equal(5, fns.Count)
            Dim n As Integer = Vectors.Check(Tables, fns)
            Assert.True(n > 800, "照合した行数: " & n)
        End Sub

        <Fact>
        Public Sub 読み取りは日付型で返す()
            Assert.Equal(New DateTime(2026, 1, 5), DateText.ParseDate("令和8年1月5日（月）"))
            Assert.Equal(New DateTime(2019, 5, 1), DateText.ParseDate("令和元年5月1日"))
        End Sub

        <Fact>
        Public Sub 誤りの種類()
            Dim texts As String() = New String() {"1/5", "2026/2/30", "2026年1月5日(火)", "平成32年1月1日"}
            Dim kinds As HikariKitDateErrorKind() = New HikariKitDateErrorKind() {
                HikariKitDateErrorKind.Parse, HikariKitDateErrorKind.Invalid, HikariKitDateErrorKind.Invalid, HikariKitDateErrorKind.Invalid}
            For i As Integer = 0 To texts.Length - 1
                Dim text As String = texts(i)
                Dim e As HikariKitDateException = Assert.Throws(Of HikariKitDateException)(Sub() DateText.ParseDate(text))
                Assert.True(kinds(i) = e.Kind, text)
            Next
        End Sub

        <Fact>
        Public Sub 書式()
            Assert.Equal("令和8年12月10日(木)", DateText.FormatDate(New DateTime(2026, 12, 10), "ggge年m月d日(aaa)"))
            Assert.Equal("2026年4月1日〜30日",
                DateText.FormatRange(New DateTime(2026, 4, 1), New DateTime(2026, 4, 30), DateText.RangeSeirekiShort))
        End Sub

    End Class

End Namespace
