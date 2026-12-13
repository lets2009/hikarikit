#if HAS_DATESCALENDAR
import HikariKit

/// 会社のカレンダーの定義の誤り → `!INVALID@場所`（場所が無ければ `!INVALID`）
func datesCalendarErrorCode(_ e: Error) -> (String, String)? {
    if let x = e as? HikariKitCalendarError {
        return ("!" + x.kind.rawValue + (x.location.map { "@" + $0 } ?? ""), x.message)
    }
    return nil
}

func datesCalendarFunctions() -> [String: Entry] {
    func d(_ a: Args, _ i: Int) throws -> CalendarDate { try toCalendarDate(try a.date(i)) }
    func dv(_ x: CalendarDate) -> RValue { fromCalendarDate(x) }

    return [
        "dates.calendar.normalize": entry("string", "string") { a in .string(try CompanyCalendar.normalize(try a.string(0))) },
        "dates.calendar.is_business_day": entry("date string", "bool") { a in
            .bool(try CompanyCalendar.isBusinessDay(try d(a, 0), try a.string(1)))
        },
        "dates.calendar.closed_reason": entry("date string", "string") { a in
            if let r = try CompanyCalendar.closedReason(try d(a, 0), try a.string(1)) { return .string(r) }
            return .null
        },
        "dates.calendar.next_business_day": entry("date string", "date") { a in
            dv(try CompanyCalendar.nextBusinessDay(try d(a, 0), try a.string(1)))
        },
        "dates.calendar.prev_business_day": entry("date string", "date") { a in
            dv(try CompanyCalendar.prevBusinessDay(try d(a, 0), try a.string(1)))
        },
        "dates.calendar.add_business_days": entry("date int string", "date") { a in
            dv(try CompanyCalendar.addBusinessDays(try d(a, 0), try a.int(1), try a.string(2)))
        },
        "dates.calendar.adjust": entry("date enum string", "date") { a in
            dv(try CompanyCalendar.adjust(try d(a, 0), try a.int(1), try a.string(2)))
        },
        "dates.calendar.count_business_days": entry("date date string", "int") { a in
            .int(try CompanyCalendar.countBusinessDays(try d(a, 0), try d(a, 1), try a.string(2)))
        },
        "dates.calendar.list_business_days": entry("date date string", "list:date") { a in
            .list(try CompanyCalendar.listBusinessDays(try d(a, 0), try d(a, 1), try a.string(2)).map { dv($0) })
        },
        "dates.calendar.list_closed_days": entry("date date string", "table") { a in
            .table(try CompanyCalendar.listClosedDays(try d(a, 0), try d(a, 1), try a.string(2)))
        },
        "dates.calendar.business_days_in_month": entry("int int string", "int") { a in
            .int(try CompanyCalendar.businessDaysInMonth(year: try a.int(0), month: try a.int(1), try a.string(2)))
        },
        "dates.calendar.nth_business_day": entry("int int int string", "date") { a in
            dv(try CompanyCalendar.nthBusinessDay(year: try a.int(0), month: try a.int(1), n: try a.int(2), try a.string(3)))
        },
        "dates.calendar.last_business_day": entry("int int string", "date") { a in
            dv(try CompanyCalendar.lastBusinessDay(year: try a.int(0), month: try a.int(1), try a.string(2)))
        },
        "dates.calendar.add_business_minutes": entry("string int string string", "string") { a in
            .string(try CompanyCalendar.addBusinessMinutes(try a.string(0), try a.int(1), try a.string(2), try a.string(3)))
        },
        "dates.calendar.business_minutes_between": entry("string string string string", "int") { a in
            .int(try CompanyCalendar.businessMinutesBetween(try a.string(0), try a.string(1), try a.string(2), try a.string(3)))
        },
        "dates.holidays.list_year": entry("int", "table") { a in .table(try HolidayList.listYear(try a.int(0))) },
        "dates.holidays.list_range": entry("date date", "table") { a in .table(try HolidayList.listRange(try d(a, 0), try d(a, 1))) },
        "dates.holidays.next_holiday": entry("date", "table") { a in .table([try HolidayList.nextHoliday(try d(a, 0))]) },
    ]
}
#endif
