Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Dates
Imports Xunit

Namespace MileageTechno.HikariKit.Dates.Tests

    Public Class WarekiTests

        <Fact>
        Public Sub 書式()
            Dim ng As New List(Of String)()
            For Each r In Vectors.Read("wareki.csv")
                Dim d As DateTime = Vectors.D(r(0))
                For st As Integer = 0 To 3
                    Dim got As String
                    Try
                        got = Wareki.Format(d, CType(st, WarekiStyle))
                    Catch e As HikariKitDateException
                        got = Vectors.KindName(e)
                    End Try
                    If got <> r(1 + st) Then ng.Add(r(0) & " style=" & st & " 期待=" & r(1 + st) & " 結果=" & got)
                Next
            Next
            Assert.True(ng.Count = 0, String.Join(vbLf, ng))
        End Sub

        <Fact>
        Public Sub 読み取り()
            Dim ng As New List(Of String)()
            For Each r In Vectors.Read("wareki_parse.csv")
                Dim got As String
                Try
                    got = Vectors.Iso(Wareki.Parse(r(0)))
                Catch e As HikariKitDateException
                    got = Vectors.KindName(e)
                End Try
                If got <> r(1) Then ng.Add("[" & r(0) & "] 期待=" & r(1) & " 結果=" & got)

                Dim dt As DateTime
                Dim ok As Boolean = Wareki.TryParse(r(0), dt)
                If ok <> (r(1).Length = 10) Then ng.Add("TryParse [" & r(0) & "]")
            Next
            Assert.True(ng.Count = 0, String.Join(vbLf, ng))
        End Sub

        <Fact>
        Public Sub 元号と年()
            Assert.Equal(Era.Reiwa, Wareki.EraOf(New DateTime(2019, 5, 1)))
            Assert.Equal(1, Wareki.EraYear(New DateTime(2019, 5, 1)))
            Assert.Equal(New DateTime(1989, 1, 7), Wareki.ToDate(Era.Showa, 64, 1, 7))
            Assert.Equal(HikariKitDateErrorKind.Invalid,
                Assert.Throws(Of HikariKitDateException)(Sub() Wareki.ToDate(Era.Showa, 64, 1, 8)).Kind)
            Assert.Equal(HikariKitDateErrorKind.Parse, Assert.Throws(Of HikariKitDateException)(Sub() Wareki.Parse(Nothing)).Kind)
            Assert.Equal(HikariKitDateErrorKind.Invalid,
                Assert.Throws(Of HikariKitDateException)(Sub() Wareki.Format(New DateTime(2019, 5, 1), CType(9, WarekiStyle))).Kind)
            Assert.Equal("令和8年12月8日", Wareki.Format(New DateTime(2026, 12, 8, 15, 30, 0)))
            Assert.Equal("昭和", Era.Showa.Kanji())
            Assert.Equal("H"c, Era.Heisei.Letter())
        End Sub

    End Class

End Namespace
