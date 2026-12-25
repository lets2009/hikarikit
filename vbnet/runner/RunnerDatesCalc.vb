Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.DatesCalc

Namespace HikariKitRunner

    Friend Module RunnerDatesCalc

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "dates.calc.weekday", "date enum", "int",
                Function(a) DateCalc.Weekday(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.calc.weekday_name", "date enum", "string",
                Function(a) DateCalc.WeekdayName(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.calc.is_weekend", "date", "bool",
                Function(a) DateCalc.IsWeekend(CDate(a(0))))
            Add(t, "dates.calc.next_weekday", "date enum bool", "date",
                Function(a) DateCalc.NextWeekday(CDate(a(0)), CInt(a(1)), CBool(a(2))))
            Add(t, "dates.calc.prev_weekday", "date enum bool", "date",
                Function(a) DateCalc.PrevWeekday(CDate(a(0)), CInt(a(1)), CBool(a(2))))
            Add(t, "dates.calc.nth_weekday", "int int int enum", "date",
                Function(a) DateCalc.NthWeekday(CInt(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "dates.calc.add_days", "date int", "date",
                Function(a) DateCalc.AddDays(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.calc.add_weeks", "date int", "date",
                Function(a) DateCalc.AddWeeks(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.calc.add_months", "date int enum", "date",
                Function(a) DateCalc.AddMonths(CDate(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "dates.calc.add_years", "date int enum", "date",
                Function(a) DateCalc.AddYears(CDate(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "dates.calc.add_ymd", "date int int int enum", "date",
                Function(a) DateCalc.AddYmd(CDate(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3)), CInt(a(4))))
            Add(t, "dates.calc.diff_days", "date date", "int",
                Function(a) DateCalc.DiffDays(CDate(a(0)), CDate(a(1))))
            Add(t, "dates.calc.diff_weeks", "date date", "int",
                Function(a) DateCalc.DiffWeeks(CDate(a(0)), CDate(a(1))))
            Add(t, "dates.calc.diff_months", "date date", "int",
                Function(a) DateCalc.DiffMonths(CDate(a(0)), CDate(a(1))))
            Add(t, "dates.calc.diff_years", "date date", "int",
                Function(a) DateCalc.DiffYears(CDate(a(0)), CDate(a(1))))
            Add(t, "dates.calc.diff_ymd", "date date", "list:int",
                Function(a) DateCalc.DiffYmd(CDate(a(0)), CDate(a(1))))
            Add(t, "dates.calc.first_of_month", "date", "date",
                Function(a) DateCalc.FirstOfMonth(CDate(a(0))))
            Add(t, "dates.calc.end_of_month", "date", "date",
                Function(a) DateCalc.EndOfMonth(CDate(a(0))))
            Add(t, "dates.calc.days_in_month", "int int", "int",
                Function(a) DateCalc.DaysInMonth(CInt(a(0)), CInt(a(1))))
            Add(t, "dates.calc.is_leap_year", "int", "bool",
                Function(a) DateCalc.IsLeapYear(CInt(a(0))))
            Add(t, "dates.calc.day_of_year", "date", "int",
                Function(a) DateCalc.DayOfYear(CDate(a(0))))
            Add(t, "dates.calc.add_year_month", "string int", "string",
                Function(a) DateCalc.AddYearMonth(CStr(a(0)), CInt(a(1))))
            Add(t, "dates.calc.diff_year_month", "string string", "int",
                Function(a) DateCalc.DiffYearMonth(CStr(a(0)), CStr(a(1))))
            Add(t, "dates.calc.list_year_months", "string string", "list:string",
                Function(a) DateCalc.ListYearMonths(CStr(a(0)), CStr(a(1))))
            Add(t, "dates.calc.week_start", "date enum", "date",
                Function(a) DateCalc.WeekStart(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.calc.week_end", "date enum", "date",
                Function(a) DateCalc.WeekEnd(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.calc.iso_week", "date", "int",
                Function(a) DateCalc.IsoWeek(CDate(a(0))))
            Add(t, "dates.calc.iso_week_year", "date", "int",
                Function(a) DateCalc.IsoWeekYear(CDate(a(0))))
            Add(t, "dates.calc.week_of_month", "date enum", "int",
                Function(a) DateCalc.WeekOfMonth(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.calc.fiscal_year", "date int", "int",
                Function(a) DateCalc.FiscalYear(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.calc.fiscal_year_start", "int int", "date",
                Function(a) DateCalc.FiscalYearStart(CInt(a(0)), CInt(a(1))))
            Add(t, "dates.calc.fiscal_year_end", "int int", "date",
                Function(a) DateCalc.FiscalYearEnd(CInt(a(0)), CInt(a(1))))
            Add(t, "dates.calc.fiscal_quarter", "date int", "int",
                Function(a) DateCalc.FiscalQuarter(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.calc.quarter_start", "date int", "date",
                Function(a) DateCalc.QuarterStart(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.calc.quarter_end", "date int", "date",
                Function(a) DateCalc.QuarterEnd(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.calc.fiscal_half", "date int", "int",
                Function(a) DateCalc.FiscalHalf(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.calc.overlaps", "date date date date", "bool",
                Function(a) DateCalc.Overlaps(CDate(a(0)), CDate(a(1)), CDate(a(2)), CDate(a(3))))
            Add(t, "dates.calc.overlap_days", "date date date date", "int",
                Function(a) DateCalc.OverlapDays(CDate(a(0)), CDate(a(1)), CDate(a(2)), CDate(a(3))))
            Add(t, "dates.calc.list_days", "date date int", "list:date",
                Function(a) DateCalc.ListDays(CDate(a(0)), CDate(a(1)), CInt(a(2))))
            Add(t, "dates.calc.is_valid_date", "string", "bool",
                Function(a) DateCalc.IsValidDate(CStr(a(0))))
            Add(t, "dates.wareki.era_of", "date", "string",
                Function(a) DateCalc.EraOf(CDate(a(0))))
            Add(t, "dates.wareki.era_year", "date", "int",
                Function(a) DateCalc.EraYear(CDate(a(0))))
            Add(t, "dates.wareki.eras", "", "table",
                Function(a) DateCalc.Eras())
            Add(t, "dates.wareki.to_seireki", "string int", "int",
                Function(a) DateCalc.ToSeireki(CStr(a(0)), CInt(a(1))))
            Add(t, "dates.wareki.year_from_code", "string enum", "int",
                Function(a) DateCalc.YearFromCode(CStr(a(0)), CInt(a(1))))
            Add(t, "dates.wareki.from_code", "string enum", "date",
                Function(a) DateCalc.FromCode(CStr(a(0)), CInt(a(1))))
            Add(t, "dates.wareki.to_code", "date enum", "string",
                Function(a) DateCalc.ToCode(CDate(a(0)), CInt(a(1))))
            Add(t, "dates.wareki.code_to_ymd", "string enum", "string",
                Function(a) DateCalc.CodeToYmd(CStr(a(0)), CInt(a(1))))
            Add(t, "dates.wareki.ymd_to_code", "string enum", "string",
                Function(a) DateCalc.YmdToCode(CStr(a(0)), CInt(a(1))))
            Add(t, "dates.wareki.format_with_rule", "date enum enum", "string",
                Function(a) DateCalc.FormatWithRule(CDate(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "dates.calc.eto_of_year", "int", "string",
                Function(a) DateCalc.EtoOfYear(CInt(a(0))))
            Add(t, "dates.calc.eto_of_day", "date", "string",
                Function(a) DateCalc.EtoOfDay(CDate(a(0))))
            Add(t, "dates.ages.school_grade", "date date", "int",
                Function(a) DateCalc.SchoolGrade(CDate(a(0)), CDate(a(1))))
        End Sub

    End Module

End Namespace
