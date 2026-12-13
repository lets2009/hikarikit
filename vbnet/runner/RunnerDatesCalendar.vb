Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.DatesCalendar

Namespace HikariKitRunner

    Friend Module RunnerDatesCalendar

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "dates.calendar.normalize", "string", "string",
                Function(a) CompanyCalendar.Normalize(CStr(a(0))))
            Add(t, "dates.calendar.is_business_day", "date string", "bool",
                Function(a) CompanyCalendar.IsBusinessDay(CDate(a(0)), CStr(a(1))))
            Add(t, "dates.calendar.closed_reason", "date string", "string",
                Function(a) CompanyCalendar.ClosedReason(CDate(a(0)), CStr(a(1))))
            Add(t, "dates.calendar.next_business_day", "date string", "date",
                Function(a) CompanyCalendar.NextBusinessDay(CDate(a(0)), CStr(a(1))))
            Add(t, "dates.calendar.prev_business_day", "date string", "date",
                Function(a) CompanyCalendar.PrevBusinessDay(CDate(a(0)), CStr(a(1))))
            Add(t, "dates.calendar.add_business_days", "date int string", "date",
                Function(a) CompanyCalendar.AddBusinessDays(CDate(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "dates.calendar.adjust", "date enum string", "date",
                Function(a) CompanyCalendar.Adjust(CDate(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "dates.calendar.count_business_days", "date date string", "int",
                Function(a) CompanyCalendar.CountBusinessDays(CDate(a(0)), CDate(a(1)), CStr(a(2))))
            Add(t, "dates.calendar.list_business_days", "date date string", "list:date",
                Function(a) CompanyCalendar.ListBusinessDays(CDate(a(0)), CDate(a(1)), CStr(a(2))))
            Add(t, "dates.calendar.list_closed_days", "date date string", "table",
                Function(a) CompanyCalendar.ListClosedDays(CDate(a(0)), CDate(a(1)), CStr(a(2))))
            Add(t, "dates.calendar.business_days_in_month", "int int string", "int",
                Function(a) CompanyCalendar.BusinessDaysInMonth(CInt(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "dates.calendar.nth_business_day", "int int int string", "date",
                Function(a) CompanyCalendar.NthBusinessDay(CInt(a(0)), CInt(a(1)), CInt(a(2)), CStr(a(3))))
            Add(t, "dates.calendar.last_business_day", "int int string", "date",
                Function(a) CompanyCalendar.LastBusinessDay(CInt(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "dates.calendar.add_business_minutes", "string int string string", "string",
                Function(a) CompanyCalendar.AddBusinessMinutes(CStr(a(0)), CInt(a(1)), CStr(a(2)), CStr(a(3))))
            Add(t, "dates.calendar.business_minutes_between", "string string string string", "int",
                Function(a) CompanyCalendar.BusinessMinutesBetween(CStr(a(0)), CStr(a(1)), CStr(a(2)), CStr(a(3))))
            Add(t, "dates.holidays.list_year", "int", "table",
                Function(a) HolidayList.ListYear(CInt(a(0))))
            Add(t, "dates.holidays.list_range", "date date", "table",
                Function(a) HolidayList.ListRange(CDate(a(0)), CDate(a(1))))
            Add(t, "dates.holidays.next_holiday", "date", "table",
                Function(a) New List(Of String())() From { HolidayList.NextHoliday(CDate(a(0))) })
        End Sub

    End Module

End Namespace
