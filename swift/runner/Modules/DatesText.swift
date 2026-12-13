#if HAS_DATESTEXT
import HikariKit

func datesTextFunctions() -> [String: Entry] {
    func d(_ a: Args, _ i: Int) throws -> CalendarDate { try toCalendarDate(try a.date(i)) }

    return [
        "dates.text.parse_date": entry("string", "date") { a in fromCalendarDate(try DateText.parseDate(try a.string(0))) },
        "dates.text.format_date": entry("date string", "string") { a in .string(try DateText.formatDate(try d(a, 0), try a.string(1))) },
        "dates.text.format_range": entry("date date enum", "string") { a in
            .string(try DateText.formatRange(try d(a, 0), try d(a, 1), style: try a.int(2)))
        },
        "dates.text.parse_year_month": entry("string", "string") { a in .string(try DateText.parseYearMonth(try a.string(0))) },
        "dates.text.format_year_month": entry("string enum", "string") { a in
            .string(try DateText.formatYearMonth(try a.string(0), style: try a.int(1)))
        },
    ]
}
#endif
