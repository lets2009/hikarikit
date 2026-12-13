#if HAS_REPORT
import HikariKit

// 実行役の関数の表（tools/ の生成ではなく、Python 版の実行役 python/runner/runner.py の _report() に合わせた手書きの対応）。
func reportFunctions() -> [String: Entry] {
    var t: [String: Entry] = [:]
    t["report.break.insert_totals"] = entryX("table string", "table") { a in rv(try ReportBreak.insertTotals(try a.t(0), try a.s(1))) }
    t["report.break.break_levels"] = entryX("table string", "list:int") { a in rv(try ReportBreak.breakLevels(try a.t(0), try a.s(1))) }
    t["report.break.running_total"] = entryX("table string", "list:string") { a in rv(try ReportBreak.runningTotal(try a.t(0), try a.s(1))) }
    t["report.page.breaks"] = entryX("list:string int string", "list:int") { a in rv(try ReportPage.breaks(try a.ls(0), try a.i(1), try a.s(2))) }
    t["report.page.numbers"] = entryX("list:string int string", "list:int") { a in rv(try ReportPage.numbers(try a.ls(0), try a.i(1), try a.s(2))) }
    t["report.page.carry"] = entryX("list:string list:int", "table") { a in rv(try ReportPage.carry(try a.ls(0), try a.li(1))) }
    t["report.format.blank_repeats"] = entryX("table string", "table") { a in rv(try ReportFormat.blankRepeats(try a.t(0), try a.s(1))) }
    t["report.format.display_width"] = entryX("string", "int") { a in rv(try ReportFormat.displayWidth(try a.s(0))) }
    t["report.format.fit"] = entryX("string int enum enum", "string") { a in rv(try ReportFormat.fit(try a.s(0), try a.i(1), try a.i(2), try a.i(3))) }
    t["report.format.amount"] = entryX("string int enum bool bool", "string") { a in rv(try ReportFormat.amount(try a.s(0), try a.i(1), try a.i(2), try a.b(3), try a.b(4))) }
    return t
}
#endif
