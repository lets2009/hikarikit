import XCTest
@testable import HikariKit

// aggregate の単体テスト: 正解表（aggregate_age.tsv・aggregate_cross.tsv・aggregate_histogram.tsv・aggregate_period.tsv）を、実行役と同じ関数の表で全件照合する（実行役の runner/Modules/Aggregate.swift と同じ表。生成）。
final class AggregateTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waAggregateFunctions(), ["aggregate_age.tsv", "aggregate_cross.tsv", "aggregate_histogram.tsv", "aggregate_period.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}

func waAggregateFunctions() -> [String: WAEntry] {
    var t: [String: WAEntry] = [:]
    t["aggregate.period.period_of"] = waEntryX("string enum string", "string") { a in wrv(try AggPeriod.periodOf(try a.s(0), try a.i(1), try a.s(2))) }
    t["aggregate.period.list_periods"] = waEntryX("string string enum string", "list:string") { a in wrv(try AggPeriod.listPeriods(try a.s(0), try a.s(1), try a.i(2), try a.s(3))) }
    t["aggregate.period.by_period"] = waEntryX("table enum string", "table") { a in wrv(try AggPeriod.byPeriod(try a.t(0), try a.i(1), try a.s(2))) }
    t["aggregate.age.age_band"] = waEntryX("int int int", "string") { a in wrv(try AggAge.ageBand(try a.i(0), try a.i(1), try a.i(2))) }
    t["aggregate.age.by_age_band"] = waEntryX("list:string string int int", "table") { a in wrv(try AggAge.byAgeBand(try a.ls(0), try a.s(1), try a.i(2), try a.i(3))) }
    t["aggregate.histogram.bins"] = waEntryX("list:string string", "table") { a in wrv(try AggHistogram.bins(try a.ls(0), try a.s(1))) }
    t["aggregate.histogram.class_of"] = waEntryX("string string string int", "list:string") { a in wrv(try AggHistogram.classOf(try a.s(0), try a.s(1), try a.s(2), try a.i(3))) }
    t["aggregate.cross.crosstab"] = waEntryX("table string", "table") { a in wrv(try AggCross.crosstab(try a.t(0), try a.s(1))) }
    t["aggregate.group.group_by"] = waEntryX("table string", "table") { a in wrv(try AggGroup.groupBy(try a.t(0), try a.s(1))) }
    return t
}
