Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Linq
Imports MileageTechno.HikariKit.Dates

Namespace HikariKitRunner

    Friend Module RunnerDates

        Private Function Cal(flags As Object, closed As Object) As BusinessCalendar
            Dim days As IEnumerable(Of DateTime) = DirectCast(closed, List(Of Object)).Select(Function(x) CDate(x))
            Return BusinessCalendar.[Of](CType(CInt(flags), OffDays)).WithClosedDays(days)
        End Function

        Private Function AdjustOf(code As Object) As Adjust
            Return CType(Chk(code, 0, 1, 2, 3, 4), Adjust)
        End Function

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "dates.wareki.format", "date enum", "string",
                Function(a) Wareki.Format(CDate(a(0)), CType(Chk(a(1), 0, 1, 2, 3), WarekiStyle)))
            Add(t, "dates.wareki.parse", "string", "date", Function(a) Wareki.Parse(CStr(a(0))))
            Add(t, "dates.holidays.name_of", "date", "string", Function(a) Holidays.[NameOf](CDate(a(0))))
            Add(t, "dates.holidays.is_holiday", "date", "bool", Function(a) Holidays.IsHoliday(CDate(a(0))))
            Add(t, "dates.business_calendar.is_business_day", "date int list:date", "bool",
                Function(a) Cal(a(1), a(2)).IsBusinessDay(CDate(a(0))))
            Add(t, "dates.business_calendar.add_business_days", "date int int list:date", "date",
                Function(a) Cal(a(2), a(3)).AddBusinessDays(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.business_calendar.adjust", "date enum int list:date", "date",
                Function(a) Cal(a(2), a(3)).AdjustDate(CDate(a(0)), AdjustOf(a(1))))
            Add(t, "dates.business_calendar.count_business_days", "date date int list:date", "int",
                Function(a) Cal(a(2), a(3)).CountBusinessDays(CDate(a(0)), CDate(a(1))))
            Add(t, "dates.business_calendar.payment_date", "date int int int enum int list:date", "date",
                Function(a) Cal(a(5), a(6)).PaymentDate(CDate(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3)), AdjustOf(a(4))))
            Add(t, "dates.business_calendar.nth_business_day_of_month", "int int int int list:date", "date",
                Function(a) Cal(a(3), a(4)).NthBusinessDayOfMonth(CInt(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "dates.ages.age", "date date", "int", Function(a) Ages.Age(CDate(a(0)), CDate(a(1))))
            Add(t, "dates.ages.school_entry_year", "date", "int", Function(a) Ages.SchoolEntryYear(CDate(a(0))))
        End Sub

    End Module

End Namespace
