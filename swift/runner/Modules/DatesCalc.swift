#if HAS_DATESCALC
import HikariKit

func datesCalcFunctions() -> [String: Entry] {
    func d(_ a: Args, _ i: Int) throws -> CalendarDate { try toCalendarDate(try a.date(i)) }
    func dv(_ x: CalendarDate) -> RValue { fromCalendarDate(x) }

    return [
        "dates.calc.weekday": entry("date enum", "int") { a in .int(try DateCalc.weekday(try d(a, 0), style: try a.int(1))) },
        "dates.calc.weekday_name": entry("date enum", "string") { a in .string(try DateCalc.weekdayName(try d(a, 0), style: try a.int(1))) },
        "dates.calc.is_weekend": entry("date", "bool") { a in .bool(try DateCalc.isWeekend(try d(a, 0))) },
        "dates.calc.next_weekday": entry("date enum bool", "date") { a in
            dv(try DateCalc.nextWeekday(try d(a, 0), try a.int(1), include: try a.bool(2)))
        },
        "dates.calc.prev_weekday": entry("date enum bool", "date") { a in
            dv(try DateCalc.prevWeekday(try d(a, 0), try a.int(1), include: try a.bool(2)))
        },
        "dates.calc.nth_weekday": entry("int int int enum", "date") { a in
            dv(try DateCalc.nthWeekday(year: try a.int(0), month: try a.int(1), n: try a.int(2), weekday: try a.int(3)))
        },
        "dates.calc.add_days": entry("date int", "date") { a in dv(try DateCalc.addDays(try d(a, 0), try a.int(1))) },
        "dates.calc.add_weeks": entry("date int", "date") { a in dv(try DateCalc.addWeeks(try d(a, 0), try a.int(1))) },
        "dates.calc.add_months": entry("date int enum", "date") { a in
            dv(try DateCalc.addMonths(try d(a, 0), try a.int(1), endMode: try a.int(2)))
        },
        "dates.calc.add_years": entry("date int enum", "date") { a in
            dv(try DateCalc.addYears(try d(a, 0), try a.int(1), leapMode: try a.int(2)))
        },
        "dates.calc.add_ymd": entry("date int int int enum", "date") { a in
            dv(try DateCalc.addYmd(try d(a, 0), years: try a.int(1), months: try a.int(2), days: try a.int(3), endMode: try a.int(4)))
        },
        "dates.calc.diff_days": entry("date date", "int") { a in .int(try DateCalc.diffDays(try d(a, 0), try d(a, 1))) },
        "dates.calc.diff_weeks": entry("date date", "int") { a in .int(try DateCalc.diffWeeks(try d(a, 0), try d(a, 1))) },
        "dates.calc.diff_months": entry("date date", "int") { a in .int(try DateCalc.diffMonths(try d(a, 0), try d(a, 1))) },
        "dates.calc.diff_years": entry("date date", "int") { a in .int(try DateCalc.diffYears(try d(a, 0), try d(a, 1))) },
        "dates.calc.diff_ymd": entry("date date", "list:int") { a in
            .list(try DateCalc.diffYmd(try d(a, 0), try d(a, 1)).map { .int($0) })
        },
        "dates.calc.first_of_month": entry("date", "date") { a in dv(try DateCalc.firstOfMonth(try d(a, 0))) },
        "dates.calc.end_of_month": entry("date", "date") { a in dv(try DateCalc.endOfMonth(try d(a, 0))) },
        "dates.calc.days_in_month": entry("int int", "int") { a in .int(try DateCalc.daysInMonth(year: try a.int(0), month: try a.int(1))) },
        "dates.calc.is_leap_year": entry("int", "bool") { a in .bool(try DateCalc.isLeapYear(try a.int(0))) },
        "dates.calc.day_of_year": entry("date", "int") { a in .int(try DateCalc.dayOfYear(try d(a, 0))) },
        "dates.calc.add_year_month": entry("string int", "string") { a in .string(try DateCalc.addYearMonth(try a.string(0), try a.int(1))) },
        "dates.calc.diff_year_month": entry("string string", "int") { a in .int(try DateCalc.diffYearMonth(try a.string(0), try a.string(1))) },
        "dates.calc.list_year_months": entry("string string", "list:string") { a in
            .list(try DateCalc.listYearMonths(try a.string(0), try a.string(1)).map { .string($0) })
        },
        "dates.calc.week_start": entry("date enum", "date") { a in dv(try DateCalc.weekStart(try d(a, 0), start: try a.int(1))) },
        "dates.calc.week_end": entry("date enum", "date") { a in dv(try DateCalc.weekEnd(try d(a, 0), start: try a.int(1))) },
        "dates.calc.iso_week": entry("date", "int") { a in .int(try DateCalc.isoWeek(try d(a, 0))) },
        "dates.calc.iso_week_year": entry("date", "int") { a in .int(try DateCalc.isoWeekYear(try d(a, 0))) },
        "dates.calc.week_of_month": entry("date enum", "int") { a in .int(try DateCalc.weekOfMonth(try d(a, 0), start: try a.int(1))) },
        "dates.calc.fiscal_year": entry("date int", "int") { a in .int(try DateCalc.fiscalYear(try d(a, 0), startMonth: try a.int(1))) },
        "dates.calc.fiscal_year_start": entry("int int", "date") { a in dv(try DateCalc.fiscalYearStart(try a.int(0), startMonth: try a.int(1))) },
        "dates.calc.fiscal_year_end": entry("int int", "date") { a in dv(try DateCalc.fiscalYearEnd(try a.int(0), startMonth: try a.int(1))) },
        "dates.calc.fiscal_quarter": entry("date int", "int") { a in .int(try DateCalc.fiscalQuarter(try d(a, 0), startMonth: try a.int(1))) },
        "dates.calc.quarter_start": entry("date int", "date") { a in dv(try DateCalc.quarterStart(try d(a, 0), startMonth: try a.int(1))) },
        "dates.calc.quarter_end": entry("date int", "date") { a in dv(try DateCalc.quarterEnd(try d(a, 0), startMonth: try a.int(1))) },
        "dates.calc.fiscal_half": entry("date int", "int") { a in .int(try DateCalc.fiscalHalf(try d(a, 0), startMonth: try a.int(1))) },
        "dates.calc.overlaps": entry("date date date date", "bool") { a in
            .bool(try DateCalc.overlaps(try d(a, 0), try d(a, 1), try d(a, 2), try d(a, 3)))
        },
        "dates.calc.overlap_days": entry("date date date date", "int") { a in
            .int(try DateCalc.overlapDays(try d(a, 0), try d(a, 1), try d(a, 2), try d(a, 3)))
        },
        "dates.calc.list_days": entry("date date int", "list:date") { a in
            .list(try DateCalc.listDays(try d(a, 0), try d(a, 1), weekdays: try a.int(2)).map { dv($0) })
        },
        "dates.calc.is_valid_date": entry("string", "bool") { a in .bool(DateCalc.isValidDate(try a.string(0))) },
        "dates.wareki.era_of": entry("date", "string") { a in .string(try DateCalc.eraOf(try d(a, 0))) },
        "dates.wareki.era_year": entry("date", "int") { a in .int(try DateCalc.eraYear(try d(a, 0))) },
        "dates.wareki.eras": entry("", "table") { _ in .table(DateCalc.eras()) },
        "dates.wareki.to_seireki": entry("string int", "int") { a in .int(try DateCalc.toSeireki(try a.string(0), try a.int(1))) },
        "dates.wareki.year_from_code": entry("string enum", "int") { a in .int(try DateCalc.yearFromCode(try a.string(0), rule: try a.int(1))) },
        "dates.wareki.from_code": entry("string enum", "date") { a in dv(try DateCalc.fromCode(try a.string(0), rule: try a.int(1))) },
        "dates.wareki.to_code": entry("date enum", "string") { a in .string(try DateCalc.toCode(try d(a, 0), rule: try a.int(1))) },
        "dates.wareki.code_to_ymd": entry("string enum", "string") { a in .string(try DateCalc.codeToYmd(try a.string(0), rule: try a.int(1))) },
        "dates.wareki.ymd_to_code": entry("string enum", "string") { a in .string(try DateCalc.ymdToCode(try a.string(0), rule: try a.int(1))) },
        "dates.wareki.format_with_rule": entry("date enum enum", "string") { a in
            .string(try DateCalc.formatWithRule(try d(a, 0), style: try a.int(1), rule: try a.int(2)))
        },
        "dates.calc.eto_of_year": entry("int", "string") { a in .string(try DateCalc.etoOfYear(try a.int(0))) },
        "dates.calc.eto_of_day": entry("date", "string") { a in .string(try DateCalc.etoOfDay(try d(a, 0))) },
        "dates.ages.school_grade": entry("date date", "int") { a in
            .int(try DateCalc.schoolGrade(birth: try d(a, 0), on: try d(a, 1)))
        },
    ]
}
#endif
