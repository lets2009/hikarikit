import XCTest
@testable import HikariKit

private func d(_ s: String) -> CalendarDate { try! CalendarDate(iso: s) }

private func extra(_ s: String) -> [CalendarDate] {
    s.isEmpty ? [] : s.split(separator: ";").map { d(String($0)) }
}

private func calendar(_ flags: String, _ ex: String) -> BusinessCalendar {
    BusinessCalendar(flags: Int(flags)!).withClosedDays(extra(ex))
}

private func kindName(_ e: Error) -> String {
    (e as? HikariKitDateError)?.kind.rawValue ?? "\(e)"
}

/// 答えの文字。日付のエラーは種類の名前（RANGE・INVALID）にする（正解表に境目のエラーの行がある）
private func ev(_ f: () throws -> String) -> String {
    do { return try f() } catch { return kindName(error) }
}

private func check(_ ng: inout [String], _ expect: String, _ got: String, _ label: String) {
    if expect != got { ng.append("\(label) 期待=\(expect) 結果=\(got)") }
}

final class DatesTests: XCTestCase {

    func test日付型() throws {
        XCTAssertEqual(CalendarDate.of(1970, 1, 1).epochDay, 0)
        XCTAssertEqual(CalendarDate.of(2026, 12, 9).weekday, .wednesday)
        XCTAssertEqual(CalendarDate.of(2024, 2, 28).plusDays(2), CalendarDate.of(2024, 3, 1))
        XCTAssertTrue(CalendarDate.of(2026, 1, 31) < CalendarDate.of(2026, 2, 1))
        XCTAssertEqual(CalendarDate.of(2026, 1, 5).description, "2026-01-05")
        XCTAssertThrowsError(try CalendarDate(year: 2026, month: 2, day: 29))
        // 通し日数の往復（広い範囲）
        var e = CalendarDate.of(1, 1, 1).epochDay
        let end = CalendarDate.of(2200, 1, 1).epochDay
        while e < end {
            XCTAssertEqual(CalendarDate(epochDay: e).epochDay, e)
            e += 97
        }
    }

    func test祝日は内閣府の表と全日一致する() throws {
        var expect: [CalendarDate: String] = [:]
        var maxYear = 0
        for r in try Vectors.csv("holidays.csv") {
            let dt = d(r[0])
            expect[dt] = r[1]
            maxYear = max(maxYear, dt.year)
        }
        var ng: [String] = []
        var days = 0
        var cur = CalendarDate.of(Holidays.minYear, 1, 1)
        while cur.year <= maxYear {
            let e = expect[cur]
            let g = try Holidays.nameOf(cur)
            if e != g { ng.append("\(cur) 期待=\(e ?? "nil") 結果=\(g ?? "nil")") }
            if try Holidays.isHoliday(cur) != (e != nil) { ng.append("\(cur) isHoliday") }
            days += 1
            cur = cur.plusDays(1)
        }
        XCTAssertTrue(ng.isEmpty, ng.prefix(20).joined(separator: "\n"))
        XCTAssertTrue(days > 26000)
    }

    func test祝日の範囲外はRANGE() {
        XCTAssertThrowsError(try Holidays.nameOf(CalendarDate.of(1954, 12, 31))) {
            XCTAssertEqual(($0 as? HikariKitDateError)?.kind, .range)
        }
        XCTAssertThrowsError(try Holidays.isHoliday(CalendarDate.of(2100, 1, 1)))
    }

    func test公表前の年は予測として妥当な数() throws {
        for y in 2028...Holidays.maxYear {
            var cnt = 0
            var cur = CalendarDate.of(y, 1, 1)
            while cur.year == y {
                if try Holidays.isHoliday(cur) { cnt += 1 }
                cur = cur.plusDays(1)
            }
            XCTAssertTrue(cnt >= 16 && cnt <= 22, "\(y) 年 \(cnt)")
        }
        XCTAssertEqual(try Holidays.nameOf(CalendarDate.of(2028, 1, 10)), "成人の日")
        XCTAssertEqual(try Holidays.nameOf(CalendarDate.of(2032, 9, 21)), "休日")
    }

    func test和暦の書式() throws {
        var ng: [String] = []
        for r in try Vectors.csv("wareki.csv") {
            let dt = d(r[0])
            for st in Wareki.Style.allCases {
                let expect = r[1 + st.rawValue]
                var got: String
                do { got = try Wareki.format(dt, style: st) } catch { got = kindName(error) }
                check(&ng, expect, got, "\(r[0]) \(st)")
            }
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test和暦の読み取り() throws {
        var ng: [String] = []
        for r in try Vectors.csv("wareki_parse.csv") {
            var got: String
            do { got = try Wareki.parse(r[0]).description } catch { got = kindName(error) }
            check(&ng, r[1], got, "[\(r[0])]")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test元号と年() throws {
        XCTAssertEqual(try Wareki.eraOf(CalendarDate.of(2019, 5, 1)), .reiwa)
        XCTAssertEqual(try Wareki.eraYear(CalendarDate.of(2019, 5, 1)), 1)
        XCTAssertEqual(try Wareki.toDate(era: .showa, eraYear: 64, month: 1, day: 7), CalendarDate.of(1989, 1, 7))
        XCTAssertThrowsError(try Wareki.toDate(era: .showa, eraYear: 64, month: 1, day: 8)) {
            XCTAssertEqual(($0 as? HikariKitDateError)?.kind, .invalid)
        }
        XCTAssertEqual(try Wareki.format(CalendarDate.of(2026, 12, 8)), "令和8年12月8日")
        XCTAssertEqual(Era.reiwa.code, 5)
    }

    func test営業日の判定() throws {
        var ng: [String] = []
        for r in try Vectors.csv("bd_is.csv") {
            let got = ev { try calendar(r[1], r[2]).isBusinessDay(d(r[0])) ? "1" : "0" }
            check(&ng, r[3], got, "is \(r[0]) flags=\(r[1])")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func testN営業日後() throws {
        var ng: [String] = []
        for r in try Vectors.csv("bd_add.csv") {
            let got = ev { try calendar(r[2], r[3]).addBusinessDays(d(r[0]), Int(r[1])!).description }
            check(&ng, r[4], got, "add \(r[0]) n=\(r[1]) flags=\(r[2])")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test寄せ() throws {
        var ng: [String] = []
        for r in try Vectors.csv("bd_adjust.csv") {
            let got = ev { try calendar(r[2], r[3]).adjust(d(r[0]), Adjust(code: Int(r[1])!)).description }
            check(&ng, r[4], got, "adjust \(r[0]) mode=\(r[1])")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test営業日数() throws {
        var ng: [String] = []
        for r in try Vectors.csv("bd_count.csv") {
            let got = ev { String(try calendar(r[2], r[3]).countBusinessDays(from: d(r[0]), to: d(r[1]))) }
            check(&ng, r[4], got, "count \(r[0])〜\(r[1])")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test締め日と支払日() throws {
        var ng: [String] = []
        for r in try Vectors.csv("payment.csv") {
            let got = ev {
                try calendar(r[5], r[6]).paymentDate(
                    d(r[0]), closingDay: Int(r[1])!, monthsAfter: Int(r[2])!, payDay: Int(r[3])!,
                    mode: Adjust(code: Int(r[4])!)).description
            }
            check(&ng, r[7], got, "payment \(r.joined(separator: ","))")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
    }

    func test月のN番目の営業日() throws {
        var ng: [String] = []
        for r in try Vectors.csv("bd_nth.csv") {
            var got: String
            do {
                got = try calendar(r[3], r[4]).nthBusinessDayOfMonth(
                    year: Int(r[0])!, month: Int(r[1])!, n: Int(r[2])!).description
            } catch { got = kindName(error) }
            check(&ng, r[5], got, "nth \(r[0])-\(r[1]) n=\(r[2]) flags=\(r[3])")
        }
        XCTAssertTrue(ng.isEmpty, ng.joined(separator: "\n"))
        XCTAssertEqual(try BusinessCalendar.government.lastBusinessDayOfMonth(year: 2026, month: 12), CalendarDate.of(2026, 12, 28))
        XCTAssertEqual(try BusinessCalendar.government.firstBusinessDayOfMonth(year: 2027, month: 1), CalendarDate.of(2027, 1, 4))
    }

    func test営業日のエラー() throws {
        XCTAssertThrowsError(try BusinessCalendar.standard.isBusinessDay(CalendarDate.of(2100, 1, 4))) {
            XCTAssertEqual(($0 as? HikariKitDateError)?.kind, .range)
        }
        XCTAssertTrue(try BusinessCalendar(flags: 0).isBusinessDay(CalendarDate.of(2100, 1, 4)))
        XCTAssertThrowsError(try BusinessCalendar.standard.addBusinessDays(CalendarDate.of(2099, 12, 30), 5))
        XCTAssertThrowsError(try Adjust(code: 9))
        XCTAssertThrowsError(try BusinessCalendar.standard.paymentDate(
            CalendarDate.of(2026, 1, 1), closingDay: -1, monthsAfter: 1, payDay: 0, mode: .none))
        // 毎日休み → 無限ループせず INVALID
        var all: [CalendarDate] = []
        var cur = CalendarDate.of(2026, 1, 1)
        while cur.year == 2026 {
            all.append(cur)
            cur = cur.plusDays(1)
        }
        all.append(CalendarDate.of(2027, 1, 1))
        XCTAssertThrowsError(try BusinessCalendar(flags: 0).withClosedDays(all)
            .addBusinessDays(CalendarDate.of(2025, 12, 31), 1)) {
            XCTAssertEqual(($0 as? HikariKitDateError)?.kind, .invalid)
        }
    }

    func test満年齢() throws {
        for r in try Vectors.csv("age.csv") {
            XCTAssertEqual(try Ages.age(birth: d(r[0]), on: d(r[1])), Int(r[2])!, "\(r[0]) \(r[1])")
        }
        XCTAssertThrowsError(try Ages.age(birth: CalendarDate.of(2026, 12, 9), on: CalendarDate.of(2026, 12, 8)))
    }

    func test入学年() throws {
        for r in try Vectors.csv("school_entry.csv") {
            XCTAssertEqual(Ages.schoolEntryYear(birth: d(r[0])), Int(r[1])!, r[0])
        }
    }
}
