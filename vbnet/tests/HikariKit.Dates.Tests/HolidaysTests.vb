Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Dates
Imports Xunit

Namespace MileageTechno.HikariKit.Dates.Tests

    Public Class HolidaysTests

        <Fact>
        Public Sub 内閣府の表と全日一致する()
            Dim expect As New Dictionary(Of DateTime, String)()
            Dim maxYear As Integer = 0
            For Each r In Vectors.Read("holidays.csv")
                Dim d As DateTime = Vectors.D(r(0))
                expect(d) = r(1)
                maxYear = Math.Max(maxYear, d.Year)
            Next
            Dim ng As New List(Of String)()
            Dim days As Integer = 0
            Dim cur As New DateTime(Holidays.MinYear, 1, 1)
            While cur.Year <= maxYear
                Dim e As String = Nothing
                expect.TryGetValue(cur, e)
                Dim g As String = Holidays.[NameOf](cur)
                If e <> g Then ng.Add(Vectors.Iso(cur) & " 期待=" & e & " 結果=" & g)
                If Holidays.IsHoliday(cur) <> (e IsNot Nothing) Then ng.Add(Vectors.Iso(cur) & " IsHoliday")
                days += 1
                cur = cur.AddDays(1)
            End While
            Assert.True(ng.Count = 0, String.Join(vbLf, ng.GetRange(0, Math.Min(20, ng.Count))))
            Assert.True(days > 26000)
        End Sub

        <Fact>
        Public Sub 範囲外はRange()
            Dim e = Assert.Throws(Of HikariKitDateException)(Sub() Holidays.[NameOf](New DateTime(1954, 12, 31)))
            Assert.Equal(HikariKitDateErrorKind.Range, e.Kind)
            Assert.Throws(Of HikariKitDateException)(Sub() Holidays.IsHoliday(New DateTime(2100, 1, 1)))
        End Sub

        <Fact>
        Public Sub 公表前の年は予測として妥当な数()
            For y As Integer = 2028 To Holidays.MaxYear
                Dim cnt As Integer = 0
                Dim d As New DateTime(y, 1, 1)
                While d.Year = y
                    If Holidays.IsHoliday(d) Then cnt += 1
                    d = d.AddDays(1)
                End While
                Assert.InRange(cnt, 16, 22)
            Next
            Assert.Equal("成人の日", Holidays.[NameOf](New DateTime(2028, 1, 10)))
            Assert.Equal("休日", Holidays.[NameOf](New DateTime(2032, 9, 21)))
        End Sub

        <Fact>
        Public Sub 時刻は無視する()
            Assert.Equal("勤労感謝の日", Holidays.[NameOf](New DateTime(2026, 11, 23, 23, 59, 59)))
        End Sub

    End Class

End Namespace
