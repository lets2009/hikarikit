package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.datescalc.DateCalc

/** dates_calc モジュール（hikarikit.datescalc）の関数。 */
object DatesCalcFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("dates.calc.weekday", "date enum", "int") { a -> DateCalc.weekday(argD(a, 0), argI(a, 1)) }
        r.add("dates.calc.weekday_name", "date enum", "string") { a -> DateCalc.weekdayName(argD(a, 0), argI(a, 1)) }
        r.add("dates.calc.is_weekend", "date", "bool") { a -> DateCalc.isWeekend(argD(a, 0)) }
        r.add("dates.calc.next_weekday", "date enum bool", "date") { a -> DateCalc.nextWeekday(argD(a, 0), argI(a, 1), argB(a, 2)) }
        r.add("dates.calc.prev_weekday", "date enum bool", "date") { a -> DateCalc.prevWeekday(argD(a, 0), argI(a, 1), argB(a, 2)) }
        r.add("dates.calc.nth_weekday", "int int int enum", "date") { a -> DateCalc.nthWeekday(argI(a, 0), argI(a, 1), argI(a, 2), argI(a, 3)) }
        r.add("dates.calc.add_days", "date int", "date") { a -> DateCalc.addDays(argD(a, 0), argI(a, 1)) }
        r.add("dates.calc.add_weeks", "date int", "date") { a -> DateCalc.addWeeks(argD(a, 0), argI(a, 1)) }
        r.add("dates.calc.add_months", "date int enum", "date") { a -> DateCalc.addMonths(argD(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("dates.calc.add_years", "date int enum", "date") { a -> DateCalc.addYears(argD(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("dates.calc.add_ymd", "date int int int enum", "date") { a -> DateCalc.addYmd(argD(a, 0), argI(a, 1), argI(a, 2), argI(a, 3), argI(a, 4)) }
        r.add("dates.calc.diff_days", "date date", "int") { a -> DateCalc.diffDays(argD(a, 0), argD(a, 1)) }
        r.add("dates.calc.diff_weeks", "date date", "int") { a -> DateCalc.diffWeeks(argD(a, 0), argD(a, 1)) }
        r.add("dates.calc.diff_months", "date date", "int") { a -> DateCalc.diffMonths(argD(a, 0), argD(a, 1)) }
        r.add("dates.calc.diff_years", "date date", "int") { a -> DateCalc.diffYears(argD(a, 0), argD(a, 1)) }
        r.add("dates.calc.diff_ymd", "date date", "list:int") { a -> DateCalc.diffYmd(argD(a, 0), argD(a, 1)) }
        r.add("dates.calc.first_of_month", "date", "date") { a -> DateCalc.firstOfMonth(argD(a, 0)) }
        r.add("dates.calc.end_of_month", "date", "date") { a -> DateCalc.endOfMonth(argD(a, 0)) }
        r.add("dates.calc.days_in_month", "int int", "int") { a -> DateCalc.daysInMonth(argI(a, 0), argI(a, 1)) }
        r.add("dates.calc.is_leap_year", "int", "bool") { a -> DateCalc.isLeapYear(argI(a, 0)) }
        r.add("dates.calc.day_of_year", "date", "int") { a -> DateCalc.dayOfYear(argD(a, 0)) }
        r.add("dates.calc.add_year_month", "string int", "string") { a -> DateCalc.addYearMonth(argS(a, 0), argI(a, 1)) }
        r.add("dates.calc.diff_year_month", "string string", "int") { a -> DateCalc.diffYearMonth(argS(a, 0), argS(a, 1)) }
        r.add("dates.calc.list_year_months", "string string", "list:string") { a -> DateCalc.listYearMonths(argS(a, 0), argS(a, 1)) }
        r.add("dates.calc.week_start", "date enum", "date") { a -> DateCalc.weekStart(argD(a, 0), argI(a, 1)) }
        r.add("dates.calc.week_end", "date enum", "date") { a -> DateCalc.weekEnd(argD(a, 0), argI(a, 1)) }
        r.add("dates.calc.iso_week", "date", "int") { a -> DateCalc.isoWeek(argD(a, 0)) }
        r.add("dates.calc.iso_week_year", "date", "int") { a -> DateCalc.isoWeekYear(argD(a, 0)) }
        r.add("dates.calc.week_of_month", "date enum", "int") { a -> DateCalc.weekOfMonth(argD(a, 0), argI(a, 1)) }
        r.add("dates.calc.fiscal_year", "date int", "int") { a -> DateCalc.fiscalYear(argD(a, 0), argI(a, 1)) }
        r.add("dates.calc.fiscal_year_start", "int int", "date") { a -> DateCalc.fiscalYearStart(argI(a, 0), argI(a, 1)) }
        r.add("dates.calc.fiscal_year_end", "int int", "date") { a -> DateCalc.fiscalYearEnd(argI(a, 0), argI(a, 1)) }
        r.add("dates.calc.fiscal_quarter", "date int", "int") { a -> DateCalc.fiscalQuarter(argD(a, 0), argI(a, 1)) }
        r.add("dates.calc.quarter_start", "date int", "date") { a -> DateCalc.quarterStart(argD(a, 0), argI(a, 1)) }
        r.add("dates.calc.quarter_end", "date int", "date") { a -> DateCalc.quarterEnd(argD(a, 0), argI(a, 1)) }
        r.add("dates.calc.fiscal_half", "date int", "int") { a -> DateCalc.fiscalHalf(argD(a, 0), argI(a, 1)) }
        r.add("dates.calc.overlaps", "date date date date", "bool") { a -> DateCalc.overlaps(argD(a, 0), argD(a, 1), argD(a, 2), argD(a, 3)) }
        r.add("dates.calc.overlap_days", "date date date date", "int") { a -> DateCalc.overlapDays(argD(a, 0), argD(a, 1), argD(a, 2), argD(a, 3)) }
        r.add("dates.calc.list_days", "date date int", "list:date") { a -> DateCalc.listDays(argD(a, 0), argD(a, 1), argI(a, 2)) }
        r.add("dates.calc.is_valid_date", "string", "bool") { a -> DateCalc.isValidDate(argS(a, 0)) }
        r.add("dates.wareki.era_of", "date", "string") { a -> DateCalc.eraOf(argD(a, 0)) }
        r.add("dates.wareki.era_year", "date", "int") { a -> DateCalc.eraYear(argD(a, 0)) }
        r.add("dates.wareki.eras", "", "table") { _ -> DateCalc.eras() }
        r.add("dates.wareki.to_seireki", "string int", "int") { a -> DateCalc.toSeireki(argS(a, 0), argI(a, 1)) }
        r.add("dates.wareki.year_from_code", "string enum", "int") { a -> DateCalc.yearFromCode(argS(a, 0), argI(a, 1)) }
        r.add("dates.wareki.from_code", "string enum", "date") { a -> DateCalc.fromCode(argS(a, 0), argI(a, 1)) }
        r.add("dates.wareki.to_code", "date enum", "string") { a -> DateCalc.toCode(argD(a, 0), argI(a, 1)) }
        r.add("dates.wareki.code_to_ymd", "string enum", "string") { a -> DateCalc.codeToYmd(argS(a, 0), argI(a, 1)) }
        r.add("dates.wareki.ymd_to_code", "string enum", "string") { a -> DateCalc.ymdToCode(argS(a, 0), argI(a, 1)) }
        r.add("dates.wareki.format_with_rule", "date enum enum", "string") { a -> DateCalc.formatWithRule(argD(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("dates.calc.eto_of_year", "int", "string") { a -> DateCalc.etoOfYear(argI(a, 0)) }
        r.add("dates.calc.eto_of_day", "date", "string") { a -> DateCalc.etoOfDay(argD(a, 0)) }
        r.add("dates.ages.school_grade", "date date", "int") { a -> DateCalc.schoolGrade(argD(a, 0), argD(a, 1)) }
    }
}
