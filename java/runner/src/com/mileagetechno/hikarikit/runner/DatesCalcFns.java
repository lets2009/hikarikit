package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.d;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.datescalc.DateCalc;

/** dates_calc モジュール（hikarikit.datescalc）の関数。 */
public final class DatesCalcFns {
    private DatesCalcFns() {
    }

    public static void register(Reg r) {
        r.add("dates.calc.weekday", "date enum", "int", a -> DateCalc.weekday(d(a, 0), i(a, 1)));
        r.add("dates.calc.weekday_name", "date enum", "string", a -> DateCalc.weekdayName(d(a, 0), i(a, 1)));
        r.add("dates.calc.is_weekend", "date", "bool", a -> DateCalc.isWeekend(d(a, 0)));
        r.add("dates.calc.next_weekday", "date enum bool", "date", a -> DateCalc.nextWeekday(d(a, 0), i(a, 1), b(a, 2)));
        r.add("dates.calc.prev_weekday", "date enum bool", "date", a -> DateCalc.prevWeekday(d(a, 0), i(a, 1), b(a, 2)));
        r.add("dates.calc.nth_weekday", "int int int enum", "date",
                a -> DateCalc.nthWeekday(i(a, 0), i(a, 1), i(a, 2), i(a, 3)));
        r.add("dates.calc.add_days", "date int", "date", a -> DateCalc.addDays(d(a, 0), i(a, 1)));
        r.add("dates.calc.add_weeks", "date int", "date", a -> DateCalc.addWeeks(d(a, 0), i(a, 1)));
        r.add("dates.calc.add_months", "date int enum", "date", a -> DateCalc.addMonths(d(a, 0), i(a, 1), i(a, 2)));
        r.add("dates.calc.add_years", "date int enum", "date", a -> DateCalc.addYears(d(a, 0), i(a, 1), i(a, 2)));
        r.add("dates.calc.add_ymd", "date int int int enum", "date",
                a -> DateCalc.addYmd(d(a, 0), i(a, 1), i(a, 2), i(a, 3), i(a, 4)));
        r.add("dates.calc.diff_days", "date date", "int", a -> DateCalc.diffDays(d(a, 0), d(a, 1)));
        r.add("dates.calc.diff_weeks", "date date", "int", a -> DateCalc.diffWeeks(d(a, 0), d(a, 1)));
        r.add("dates.calc.diff_months", "date date", "int", a -> DateCalc.diffMonths(d(a, 0), d(a, 1)));
        r.add("dates.calc.diff_years", "date date", "int", a -> DateCalc.diffYears(d(a, 0), d(a, 1)));
        r.add("dates.calc.diff_ymd", "date date", "list:int", a -> DateCalc.diffYmd(d(a, 0), d(a, 1)));
        r.add("dates.calc.first_of_month", "date", "date", a -> DateCalc.firstOfMonth(d(a, 0)));
        r.add("dates.calc.end_of_month", "date", "date", a -> DateCalc.endOfMonth(d(a, 0)));
        r.add("dates.calc.days_in_month", "int int", "int", a -> DateCalc.daysInMonth(i(a, 0), i(a, 1)));
        r.add("dates.calc.is_leap_year", "int", "bool", a -> DateCalc.isLeapYear(i(a, 0)));
        r.add("dates.calc.day_of_year", "date", "int", a -> DateCalc.dayOfYear(d(a, 0)));
        r.add("dates.calc.add_year_month", "string int", "string", a -> DateCalc.addYearMonth(s(a, 0), i(a, 1)));
        r.add("dates.calc.diff_year_month", "string string", "int", a -> DateCalc.diffYearMonth(s(a, 0), s(a, 1)));
        r.add("dates.calc.list_year_months", "string string", "list:string",
                a -> DateCalc.listYearMonths(s(a, 0), s(a, 1)));
        r.add("dates.calc.week_start", "date enum", "date", a -> DateCalc.weekStart(d(a, 0), i(a, 1)));
        r.add("dates.calc.week_end", "date enum", "date", a -> DateCalc.weekEnd(d(a, 0), i(a, 1)));
        r.add("dates.calc.iso_week", "date", "int", a -> DateCalc.isoWeek(d(a, 0)));
        r.add("dates.calc.iso_week_year", "date", "int", a -> DateCalc.isoWeekYear(d(a, 0)));
        r.add("dates.calc.week_of_month", "date enum", "int", a -> DateCalc.weekOfMonth(d(a, 0), i(a, 1)));
        r.add("dates.calc.fiscal_year", "date int", "int", a -> DateCalc.fiscalYear(d(a, 0), i(a, 1)));
        r.add("dates.calc.fiscal_year_start", "int int", "date", a -> DateCalc.fiscalYearStart(i(a, 0), i(a, 1)));
        r.add("dates.calc.fiscal_year_end", "int int", "date", a -> DateCalc.fiscalYearEnd(i(a, 0), i(a, 1)));
        r.add("dates.calc.fiscal_quarter", "date int", "int", a -> DateCalc.fiscalQuarter(d(a, 0), i(a, 1)));
        r.add("dates.calc.quarter_start", "date int", "date", a -> DateCalc.quarterStart(d(a, 0), i(a, 1)));
        r.add("dates.calc.quarter_end", "date int", "date", a -> DateCalc.quarterEnd(d(a, 0), i(a, 1)));
        r.add("dates.calc.fiscal_half", "date int", "int", a -> DateCalc.fiscalHalf(d(a, 0), i(a, 1)));
        r.add("dates.calc.overlaps", "date date date date", "bool",
                a -> DateCalc.overlaps(d(a, 0), d(a, 1), d(a, 2), d(a, 3)));
        r.add("dates.calc.overlap_days", "date date date date", "int",
                a -> DateCalc.overlapDays(d(a, 0), d(a, 1), d(a, 2), d(a, 3)));
        r.add("dates.calc.list_days", "date date int", "list:date", a -> DateCalc.listDays(d(a, 0), d(a, 1), i(a, 2)));
        r.add("dates.calc.is_valid_date", "string", "bool", a -> DateCalc.isValidDate(s(a, 0)));
        r.add("dates.wareki.era_of", "date", "string", a -> DateCalc.eraOf(d(a, 0)));
        r.add("dates.wareki.era_year", "date", "int", a -> DateCalc.eraYear(d(a, 0)));
        r.add("dates.wareki.eras", "", "table", a -> DateCalc.eras());
        r.add("dates.wareki.to_seireki", "string int", "int", a -> DateCalc.toSeireki(s(a, 0), i(a, 1)));
        r.add("dates.wareki.year_from_code", "string enum", "int", a -> DateCalc.yearFromCode(s(a, 0), i(a, 1)));
        r.add("dates.wareki.from_code", "string enum", "date", a -> DateCalc.fromCode(s(a, 0), i(a, 1)));
        r.add("dates.wareki.to_code", "date enum", "string", a -> DateCalc.toCode(d(a, 0), i(a, 1)));
        r.add("dates.wareki.code_to_ymd", "string enum", "string", a -> DateCalc.codeToYmd(s(a, 0), i(a, 1)));
        r.add("dates.wareki.ymd_to_code", "string enum", "string", a -> DateCalc.ymdToCode(s(a, 0), i(a, 1)));
        r.add("dates.wareki.format_with_rule", "date enum enum", "string", a -> DateCalc.formatWithRule(d(a, 0), i(a, 1), i(a, 2)));
        r.add("dates.calc.eto_of_year", "int", "string", a -> DateCalc.etoOfYear(i(a, 0)));
        r.add("dates.calc.eto_of_day", "date", "string", a -> DateCalc.etoOfDay(d(a, 0)));
        r.add("dates.ages.school_grade", "date date", "int", a -> DateCalc.schoolGrade(d(a, 0), d(a, 1)));
    }
}
