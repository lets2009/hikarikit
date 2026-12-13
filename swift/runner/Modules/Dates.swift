#if HAS_DATES
import HikariKit

/// 実行役の日付 → JP Hikari Kit の日付
func toCalendarDate(_ d: RDate) throws -> CalendarDate {
    try CalendarDate(year: d.year, month: d.month, day: d.day)
}

/// JP Hikari Kit の日付 → 実行役の日付
func fromCalendarDate(_ d: CalendarDate) -> RValue {
    .date(RDate(year: d.year, month: d.month, day: d.day))
}

func toCalendarDates(_ ds: [RDate]) throws -> [CalendarDate] {
    try ds.map(toCalendarDate)
}

func datesErrorCode(_ e: Error) -> (String, String)? {
    if let x = e as? HikariKitDateError { return ("!" + x.kind.rawValue, x.message) }
    return nil
}

func datesFunctions() -> [String: Entry] {
    let styles: [(Int, Wareki.Style)] = Wareki.Style.allCases.map { ($0.rawValue, $0) }

    func cal(_ a: Args, _ flagsIndex: Int, _ closedIndex: Int) throws -> BusinessCalendar {
        BusinessCalendar(flags: try a.int(flagsIndex)).withClosedDays(try toCalendarDates(try a.dates(closedIndex)))
    }

    return [
        "dates.wareki.format": entry("date enum", "string") { a in
            .string(try Wareki.format(try toCalendarDate(try a.date(0)), style: try enumValue(styles, try a.int(1))))
        },
        "dates.wareki.parse": entry("string", "date") { a in fromCalendarDate(try Wareki.parse(try a.string(0))) },
        "dates.holidays.name_of": entry("date", "string") { a in
            if let n = try Holidays.nameOf(try toCalendarDate(try a.date(0))) { return .string(n) }
            return .null
        },
        "dates.holidays.is_holiday": entry("date", "bool") { a in
            .bool(try Holidays.isHoliday(try toCalendarDate(try a.date(0))))
        },
        "dates.business_calendar.is_business_day": entry("date int list:date", "bool") { a in
            .bool(try cal(a, 1, 2).isBusinessDay(try toCalendarDate(try a.date(0))))
        },
        "dates.business_calendar.add_business_days": entry("date int int list:date", "date") { a in
            fromCalendarDate(try cal(a, 2, 3).addBusinessDays(try toCalendarDate(try a.date(0)), try a.int(1)))
        },
        "dates.business_calendar.adjust": entry("date enum int list:date", "date") { a in
            fromCalendarDate(try cal(a, 2, 3).adjust(try toCalendarDate(try a.date(0)), try Adjust(code: try a.int(1))))
        },
        "dates.business_calendar.count_business_days": entry("date date int list:date", "int") { a in
            .int(try cal(a, 2, 3).countBusinessDays(from: try toCalendarDate(try a.date(0)), to: try toCalendarDate(try a.date(1))))
        },
        "dates.business_calendar.payment_date": entry("date int int int enum int list:date", "date") { a in
            fromCalendarDate(try cal(a, 5, 6).paymentDate(
                try toCalendarDate(try a.date(0)), closingDay: try a.int(1), monthsAfter: try a.int(2),
                payDay: try a.int(3), mode: try Adjust(code: try a.int(4))))
        },
        "dates.business_calendar.nth_business_day_of_month": entry("int int int int list:date", "date") { a in
            fromCalendarDate(try cal(a, 3, 4).nthBusinessDayOfMonth(year: try a.int(0), month: try a.int(1), n: try a.int(2)))
        },
        "dates.ages.age": entry("date date", "int") { a in
            .int(try Ages.age(birth: try toCalendarDate(try a.date(0)), on: try toCalendarDate(try a.date(1))))
        },
        "dates.ages.school_entry_year": entry("date", "int") { a in
            .int(Ages.schoolEntryYear(birth: try toCalendarDate(try a.date(0))))
        },
    ]
}
#endif
