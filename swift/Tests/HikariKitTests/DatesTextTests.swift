import XCTest
@testable import HikariKit

private func D(_ s: String) throws -> CalendarDate { try extDateArg(s) }
private func I(_ s: String) -> Int { extInt(s) }
private func cd(_ y: Int, _ m: Int, _ d: Int) -> CalendarDate { CalendarDate.of(y, m, d) }

private let tables = ["dates_ext_text_parse.tsv", "dates_ext_text_format.tsv"]

private let fns: [String: ([String]) throws -> String] = [
    "dates.text.parse_date": { a in try DateText.parseDate(a[0]).description },
    "dates.text.format_date": { a in try DateText.formatDate(try D(a[0]), a[1]) },
    "dates.text.format_range": { a in try DateText.formatRange(try D(a[0]), try D(a[1]), style: I(a[2])) },
    "dates.text.parse_year_month": { a in try DateText.parseYearMonth(a[0]) },
    "dates.text.format_year_month": { a in try DateText.formatYearMonth(a[0], style: I(a[1])) },
]

final class DatesTextTests: XCTestCase {

    func test全関数の正解表() throws {
        XCTAssertEqual(5, fns.count)
        let n = try extCheckFunctions(tables, fns)
        XCTAssertTrue(n > 800, "照合した行が少なすぎます: \(n)")
    }

    func test読み取りは日付型で返す() throws {
        XCTAssertEqual(try DateText.parseDate("令和8年1月5日（月）"), cd(2026, 1, 5))
        XCTAssertEqual(try DateText.parseDate("令和元年5月1日"), cd(2019, 5, 1))
        XCTAssertEqual(try DateText.parseDate("二〇二六年十二月十日"), cd(2026, 12, 10))
        XCTAssertEqual(try DateText.parseDate("２０２６／１２／１０"), cd(2026, 12, 10))
    }

    func test誤りの種類() {
        for (text, kind) in [("1/5", "PARSE"), ("2026/2/30", "INVALID"), ("2026年1月5日(火)", "INVALID"), ("平成32年1月1日", "INVALID"),
                             ("20 26年1月5日", "PARSE"), ("", "PARSE"), ("１２３４５６７８９０１２３４５６７８９０年1月1日", "PARSE")] {
            do {
                _ = try DateText.parseDate(text)
                XCTFail("読めてしまった: \(text)")
            } catch let e as HikariKitDateError {
                XCTAssertEqual(e.kind.rawValue, kind, text)
            } catch {
                XCTFail("\(error)")
            }
        }
        // 桁の大きい漢数字でもあふれずに RANGE になる
        XCTAssertThrowsError(try DateText.parseDate("令和一二三四五六七八九〇一二三四五六七八九〇年1月1日"))
    }

    func test書式() throws {
        XCTAssertEqual(try DateText.formatDate(cd(2026, 12, 10), "ggge年m月d日(aaa)"), "令和8年12月10日(木)")
        XCTAssertEqual(try DateText.formatRange(cd(2026, 4, 1), cd(2026, 4, 30), style: DateText.rangeSeirekiShort), "2026年4月1日〜30日")
        XCTAssertEqual(try DateText.formatYearMonth("2026-12", style: DateText.ymAbbrZero), "R08.12")
        XCTAssertEqual(try DateText.parseYearMonth("令和8年12月分"), "2026-12")
    }
}
