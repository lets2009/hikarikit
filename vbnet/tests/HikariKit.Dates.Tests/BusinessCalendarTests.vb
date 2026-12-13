Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Dates
Imports Xunit

Namespace MileageTechno.HikariKit.Dates.Tests

    Public Class BusinessCalendarTests

        Private Shared Sub Check(ng As List(Of String), expect As String, got As String, label As String)
            If expect <> got Then ng.Add(label & " 期待=" & expect & " 結果=" & got)
        End Sub

        ''' <summary>答え。日付のエラーは種類の名前（RANGE・INVALID）にする（正解表に境目のエラーの行がある）</summary>
        Private Shared Function Ev(f As Func(Of String)) As String
            Try
                Return f()
            Catch e As HikariKitDateException
                Return Vectors.KindName(e)
            End Try
        End Function

        <Fact>
        Public Sub 営業日の判定()
            Dim ng As New List(Of String)()
            For Each r In Vectors.Read("bd_is.csv")
                Dim got As String = Ev(Function() If(Vectors.Calendar(r(1), r(2)).IsBusinessDay(Vectors.D(r(0))), "1", "0"))
                Check(ng, r(3), got, "is " & r(0) & " flags=" & r(1))
            Next
            Assert.True(ng.Count = 0, String.Join(vbLf, ng))
        End Sub

        <Fact>
        Public Sub n営業日後()
            Dim ng As New List(Of String)()
            For Each r In Vectors.Read("bd_add.csv")
                Dim got As String = Ev(Function() Vectors.Iso(Vectors.Calendar(r(2), r(3)).AddBusinessDays(Vectors.D(r(0)), Vectors.I(r(1)))))
                Check(ng, r(4), got, "add " & r(0) & " n=" & r(1) & " flags=" & r(2))
            Next
            Assert.True(ng.Count = 0, String.Join(vbLf, ng))
        End Sub

        <Fact>
        Public Sub 寄せ()
            Dim ng As New List(Of String)()
            For Each r In Vectors.Read("bd_adjust.csv")
                Dim got As String = Ev(Function() Vectors.Iso(Vectors.Calendar(r(2), r(3)).AdjustDate(Vectors.D(r(0)), CType(Vectors.I(r(1)), Adjust))))
                Check(ng, r(4), got, "adjust " & r(0) & " mode=" & r(1))
            Next
            Assert.True(ng.Count = 0, String.Join(vbLf, ng))
        End Sub

        <Fact>
        Public Sub 営業日数()
            Dim ng As New List(Of String)()
            For Each r In Vectors.Read("bd_count.csv")
                Dim got As String = Ev(Function() Vectors.Calendar(r(2), r(3)).CountBusinessDays(Vectors.D(r(0)), Vectors.D(r(1))).ToString(System.Globalization.CultureInfo.InvariantCulture))
                Check(ng, r(4), got, "count " & r(0) & "〜" & r(1))
            Next
            Assert.True(ng.Count = 0, String.Join(vbLf, ng))
        End Sub

        <Fact>
        Public Sub 締め日と支払日()
            Dim ng As New List(Of String)()
            For Each r In Vectors.Read("payment.csv")
                Dim got As String = Ev(Function() Vectors.Iso(Vectors.Calendar(r(5), r(6)).PaymentDate(Vectors.D(r(0)),
                    Vectors.I(r(1)), Vectors.I(r(2)), Vectors.I(r(3)), CType(Vectors.I(r(4)), Adjust))))
                Check(ng, r(7), got, "payment " & String.Join(",", r))
            Next
            Assert.True(ng.Count = 0, String.Join(vbLf, ng))
        End Sub

        <Fact>
        Public Sub 月のn番目の営業日()
            Dim ng As New List(Of String)()
            For Each r In Vectors.Read("bd_nth.csv")
                Dim got As String
                Try
                    got = Vectors.Iso(Vectors.Calendar(r(3), r(4)).NthBusinessDayOfMonth(Vectors.I(r(0)), Vectors.I(r(1)), Vectors.I(r(2))))
                Catch e As HikariKitDateException
                    got = Vectors.KindName(e)
                End Try
                Check(ng, r(5), got, "nth " & r(0) & "-" & r(1) & " n=" & r(2) & " flags=" & r(3))
            Next
            Assert.True(ng.Count = 0, String.Join(vbLf, ng))
            Assert.Equal(New DateTime(2026, 12, 28), BusinessCalendar.Government.LastBusinessDayOfMonth(2026, 12))
            Assert.Equal(New DateTime(2027, 1, 4), BusinessCalendar.Government.FirstBusinessDayOfMonth(2027, 1))
        End Sub

        <Fact>
        Public Sub エラー()
            Assert.Equal(HikariKitDateErrorKind.Range, Assert.Throws(Of HikariKitDateException)(
                Sub() BusinessCalendar.Standard.IsBusinessDay(New DateTime(2100, 1, 4))).Kind)
            Assert.True(BusinessCalendar.[Of](OffDays.None).IsBusinessDay(New DateTime(2100, 1, 4)))
            Assert.Throws(Of HikariKitDateException)(
                Sub() BusinessCalendar.Standard.AddBusinessDays(New DateTime(2099, 12, 30), 5))
            Assert.Throws(Of HikariKitDateException)(
                Sub() BusinessCalendar.Standard.AdjustDate(New DateTime(2026, 12, 12), CType(9, Adjust)))
            Assert.Throws(Of HikariKitDateException)(
                Sub() BusinessCalendar.Standard.PaymentDate(New DateTime(2026, 1, 1), -1, 1, 0, Adjust.None))
            Assert.Equal(HikariKitDateErrorKind.Range, Assert.Throws(Of HikariKitDateException)(
                Sub() BusinessCalendar.[Of](OffDays.None).AddBusinessDays(DateTime.MaxValue.Date, 1)).Kind)

            ' 毎日休み → 無限ループせず Invalid
            Dim all As New List(Of DateTime)()
            Dim d As New DateTime(2026, 1, 1)
            While d <= New DateTime(2027, 1, 1)
                all.Add(d)
                d = d.AddDays(1)
            End While
            Assert.Equal(HikariKitDateErrorKind.Invalid, Assert.Throws(Of HikariKitDateException)(
                Sub() BusinessCalendar.[Of](OffDays.None).WithClosedDays(all).AddBusinessDays(New DateTime(2025, 12, 31), 1)).Kind)
        End Sub

        <Fact>
        Public Sub 時刻つきの日付も日付として扱う()
            Dim cal As BusinessCalendar = BusinessCalendar.Standard.WithClosedDays(New DateTime() {New DateTime(2026, 8, 13, 9, 0, 0)})
            Assert.False(cal.IsBusinessDay(New DateTime(2026, 8, 13, 18, 0, 0)))
            Assert.Equal(New DateTime(2026, 12, 14), cal.AddBusinessDays(New DateTime(2026, 12, 11, 17, 0, 0), 1))
        End Sub

    End Class

End Namespace
