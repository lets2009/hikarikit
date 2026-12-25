//go:build hikarikitrunner

package main

import (
	cal "mileage-techno.com/hikarikit/dates_calc"
)

// 日付の計算モジュール（dates_calc）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	classifiers = append(classifiers, func(err error) (string, bool) {
		if k := cal.KindName(err); k != "" {
			return "!" + k, true
		}
		return "", false
	})

	add("dates.calc.weekday", "date enum", "int", func(a args) (any, error) { return cal.Weekday(a.d(0), a.i(1)) })
	add("dates.calc.weekday_name", "date enum", "string", func(a args) (any, error) {
		return cal.WeekdayName(a.d(0), a.i(1))
	})
	add("dates.calc.is_weekend", "date", "bool", func(a args) (any, error) { return cal.IsWeekend(a.d(0)) })
	add("dates.calc.next_weekday", "date enum bool", "date", func(a args) (any, error) {
		return cal.NextWeekday(a.d(0), a.i(1), a.b(2))
	})
	add("dates.calc.prev_weekday", "date enum bool", "date", func(a args) (any, error) {
		return cal.PrevWeekday(a.d(0), a.i(1), a.b(2))
	})
	add("dates.calc.nth_weekday", "int int int enum", "date", func(a args) (any, error) {
		return cal.NthWeekday(a.i(0), a.i(1), a.i(2), a.i(3))
	})
	add("dates.calc.add_days", "date int", "date", func(a args) (any, error) { return cal.AddDays(a.d(0), a.i(1)) })
	add("dates.calc.add_weeks", "date int", "date", func(a args) (any, error) { return cal.AddWeeks(a.d(0), a.i(1)) })
	add("dates.calc.add_months", "date int enum", "date", func(a args) (any, error) {
		return cal.AddMonths(a.d(0), a.i(1), a.i(2))
	})
	add("dates.calc.add_years", "date int enum", "date", func(a args) (any, error) {
		return cal.AddYears(a.d(0), a.i(1), a.i(2))
	})
	add("dates.calc.add_ymd", "date int int int enum", "date", func(a args) (any, error) {
		return cal.AddYMD(a.d(0), a.i(1), a.i(2), a.i(3), a.i(4))
	})
	add("dates.calc.diff_days", "date date", "int", func(a args) (any, error) { return cal.DiffDays(a.d(0), a.d(1)) })
	add("dates.calc.diff_weeks", "date date", "int", func(a args) (any, error) { return cal.DiffWeeks(a.d(0), a.d(1)) })
	add("dates.calc.diff_months", "date date", "int", func(a args) (any, error) {
		return cal.DiffMonths(a.d(0), a.d(1))
	})
	add("dates.calc.diff_years", "date date", "int", func(a args) (any, error) { return cal.DiffYears(a.d(0), a.d(1)) })
	add("dates.calc.diff_ymd", "date date", "list:int", func(a args) (any, error) { return cal.DiffYMD(a.d(0), a.d(1)) })
	add("dates.calc.first_of_month", "date", "date", func(a args) (any, error) { return cal.FirstOfMonth(a.d(0)) })
	add("dates.calc.end_of_month", "date", "date", func(a args) (any, error) { return cal.EndOfMonth(a.d(0)) })
	add("dates.calc.days_in_month", "int int", "int", func(a args) (any, error) { return cal.DaysInMonth(a.i(0), a.i(1)) })
	add("dates.calc.is_leap_year", "int", "bool", func(a args) (any, error) { return cal.IsLeapYear(a.i(0)) })
	add("dates.calc.day_of_year", "date", "int", func(a args) (any, error) { return cal.DayOfYear(a.d(0)) })
	add("dates.calc.add_year_month", "string int", "string", func(a args) (any, error) {
		return cal.AddYearMonth(a.s(0), a.i(1))
	})
	add("dates.calc.diff_year_month", "string string", "int", func(a args) (any, error) {
		return cal.DiffYearMonth(a.s(0), a.s(1))
	})
	add("dates.calc.list_year_months", "string string", "list:string", func(a args) (any, error) {
		return cal.ListYearMonths(a.s(0), a.s(1))
	})
	add("dates.calc.week_start", "date enum", "date", func(a args) (any, error) { return cal.WeekStart(a.d(0), a.i(1)) })
	add("dates.calc.week_end", "date enum", "date", func(a args) (any, error) { return cal.WeekEnd(a.d(0), a.i(1)) })
	add("dates.calc.iso_week", "date", "int", func(a args) (any, error) { return cal.ISOWeek(a.d(0)) })
	add("dates.calc.iso_week_year", "date", "int", func(a args) (any, error) { return cal.ISOWeekYear(a.d(0)) })
	add("dates.calc.week_of_month", "date enum", "int", func(a args) (any, error) {
		return cal.WeekOfMonth(a.d(0), a.i(1))
	})
	add("dates.calc.fiscal_year", "date int", "int", func(a args) (any, error) { return cal.FiscalYear(a.d(0), a.i(1)) })
	add("dates.calc.fiscal_year_start", "int int", "date", func(a args) (any, error) {
		return cal.FiscalYearStart(a.i(0), a.i(1))
	})
	add("dates.calc.fiscal_year_end", "int int", "date", func(a args) (any, error) {
		return cal.FiscalYearEnd(a.i(0), a.i(1))
	})
	add("dates.calc.fiscal_quarter", "date int", "int", func(a args) (any, error) {
		return cal.FiscalQuarter(a.d(0), a.i(1))
	})
	add("dates.calc.quarter_start", "date int", "date", func(a args) (any, error) {
		return cal.QuarterStart(a.d(0), a.i(1))
	})
	add("dates.calc.quarter_end", "date int", "date", func(a args) (any, error) { return cal.QuarterEnd(a.d(0), a.i(1)) })
	add("dates.calc.fiscal_half", "date int", "int", func(a args) (any, error) { return cal.FiscalHalf(a.d(0), a.i(1)) })
	add("dates.calc.overlaps", "date date date date", "bool", func(a args) (any, error) {
		return cal.Overlaps(a.d(0), a.d(1), a.d(2), a.d(3))
	})
	add("dates.calc.overlap_days", "date date date date", "int", func(a args) (any, error) {
		return cal.OverlapDays(a.d(0), a.d(1), a.d(2), a.d(3))
	})
	add("dates.calc.list_days", "date date int", "list:date", func(a args) (any, error) {
		return cal.ListDays(a.d(0), a.d(1), a.i(2))
	})
	add("dates.calc.is_valid_date", "string", "bool", func(a args) (any, error) { return cal.IsValidDate(a.s(0)), nil })
	add("dates.wareki.era_of", "date", "string", func(a args) (any, error) { return cal.EraOf(a.d(0)) })
	add("dates.wareki.era_year", "date", "int", func(a args) (any, error) { return cal.EraYear(a.d(0)) })
	add("dates.wareki.eras", "", "table", func(a args) (any, error) { return cal.EraRows(), nil })
	add("dates.wareki.to_seireki", "string int", "int", func(a args) (any, error) { return cal.ToSeireki(a.s(0), a.i(1)) })
	add("dates.wareki.year_from_code", "string enum", "int", func(a args) (any, error) {
		return cal.YearFromCode(a.s(0), a.i(1))
	})
	add("dates.wareki.from_code", "string enum", "date", func(a args) (any, error) {
		return cal.FromCode(a.s(0), a.i(1))
	})
	add("dates.wareki.to_code", "date enum", "string", func(a args) (any, error) { return cal.ToCode(a.d(0), a.i(1)) })
	add("dates.wareki.code_to_ymd", "string enum", "string", func(a args) (any, error) {
		return cal.CodeToYmd(a.s(0), a.i(1))
	})
	add("dates.wareki.ymd_to_code", "string enum", "string", func(a args) (any, error) {
		return cal.YmdToCode(a.s(0), a.i(1))
	})
	add("dates.wareki.format_with_rule", "date enum enum", "string", func(a args) (any, error) {
		return cal.FormatWithRule(a.d(0), a.i(1), a.i(2))
	})
	add("dates.calc.eto_of_year", "int", "string", func(a args) (any, error) { return cal.EtoOfYear(a.i(0)) })
	add("dates.calc.eto_of_day", "date", "string", func(a args) (any, error) { return cal.EtoOfDay(a.d(0)) })
	add("dates.ages.school_grade", "date date", "int", func(a args) (any, error) {
		return cal.SchoolGrade(a.d(0), a.d(1))
	})
}
