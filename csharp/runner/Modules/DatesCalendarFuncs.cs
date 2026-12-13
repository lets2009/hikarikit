#if HAS_DATESCALENDAR
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.DatesCalendar;

namespace HikariKitRunner
{
    internal static class DatesCalendarFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "dates.calendar.normalize", "string", "string", a => CompanyCalendar.Normalize((string)a[0]));
            Program.Add(t, "dates.calendar.is_business_day", "date string", "bool",
                a => CompanyCalendar.IsBusinessDay((DateTime)a[0], (string)a[1]));
            Program.Add(t, "dates.calendar.closed_reason", "date string", "string",
                a => CompanyCalendar.ClosedReason((DateTime)a[0], (string)a[1]));
            Program.Add(t, "dates.calendar.next_business_day", "date string", "date",
                a => CompanyCalendar.NextBusinessDay((DateTime)a[0], (string)a[1]));
            Program.Add(t, "dates.calendar.prev_business_day", "date string", "date",
                a => CompanyCalendar.PrevBusinessDay((DateTime)a[0], (string)a[1]));
            Program.Add(t, "dates.calendar.add_business_days", "date int string", "date",
                a => CompanyCalendar.AddBusinessDays((DateTime)a[0], (int)a[1], (string)a[2]));
            Program.Add(t, "dates.calendar.adjust", "date enum string", "date",
                a => CompanyCalendar.Adjust((DateTime)a[0], (int)a[1], (string)a[2]));
            Program.Add(t, "dates.calendar.count_business_days", "date date string", "int",
                a => CompanyCalendar.CountBusinessDays((DateTime)a[0], (DateTime)a[1], (string)a[2]));
            Program.Add(t, "dates.calendar.list_business_days", "date date string", "list:date",
                a => CompanyCalendar.ListBusinessDays((DateTime)a[0], (DateTime)a[1], (string)a[2]));
            Program.Add(t, "dates.calendar.list_closed_days", "date date string", "table",
                a => CompanyCalendar.ListClosedDays((DateTime)a[0], (DateTime)a[1], (string)a[2]));
            Program.Add(t, "dates.calendar.business_days_in_month", "int int string", "int",
                a => CompanyCalendar.BusinessDaysInMonth((int)a[0], (int)a[1], (string)a[2]));
            Program.Add(t, "dates.calendar.nth_business_day", "int int int string", "date",
                a => CompanyCalendar.NthBusinessDay((int)a[0], (int)a[1], (int)a[2], (string)a[3]));
            Program.Add(t, "dates.calendar.last_business_day", "int int string", "date",
                a => CompanyCalendar.LastBusinessDay((int)a[0], (int)a[1], (string)a[2]));
            Program.Add(t, "dates.calendar.add_business_minutes", "string int string string", "string",
                a => CompanyCalendar.AddBusinessMinutes((string)a[0], (int)a[1], (string)a[2], (string)a[3]));
            Program.Add(t, "dates.calendar.business_minutes_between", "string string string string", "int",
                a => CompanyCalendar.BusinessMinutesBetween((string)a[0], (string)a[1], (string)a[2], (string)a[3]));
            Program.Add(t, "dates.holidays.list_year", "int", "table", a => HolidayList.ListYear((int)a[0]));
            Program.Add(t, "dates.holidays.list_range", "date date", "table", a => HolidayList.ListRange((DateTime)a[0], (DateTime)a[1]));
            Program.Add(t, "dates.holidays.next_holiday", "date", "table",
                a => new List<string[]> { HolidayList.NextHoliday((DateTime)a[0]) });
        }
    }
}
#endif
