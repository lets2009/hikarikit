#if HAS_DATESCALC
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.DatesCalc;

namespace HikariKitRunner
{
    internal static class DatesCalcFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "dates.calc.weekday", "date enum", "int", a => DateCalc.Weekday((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.weekday_name", "date enum", "string", a => DateCalc.WeekdayName((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.is_weekend", "date", "bool", a => DateCalc.IsWeekend((DateTime)a[0]));
            Program.Add(t, "dates.calc.next_weekday", "date enum bool", "date", a => DateCalc.NextWeekday((DateTime)a[0], (int)a[1], (bool)a[2]));
            Program.Add(t, "dates.calc.prev_weekday", "date enum bool", "date", a => DateCalc.PrevWeekday((DateTime)a[0], (int)a[1], (bool)a[2]));
            Program.Add(t, "dates.calc.nth_weekday", "int int int enum", "date", a => DateCalc.NthWeekday((int)a[0], (int)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "dates.calc.add_days", "date int", "date", a => DateCalc.AddDays((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.add_weeks", "date int", "date", a => DateCalc.AddWeeks((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.add_months", "date int enum", "date", a => DateCalc.AddMonths((DateTime)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "dates.calc.add_years", "date int enum", "date", a => DateCalc.AddYears((DateTime)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "dates.calc.add_ymd", "date int int int enum", "date",
                a => DateCalc.AddYmd((DateTime)a[0], (int)a[1], (int)a[2], (int)a[3], (int)a[4]));
            Program.Add(t, "dates.calc.diff_days", "date date", "int", a => DateCalc.DiffDays((DateTime)a[0], (DateTime)a[1]));
            Program.Add(t, "dates.calc.diff_weeks", "date date", "int", a => DateCalc.DiffWeeks((DateTime)a[0], (DateTime)a[1]));
            Program.Add(t, "dates.calc.diff_months", "date date", "int", a => DateCalc.DiffMonths((DateTime)a[0], (DateTime)a[1]));
            Program.Add(t, "dates.calc.diff_years", "date date", "int", a => DateCalc.DiffYears((DateTime)a[0], (DateTime)a[1]));
            Program.Add(t, "dates.calc.diff_ymd", "date date", "list:int", a => DateCalc.DiffYmd((DateTime)a[0], (DateTime)a[1]));
            Program.Add(t, "dates.calc.first_of_month", "date", "date", a => DateCalc.FirstOfMonth((DateTime)a[0]));
            Program.Add(t, "dates.calc.end_of_month", "date", "date", a => DateCalc.EndOfMonth((DateTime)a[0]));
            Program.Add(t, "dates.calc.days_in_month", "int int", "int", a => DateCalc.DaysInMonth((int)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.is_leap_year", "int", "bool", a => DateCalc.IsLeapYear((int)a[0]));
            Program.Add(t, "dates.calc.day_of_year", "date", "int", a => DateCalc.DayOfYear((DateTime)a[0]));
            Program.Add(t, "dates.calc.add_year_month", "string int", "string", a => DateCalc.AddYearMonth((string)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.diff_year_month", "string string", "int", a => DateCalc.DiffYearMonth((string)a[0], (string)a[1]));
            Program.Add(t, "dates.calc.list_year_months", "string string", "list:string",
                a => DateCalc.ListYearMonths((string)a[0], (string)a[1]));
            Program.Add(t, "dates.calc.week_start", "date enum", "date", a => DateCalc.WeekStart((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.week_end", "date enum", "date", a => DateCalc.WeekEnd((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.iso_week", "date", "int", a => DateCalc.IsoWeek((DateTime)a[0]));
            Program.Add(t, "dates.calc.iso_week_year", "date", "int", a => DateCalc.IsoWeekYear((DateTime)a[0]));
            Program.Add(t, "dates.calc.week_of_month", "date enum", "int", a => DateCalc.WeekOfMonth((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.fiscal_year", "date int", "int", a => DateCalc.FiscalYear((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.fiscal_year_start", "int int", "date", a => DateCalc.FiscalYearStart((int)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.fiscal_year_end", "int int", "date", a => DateCalc.FiscalYearEnd((int)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.fiscal_quarter", "date int", "int", a => DateCalc.FiscalQuarter((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.quarter_start", "date int", "date", a => DateCalc.QuarterStart((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.quarter_end", "date int", "date", a => DateCalc.QuarterEnd((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.fiscal_half", "date int", "int", a => DateCalc.FiscalHalf((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.calc.overlaps", "date date date date", "bool",
                a => DateCalc.Overlaps((DateTime)a[0], (DateTime)a[1], (DateTime)a[2], (DateTime)a[3]));
            Program.Add(t, "dates.calc.overlap_days", "date date date date", "int",
                a => DateCalc.OverlapDays((DateTime)a[0], (DateTime)a[1], (DateTime)a[2], (DateTime)a[3]));
            Program.Add(t, "dates.calc.list_days", "date date int", "list:date",
                a => DateCalc.ListDays((DateTime)a[0], (DateTime)a[1], (int)a[2]));
            Program.Add(t, "dates.calc.is_valid_date", "string", "bool", a => DateCalc.IsValidDate((string)a[0]));
            Program.Add(t, "dates.wareki.era_of", "date", "string", a => DateCalc.EraOf((DateTime)a[0]));
            Program.Add(t, "dates.wareki.era_year", "date", "int", a => DateCalc.EraYear((DateTime)a[0]));
            Program.Add(t, "dates.wareki.eras", "", "table", a => DateCalc.Eras());
            Program.Add(t, "dates.wareki.to_seireki", "string int", "int", a => DateCalc.ToSeireki((string)a[0], (int)a[1]));
            Program.Add(t, "dates.wareki.year_from_code", "string enum", "int", a => DateCalc.YearFromCode((string)a[0], (int)a[1]));
            Program.Add(t, "dates.wareki.from_code", "string enum", "date", a => DateCalc.FromCode((string)a[0], (int)a[1]));
            Program.Add(t, "dates.wareki.to_code", "date enum", "string", a => DateCalc.ToCode((DateTime)a[0], (int)a[1]));
            Program.Add(t, "dates.wareki.code_to_ymd", "string enum", "string", a => DateCalc.CodeToYmd((string)a[0], (int)a[1]));
            Program.Add(t, "dates.wareki.ymd_to_code", "string enum", "string", a => DateCalc.YmdToCode((string)a[0], (int)a[1]));
            Program.Add(t, "dates.wareki.format_with_rule", "date enum enum", "string",
                a => DateCalc.FormatWithRule((DateTime)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "dates.calc.eto_of_year", "int", "string", a => DateCalc.EtoOfYear((int)a[0]));
            Program.Add(t, "dates.calc.eto_of_day", "date", "string", a => DateCalc.EtoOfDay((DateTime)a[0]));
            Program.Add(t, "dates.ages.school_grade", "date date", "int", a => DateCalc.SchoolGrade((DateTime)a[0], (DateTime)a[1]));
        }
    }
}
#endif
