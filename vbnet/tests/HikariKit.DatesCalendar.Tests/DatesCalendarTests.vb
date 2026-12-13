Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Dates
Imports MileageTechno.HikariKit.DatesCalendar
Imports Xunit

Namespace MileageTechno.HikariKit.DatesCalendar.Tests

    Public Class DatesCalendarTests

        Private Shared ReadOnly Tables As String() = New String() {
            "dates_ext_calendar_def.tsv",
            "dates_ext_calendar_move.tsv",
            "dates_ext_calendar_count.tsv",
            "dates_ext_holidays.tsv",
            "dates_ext_hours.tsv"
        }

        Private Shared Function BuildFns() As SortedDictionary(Of String, Func(Of String(), Object))
            Dim f As New SortedDictionary(Of String, Func(Of String(), Object))(StringComparer.Ordinal)
            f("dates.calendar.normalize") = Function(r) CompanyCalendar.Normalize(r(0))
            f("dates.calendar.is_business_day") = Function(r) CompanyCalendar.IsBusinessDay(Vectors.D(r(0)), r(1))
            f("dates.calendar.closed_reason") = Function(r) CompanyCalendar.ClosedReason(Vectors.D(r(0)), r(1))
            f("dates.calendar.next_business_day") = Function(r) CompanyCalendar.NextBusinessDay(Vectors.D(r(0)), r(1))
            f("dates.calendar.prev_business_day") = Function(r) CompanyCalendar.PrevBusinessDay(Vectors.D(r(0)), r(1))
            f("dates.calendar.add_business_days") = Function(r) CompanyCalendar.AddBusinessDays(Vectors.D(r(0)), Vectors.I(r(1)), r(2))
            f("dates.calendar.adjust") = Function(r) CompanyCalendar.Adjust(Vectors.D(r(0)), Vectors.I(r(1)), r(2))
            f("dates.calendar.count_business_days") = Function(r) CompanyCalendar.CountBusinessDays(Vectors.D(r(0)), Vectors.D(r(1)), r(2))
            f("dates.calendar.list_business_days") = Function(r) CompanyCalendar.ListBusinessDays(Vectors.D(r(0)), Vectors.D(r(1)), r(2))
            f("dates.calendar.list_closed_days") = Function(r) CompanyCalendar.ListClosedDays(Vectors.D(r(0)), Vectors.D(r(1)), r(2))
            f("dates.calendar.business_days_in_month") = Function(r) CompanyCalendar.BusinessDaysInMonth(Vectors.I(r(0)), Vectors.I(r(1)), r(2))
            f("dates.calendar.nth_business_day") = Function(r) CompanyCalendar.NthBusinessDay(Vectors.I(r(0)), Vectors.I(r(1)), Vectors.I(r(2)), r(3))
            f("dates.calendar.last_business_day") = Function(r) CompanyCalendar.LastBusinessDay(Vectors.I(r(0)), Vectors.I(r(1)), r(2))
            f("dates.calendar.add_business_minutes") = Function(r) CompanyCalendar.AddBusinessMinutes(r(0), Vectors.I(r(1)), r(2), r(3))
            f("dates.calendar.business_minutes_between") = Function(r) CompanyCalendar.BusinessMinutesBetween(r(0), r(1), r(2), r(3))
            f("dates.holidays.list_year") = Function(r) HolidayList.ListYear(Vectors.I(r(0)))
            f("dates.holidays.list_range") = Function(r) HolidayList.ListRange(Vectors.D(r(0)), Vectors.D(r(1)))
            f("dates.holidays.next_holiday") = Function(r) New List(Of String())() From { HolidayList.NextHoliday(Vectors.D(r(0))) }
            Return f
        End Function

        <Fact>
        Public Sub 全関数の正解表()
            Dim fns As SortedDictionary(Of String, Func(Of String(), Object)) = BuildFns()
            Assert.Equal(18, fns.Count)
            Dim n As Integer = Vectors.Check(Tables, fns)
            Assert.True(n > 1500, "照合した行数: " & n)
        End Sub

        <Fact>
        Public Sub 定義の誤りは場所つき()
            Dim e As HikariKitCalendarException = Assert.Throws(Of HikariKitCalendarException)(
                Sub() CompanyCalendar.Normalize("base=std;yearly=12-29..01-03,13-01"))
            Assert.Equal(HikariKitDateErrorKind.Invalid, e.Kind)
            Assert.Equal("yearly:2", e.Where)
            e = Assert.Throws(Of HikariKitCalendarException)(Sub() CompanyCalendar.Normalize("foo=1"))
            Assert.Equal("foo", e.Where)
        End Sub

        <Fact>
        Public Sub 日付型で受け渡す()
            Assert.Equal(New DateTime(2026, 12, 30), CompanyCalendar.AddBusinessDays(New DateTime(2026, 12, 25), 3, "base=std"))
            Assert.Null(CompanyCalendar.ClosedReason(New DateTime(2026, 12, 10), "base=std"))
            Assert.Equal("土曜", CompanyCalendar.ClosedReason(New DateTime(2026, 12, 12), "base=std"))
            Assert.Equal("2027-01-01,元日", String.Join(",", HolidayList.NextHoliday(New DateTime(2026, 12, 9))))
        End Sub

    End Class

End Namespace
