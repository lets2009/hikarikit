import XCTest
@testable import HikariKit

// ratio の単体テスト: 正解表（ratio_rate.tsv・ratio_series.tsv）を、実行役と同じ関数の表で全件照合する（実行役の runner/Modules/Ratio.swift と同じ表。生成）。
final class RatioTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waRatioFunctions(), ["ratio_rate.tsv", "ratio_series.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}

func waRatioFunctions() -> [String: WAEntry] {
    var t: [String: WAEntry] = [:]
    t["ratio.rate.percent"] = waEntryX("string string enum int enum", "string") { a in wrv(try Rate.percent(try a.s(0), try a.s(1), try a.i(2), try a.i(3), try a.i(4))) }
    t["ratio.rate.share"] = waEntryX("list:string int enum", "list:string") { a in wrv(try Rate.share(try a.ls(0), try a.i(1), try a.i(2))) }
    t["ratio.rate.share_fit"] = waEntryX("list:string int", "list:string") { a in wrv(try Rate.shareFit(try a.ls(0), try a.i(1))) }
    t["ratio.rate.growth"] = waEntryX("string string int enum", "string") { a in wrv(try Rate.growth(try a.s(0), try a.s(1), try a.i(2), try a.i(3))) }
    t["ratio.rate.achievement"] = waEntryX("string string string int enum", "string") { a in wrv(try Rate.achievement(try a.s(0), try a.s(1), try a.s(2), try a.i(3), try a.i(4))) }
    t["ratio.rate.contribution"] = waEntryX("list:string list:string enum int enum", "list:string") { a in wrv(try Rate.contribution(try a.ls(0), try a.ls(1), try a.i(2), try a.i(3), try a.i(4))) }
    t["ratio.rate.series_change"] = waEntryX("table int int enum", "table") { a in wrv(try Rate.seriesChange(try a.t(0), try a.i(1), try a.i(2), try a.i(3))) }
    t["ratio.series.moving_average"] = waEntryX("list:string int int int enum", "list:string") { a in wrv(try Series.movingAverage(try a.ls(0), try a.i(1), try a.i(2), try a.i(3), try a.i(4))) }
    t["ratio.series.cumulative"] = waEntryX("list:string", "list:string") { a in wrv(try Series.cumulative(try a.ls(0))) }
    t["ratio.series.cumulative_share"] = waEntryX("list:string int enum", "list:string") { a in wrv(try Series.cumulativeShare(try a.ls(0), try a.i(1), try a.i(2))) }
    t["ratio.series.index"] = waEntryX("list:string int int enum", "list:string") { a in wrv(try Series.index(try a.ls(0), try a.i(1), try a.i(2), try a.i(3))) }
    return t
}
