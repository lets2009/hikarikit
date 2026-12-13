import XCTest
@testable import HikariKit

// report の単体テスト: 正解表（report_break.tsv・report_format.tsv・report_page.tsv）を、実行役と同じ関数の表で全件照合する（実行役の runner/Modules/Report.swift と同じ表。生成）。
final class ReportTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waReportFunctions(), ["report_break.tsv", "report_format.tsv", "report_page.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}

func waReportFunctions() -> [String: WAEntry] {
    var t: [String: WAEntry] = [:]
    t["report.break.insert_totals"] = waEntryX("table string", "table") { a in wrv(try ReportBreak.insertTotals(try a.t(0), try a.s(1))) }
    t["report.break.break_levels"] = waEntryX("table string", "list:int") { a in wrv(try ReportBreak.breakLevels(try a.t(0), try a.s(1))) }
    t["report.break.running_total"] = waEntryX("table string", "list:string") { a in wrv(try ReportBreak.runningTotal(try a.t(0), try a.s(1))) }
    t["report.page.breaks"] = waEntryX("list:string int string", "list:int") { a in wrv(try ReportPage.breaks(try a.ls(0), try a.i(1), try a.s(2))) }
    t["report.page.numbers"] = waEntryX("list:string int string", "list:int") { a in wrv(try ReportPage.numbers(try a.ls(0), try a.i(1), try a.s(2))) }
    t["report.page.carry"] = waEntryX("list:string list:int", "table") { a in wrv(try ReportPage.carry(try a.ls(0), try a.li(1))) }
    t["report.format.blank_repeats"] = waEntryX("table string", "table") { a in wrv(try ReportFormat.blankRepeats(try a.t(0), try a.s(1))) }
    t["report.format.display_width"] = waEntryX("string", "int") { a in wrv(try ReportFormat.displayWidth(try a.s(0))) }
    t["report.format.fit"] = waEntryX("string int enum enum", "string") { a in wrv(try ReportFormat.fit(try a.s(0), try a.i(1), try a.i(2), try a.i(3))) }
    t["report.format.amount"] = waEntryX("string int enum bool bool", "string") { a in wrv(try ReportFormat.amount(try a.s(0), try a.i(1), try a.i(2), try a.b(3), try a.b(4))) }
    return t
}
