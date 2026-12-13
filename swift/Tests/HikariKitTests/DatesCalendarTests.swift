import XCTest
@testable import HikariKit

private func D(_ s: String) throws -> CalendarDate { try extDateArg(s) }
private func I(_ s: String) -> Int { extInt(s) }
private func cd(_ y: Int, _ m: Int, _ d: Int) -> CalendarDate { CalendarDate.of(y, m, d) }

private let tables = ["dates_ext_calendar_def.tsv", "dates_ext_calendar_move.tsv", "dates_ext_calendar_count.tsv",
                      "dates_ext_holidays.tsv", "dates_ext_hours.tsv"]

private let fns: [String: ([String]) throws -> String] = [
    "dates.calendar.normalize": { a in try CompanyCalendar.normalize(a[0]) },
    "dates.calendar.is_business_day": { a in extWire(try CompanyCalendar.isBusinessDay(try D(a[0]), a[1])) },
    "dates.calendar.closed_reason": { a in extWire(try CompanyCalendar.closedReason(try D(a[0]), a[1])) },
    "dates.calendar.next_business_day": { a in try CompanyCalendar.nextBusinessDay(try D(a[0]), a[1]).description },
    "dates.calendar.prev_business_day": { a in try CompanyCalendar.prevBusinessDay(try D(a[0]), a[1]).description },
    "dates.calendar.add_business_days": { a in try CompanyCalendar.addBusinessDays(try D(a[0]), I(a[1]), a[2]).description },
    "dates.calendar.adjust": { a in try CompanyCalendar.adjust(try D(a[0]), I(a[1]), a[2]).description },
    "dates.calendar.count_business_days": { a in String(try CompanyCalendar.countBusinessDays(try D(a[0]), try D(a[1]), a[2])) },
    "dates.calendar.list_business_days": { a in extWire(try CompanyCalendar.listBusinessDays(try D(a[0]), try D(a[1]), a[2])) },
    "dates.calendar.list_closed_days": { a in extWire(try CompanyCalendar.listClosedDays(try D(a[0]), try D(a[1]), a[2])) },
    "dates.calendar.business_days_in_month": { a in String(try CompanyCalendar.businessDaysInMonth(year: I(a[0]), month: I(a[1]), a[2])) },
    "dates.calendar.nth_business_day": { a in try CompanyCalendar.nthBusinessDay(year: I(a[0]), month: I(a[1]), n: I(a[2]), a[3]).description },
    "dates.calendar.last_business_day": { a in try CompanyCalendar.lastBusinessDay(year: I(a[0]), month: I(a[1]), a[2]).description },
    "dates.calendar.add_business_minutes": { a in try CompanyCalendar.addBusinessMinutes(a[0], I(a[1]), a[2], a[3]) },
    "dates.calendar.business_minutes_between": { a in String(try CompanyCalendar.businessMinutesBetween(a[0], a[1], a[2], a[3])) },
    "dates.holidays.list_year": { a in extWire(try HolidayList.listYear(I(a[0]))) },
    "dates.holidays.list_range": { a in extWire(try HolidayList.listRange(try D(a[0]), try D(a[1]))) },
    "dates.holidays.next_holiday": { a in extWire([try HolidayList.nextHoliday(try D(a[0]))]) },
]

final class DatesCalendarTests: XCTestCase {

    func test全関数の正解表() throws {
        XCTAssertEqual(18, fns.count)
        let n = try extCheckFunctions(tables, fns)
        XCTAssertTrue(n > 1500, "照合した行が少なすぎます: \(n)")
    }

    func test定義の誤りは場所つき() {
        do {
            _ = try CompanyCalendar.normalize("base=std;yearly=12-29..01-03,13-01")
            XCTFail("通ってしまった")
        } catch let e as HikariKitCalendarError {
            XCTAssertEqual(e.kind, .invalid)
            XCTAssertEqual(e.location, "yearly:2")
        } catch {
            XCTFail("\(error)")
        }
        do {
            _ = try CompanyCalendar.normalize("foo=1")
            XCTFail("通ってしまった")
        } catch let e as HikariKitCalendarError {
            XCTAssertEqual(e.location, "foo")
        } catch {
            XCTFail("\(error)")
        }
        do {
            _ = try CompanyCalendar.adjust(cd(2026, 1, 1), 9, "base=std")
            XCTFail("通ってしまった")
        } catch let e as HikariKitCalendarError {
            XCTAssertNil(e.location)       // 場所が無いときは nil（空文字と区別する）
        } catch {
            XCTFail("\(error)")
        }
    }

    func test日付型で受け渡す() throws {
        XCTAssertEqual(try CompanyCalendar.addBusinessDays(cd(2026, 12, 25), 3, "base=std"), cd(2026, 12, 30))
        XCTAssertNil(try CompanyCalendar.closedReason(cd(2026, 12, 10), "base=std"))
        XCTAssertEqual(try CompanyCalendar.closedReason(cd(2026, 12, 12), "base=std"), "土曜")
        XCTAssertEqual(try HolidayList.nextHoliday(cd(2026, 12, 9)), ["2027-01-01", "元日"])
    }

    func test全部休みの定義は3700日で見つからない() {
        XCTAssertThrowsError(try CompanyCalendar.nextBusinessDay(cd(2026, 1, 1), "weekly=mon,tue,wed,thu,fri,sat,sun"))
    }
}
