#if HAS_DATES
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Dates;

namespace HikariKitRunner
{
    internal static class DatesFuncs
    {
        private static BusinessCalendar Cal(object flags, object closed)
        {
            return BusinessCalendar.Of((OffDays)(int)flags).WithClosedDays(Values.Dates(closed));
        }

        private static Adjust Adj(object code)
        {
            return (Adjust)Values.Enum(code, 0, 1, 2, 3, 4);
        }

        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "dates.wareki.format", "date enum", "string",
                a => Wareki.Format((DateTime)a[0], (WarekiStyle)Values.Enum(a[1], 0, 1, 2, 3)));
            Program.Add(t, "dates.wareki.parse", "string", "date", a => Wareki.Parse((string)a[0]));
            Program.Add(t, "dates.holidays.name_of", "date", "string", a => Holidays.NameOf((DateTime)a[0]));
            Program.Add(t, "dates.holidays.is_holiday", "date", "bool", a => Holidays.IsHoliday((DateTime)a[0]));
            Program.Add(t, "dates.business_calendar.is_business_day", "date int list:date", "bool",
                a => Cal(a[1], a[2]).IsBusinessDay((DateTime)a[0]));
            Program.Add(t, "dates.business_calendar.add_business_days", "date int int list:date", "date",
                a => Cal(a[2], a[3]).AddBusinessDays((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.business_calendar.adjust", "date enum int list:date", "date",
                a => Cal(a[2], a[3]).AdjustDate((DateTime)a[0], Adj(a[1])));
            Program.Add(t, "dates.business_calendar.count_business_days", "date date int list:date", "int",
                a => Cal(a[2], a[3]).CountBusinessDays((DateTime)a[0], (DateTime)a[1]));
            Program.Add(t, "dates.business_calendar.payment_date", "date int int int enum int list:date", "date",
                a => Cal(a[5], a[6]).PaymentDate((DateTime)a[0], (int)a[1], (int)a[2], (int)a[3], Adj(a[4])));
            Program.Add(t, "dates.business_calendar.nth_business_day_of_month", "int int int int list:date", "date",
                a => Cal(a[3], a[4]).NthBusinessDayOfMonth((int)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "dates.ages.age", "date date", "int", a => Ages.Age((DateTime)a[0], (DateTime)a[1]));
            Program.Add(t, "dates.ages.school_entry_year", "date", "int", a => Ages.SchoolEntryYear((DateTime)a[0]));
        }
    }
}
#endif
