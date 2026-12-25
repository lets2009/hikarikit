import XCTest
@testable import HikariKit

// ---- 日付の拡充（DatesCalc・DatesText・DatesCalendar・Koyomi）の正解表を関数ごとに引く補助。
// 4 つのテストが共有する（見出しの fn 列で関数を選び、引数は a〜e の列、答えは expected）。

/// 正解表（見出し fn・a〜e・expected の tsv）から、関数 fn の行 [a, b, c, d, e, expected] を返す
func extFnRows(_ tables: [String], _ fn: String) throws -> [[String]] {
    var out: [[String]] = []
    for t in tables {
        for r in try Vectors.tsv(t) where !r.isEmpty && r[0] == fn {
            var c = r
            while c.count < 7 { c.append("") }
            out.append(Array(c[1..<7]))
        }
    }
    return out
}

/// 正解表の日付の引数。存在しない日（2100-02-29 など）は INVALID（実行役の取り決めと同じ）
func extDateArg(_ s: String) throws -> CalendarDate {
    let u = Array(s.unicodeScalars)
    guard u.count == 10, let n = try? DatesCore.parseIso(s) else {
        throw HikariKitDateError(.invalid, "存在しない日付です: \(s)")
    }
    let (y, m, d) = DatesCore.fromOrd(n)
    return CalendarDate(unchecked: y, m, d)
}

func extInt(_ s: String) -> Int { Int(s)! }

/// 戻り値を実行役の取り決めと同じ書き方の文字列にする部品
func extWire(_ rows: [[String]]) -> String {
    func esc(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: ";", with: "\\;")
            .replacingOccurrences(of: "|", with: "\\|").replacingOccurrences(of: "\t", with: "\\t")
            .replacingOccurrences(of: "\n", with: "\\n")
    }
    return rows.map { $0.map(esc).joined(separator: "|") }.joined(separator: ";")
}

func extWire(_ b: Bool) -> String { b ? "true" : "false" }
func extWire(_ ds: [CalendarDate]) -> String { ds.map { $0.description }.joined(separator: "|") }
func extWire(_ xs: [Int]) -> String { xs.map { String($0) }.joined(separator: "|") }
func extWire(_ s: String?) -> String { s ?? "!NULL" }

/// 例外を !RANGE・!INVALID・!PARSE（場所つきは !INVALID@場所）にして、結果の文字列を返す
func extOutcome(_ f: () throws -> String) -> String {
    do {
        return try f()
    } catch let e as HikariKitDateError {
        return "!" + e.kind.rawValue
    } catch {
        // 会社のカレンダーの定義の誤りだけ場所（location）を持つ。そのモジュールが無くてもこのテストが動くよう Mirror で読む
        var kind: String?
        var location: String?
        for c in Mirror(reflecting: error).children {
            if c.label == "kind", let k = c.value as? DatesErrorKind { kind = k.rawValue }
            if c.label == "location", let l = c.value as? String { location = l }
        }
        guard let k = kind else { return "\(error)" }
        return "!" + k + (location.map { "@" + $0 } ?? "")
    }
}

/// 全関数・全件を照合する。どの関数にも 1 行以上あること、不一致が無いことを確かめる。戻りは照合した行の数
@discardableResult
func extCheckFunctions(_ tables: [String], _ fns: [String: ([String]) throws -> String]) throws -> Int {
    var count = 0
    var ng: [String] = []
    for (fid, call) in fns.sorted(by: { $0.key < $1.key }) {
        let rows = try extFnRows(tables, fid)
        if rows.isEmpty { ng.append("正解表に行がありません: \(fid)") }
        for r in rows {
            let got = extOutcome { try call(Array(r[0..<5])) }
            if got != r[5] { ng.append("\(fid) \(Array(r[0..<5])) 期待=[\(r[5])] 結果=[\(got)]") }
        }
        count += rows.count
    }
    XCTAssertTrue(ng.isEmpty, "\(ng.count) 件の不一致（\(count) 件中）\n" + ng.prefix(20).joined(separator: "\n"))
    return count
}

private func D(_ s: String) throws -> CalendarDate { try extDateArg(s) }
private func I(_ s: String) -> Int { extInt(s) }
private func cd(_ y: Int, _ m: Int, _ d: Int) -> CalendarDate { CalendarDate.of(y, m, d) }

private let tables = ["weekday", "add", "diff", "month", "week", "fiscal", "period", "era"].map { "dates_ext_calc_\($0).tsv" }

private let fns: [String: ([String]) throws -> String] = [
    "dates.calc.weekday": { a in String(try DateCalc.weekday(try D(a[0]), style: I(a[1]))) },
    "dates.calc.weekday_name": { a in try DateCalc.weekdayName(try D(a[0]), style: I(a[1])) },
    "dates.calc.is_weekend": { a in extWire(try DateCalc.isWeekend(try D(a[0]))) },
    "dates.calc.next_weekday": { a in try DateCalc.nextWeekday(try D(a[0]), I(a[1]), include: a[2] == "true").description },
    "dates.calc.prev_weekday": { a in try DateCalc.prevWeekday(try D(a[0]), I(a[1]), include: a[2] == "true").description },
    "dates.calc.nth_weekday": { a in try DateCalc.nthWeekday(year: I(a[0]), month: I(a[1]), n: I(a[2]), weekday: I(a[3])).description },
    "dates.calc.add_days": { a in try DateCalc.addDays(try D(a[0]), I(a[1])).description },
    "dates.calc.add_weeks": { a in try DateCalc.addWeeks(try D(a[0]), I(a[1])).description },
    "dates.calc.add_months": { a in try DateCalc.addMonths(try D(a[0]), I(a[1]), endMode: I(a[2])).description },
    "dates.calc.add_years": { a in try DateCalc.addYears(try D(a[0]), I(a[1]), leapMode: I(a[2])).description },
    "dates.calc.add_ymd": { a in
        try DateCalc.addYmd(try D(a[0]), years: I(a[1]), months: I(a[2]), days: I(a[3]), endMode: I(a[4])).description
    },
    "dates.calc.diff_days": { a in String(try DateCalc.diffDays(try D(a[0]), try D(a[1]))) },
    "dates.calc.diff_weeks": { a in String(try DateCalc.diffWeeks(try D(a[0]), try D(a[1]))) },
    "dates.calc.diff_months": { a in String(try DateCalc.diffMonths(try D(a[0]), try D(a[1]))) },
    "dates.calc.diff_years": { a in String(try DateCalc.diffYears(try D(a[0]), try D(a[1]))) },
    "dates.calc.diff_ymd": { a in extWire(try DateCalc.diffYmd(try D(a[0]), try D(a[1]))) },
    "dates.calc.first_of_month": { a in try DateCalc.firstOfMonth(try D(a[0])).description },
    "dates.calc.end_of_month": { a in try DateCalc.endOfMonth(try D(a[0])).description },
    "dates.calc.days_in_month": { a in String(try DateCalc.daysInMonth(year: I(a[0]), month: I(a[1]))) },
    "dates.calc.is_leap_year": { a in extWire(try DateCalc.isLeapYear(I(a[0]))) },
    "dates.calc.day_of_year": { a in String(try DateCalc.dayOfYear(try D(a[0]))) },
    "dates.calc.add_year_month": { a in try DateCalc.addYearMonth(a[0], I(a[1])) },
    "dates.calc.diff_year_month": { a in String(try DateCalc.diffYearMonth(a[0], a[1])) },
    "dates.calc.list_year_months": { a in try DateCalc.listYearMonths(a[0], a[1]).joined(separator: "|") },
    "dates.calc.week_start": { a in try DateCalc.weekStart(try D(a[0]), start: I(a[1])).description },
    "dates.calc.week_end": { a in try DateCalc.weekEnd(try D(a[0]), start: I(a[1])).description },
    "dates.calc.iso_week": { a in String(try DateCalc.isoWeek(try D(a[0]))) },
    "dates.calc.iso_week_year": { a in String(try DateCalc.isoWeekYear(try D(a[0]))) },
    "dates.calc.week_of_month": { a in String(try DateCalc.weekOfMonth(try D(a[0]), start: I(a[1]))) },
    "dates.calc.fiscal_year": { a in String(try DateCalc.fiscalYear(try D(a[0]), startMonth: I(a[1]))) },
    "dates.calc.fiscal_year_start": { a in try DateCalc.fiscalYearStart(I(a[0]), startMonth: I(a[1])).description },
    "dates.calc.fiscal_year_end": { a in try DateCalc.fiscalYearEnd(I(a[0]), startMonth: I(a[1])).description },
    "dates.calc.fiscal_quarter": { a in String(try DateCalc.fiscalQuarter(try D(a[0]), startMonth: I(a[1]))) },
    "dates.calc.quarter_start": { a in try DateCalc.quarterStart(try D(a[0]), startMonth: I(a[1])).description },
    "dates.calc.quarter_end": { a in try DateCalc.quarterEnd(try D(a[0]), startMonth: I(a[1])).description },
    "dates.calc.fiscal_half": { a in String(try DateCalc.fiscalHalf(try D(a[0]), startMonth: I(a[1]))) },
    "dates.calc.overlaps": { a in extWire(try DateCalc.overlaps(try D(a[0]), try D(a[1]), try D(a[2]), try D(a[3]))) },
    "dates.calc.overlap_days": { a in String(try DateCalc.overlapDays(try D(a[0]), try D(a[1]), try D(a[2]), try D(a[3]))) },
    "dates.calc.list_days": { a in extWire(try DateCalc.listDays(try D(a[0]), try D(a[1]), weekdays: I(a[2]))) },
    "dates.calc.is_valid_date": { a in extWire(DateCalc.isValidDate(a[0])) },
    "dates.wareki.era_of": { a in try DateCalc.eraOf(try D(a[0])) },
    "dates.wareki.era_year": { a in String(try DateCalc.eraYear(try D(a[0]))) },
    "dates.wareki.eras": { _ in extWire(DateCalc.eras()) },
    "dates.wareki.to_seireki": { a in String(try DateCalc.toSeireki(a[0], I(a[1]))) },
    "dates.wareki.year_from_code": { a in String(try DateCalc.yearFromCode(a[0], rule: I(a[1]))) },
    "dates.wareki.from_code": { a in try DateCalc.fromCode(a[0], rule: I(a[1])).description },
    "dates.wareki.to_code": { a in try DateCalc.toCode(try D(a[0]), rule: I(a[1])) },
    "dates.wareki.code_to_ymd": { a in try DateCalc.codeToYmd(a[0], rule: I(a[1])) },
    "dates.wareki.ymd_to_code": { a in try DateCalc.ymdToCode(a[0], rule: I(a[1])) },
    "dates.wareki.format_with_rule": { a in try DateCalc.formatWithRule(try D(a[0]), style: I(a[1]), rule: I(a[2])) },
    "dates.calc.eto_of_year": { a in try DateCalc.etoOfYear(I(a[0])) },
    "dates.calc.eto_of_day": { a in try DateCalc.etoOfDay(try D(a[0])) },
    "dates.ages.school_grade": { a in String(try DateCalc.schoolGrade(birth: try D(a[0]), on: try D(a[1]))) },
]

final class DatesCalcTests: XCTestCase {

    func test全関数の正解表() throws {
        XCTAssertEqual(53, fns.count)
        let n = try extCheckFunctions(tables, fns)
        XCTAssertTrue(n > 3000, "照合した行が少なすぎます: \(n)")
    }

    func test日付型で受け渡す() throws {
        XCTAssertEqual(try DateCalc.addMonths(cd(2026, 1, 31), 1), cd(2026, 2, 28))
        XCTAssertEqual(try DateCalc.addMonths(cd(2026, 1, 31), 1, endMode: DateCalc.endOverflow), cd(2026, 3, 3))
        XCTAssertEqual(try DateCalc.diffYmd(cd(2026, 1, 31), cd(2027, 3, 1)), [1, 1, 1])
        XCTAssertEqual(try DateCalc.eraOf(cd(2026, 12, 10)), "令和")
        XCTAssertEqual(try DateCalc.weekdayName(cd(2026, 12, 10), style: DateCalc.nameLong), "木曜日")
        XCTAssertEqual(try DateCalc.etoOfDay(cd(2000, 1, 1)), "戊午")
    }

    func test範囲とエラーの種類() {
        func kind(_ f: () throws -> Any) -> String {
            do { _ = try f(); return "ok" } catch let e as HikariKitDateError { return e.kind.rawValue } catch { return "\(error)" }
        }
        XCTAssertEqual(kind { try DateCalc.addDays(cd(9999, 12, 31), 1) }, "RANGE")
        XCTAssertEqual(kind { try DateCalc.addDays(cd(2026, 1, 1), Int.max) }, "RANGE")
        XCTAssertEqual(kind { try DateCalc.nthWeekday(year: 2026, month: 2, n: 5, weekday: 1) }, "INVALID")
        XCTAssertEqual(kind { try DateCalc.eraOf(cd(1872, 12, 31)) }, "RANGE")
        XCTAssertEqual(kind { try DateCalc.addMonths(cd(2026, 1, 1), 1, endMode: 3) }, "INVALID")
    }

    func test一覧は3700個まで() throws {
        XCTAssertEqual(try DateCalc.listDays(cd(2026, 1, 1), cd(2036, 1, 1)).count, 3653)
        XCTAssertThrowsError(try DateCalc.listDays(cd(2000, 1, 1), cd(2020, 1, 1)))
    }

    func test通日の往復() {
        // 全期間で通日 ⇔ 年月日が往復し、曜日が標準の日付型（CalendarDate）と一致する
        var n = DatesCore.minOrd
        while n <= DatesCore.maxOrd {
            let (y, m, d) = DatesCore.fromOrd(n)
            XCTAssertEqual(DatesCore.toOrd(y, m, d), n)
            n += 211
        }
        XCTAssertEqual(DatesCore.fromOrd(DatesCore.maxOrd).0, 9999)
        let c = cd(2026, 12, 10)
        XCTAssertEqual(DatesCore.isoWd(try! DatesCore.ordOf(c)), c.weekday.rawValue + 1)
    }
}
