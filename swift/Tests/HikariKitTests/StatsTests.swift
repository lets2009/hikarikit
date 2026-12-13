import XCTest
@testable import HikariKit

// stats の単体テスト: 正解表（stats_basic.tsv・stats_dispersion.tsv・stats_quantile.tsv）を、実行役と同じ関数の表で全件照合する（実行役の runner/Modules/Stats.swift と同じ表。生成）。
final class StatsTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waStatsFunctions(), ["stats_basic.tsv", "stats_dispersion.tsv", "stats_quantile.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}

func waStatsFunctions() -> [String: WAEntry] {
    var t: [String: WAEntry] = [:]
    t["stats.basic.count"] = waEntryX("list:string", "int") { a in wrv(try Stats.count(try a.ls(0))) }
    t["stats.basic.sum"] = waEntryX("list:string", "string") { a in wrv(try Stats.sum(try a.ls(0))) }
    t["stats.basic.min"] = waEntryX("list:string", "string") { a in wrv(try Stats.min(try a.ls(0))) }
    t["stats.basic.max"] = waEntryX("list:string", "string") { a in wrv(try Stats.max(try a.ls(0))) }
    t["stats.basic.range"] = waEntryX("list:string", "string") { a in wrv(try Stats.range(try a.ls(0))) }
    t["stats.basic.mean"] = waEntryX("list:string int enum", "string") { a in wrv(try Stats.mean(try a.ls(0), try a.i(1), try a.i(2))) }
    t["stats.basic.median"] = waEntryX("list:string int enum", "string") { a in wrv(try Stats.median(try a.ls(0), try a.i(1), try a.i(2))) }
    t["stats.basic.mode"] = waEntryX("list:string enum", "string") { a in wrv(try Stats.mode(try a.ls(0), try a.i(1))) }
    t["stats.basic.modes"] = waEntryX("list:string", "list:string") { a in wrv(try Stats.modes(try a.ls(0))) }
    t["stats.basic.quantile"] = waEntryX("list:string string enum int enum", "string") { a in wrv(try Stats.quantile(try a.ls(0), try a.s(1), try a.i(2), try a.i(3), try a.i(4))) }
    t["stats.basic.iqr"] = waEntryX("list:string enum int enum", "string") { a in wrv(try Stats.iqr(try a.ls(0), try a.i(1), try a.i(2), try a.i(3))) }
    t["stats.basic.variance"] = waEntryX("list:string enum int enum", "string") { a in wrv(try Stats.variance(try a.ls(0), try a.i(1), try a.i(2), try a.i(3))) }
    t["stats.basic.stddev"] = waEntryX("list:string enum int enum", "string") { a in wrv(try Stats.stddev(try a.ls(0), try a.i(1), try a.i(2), try a.i(3))) }
    t["stats.basic.covariance"] = waEntryX("list:string list:string enum int enum", "string") { a in wrv(try Stats.covariance(try a.ls(0), try a.ls(1), try a.i(2), try a.i(3), try a.i(4))) }
    t["stats.basic.weighted_mean"] = waEntryX("list:string list:string int enum", "string") { a in wrv(try Stats.weightedMean(try a.ls(0), try a.ls(1), try a.i(2), try a.i(3))) }
    t["stats.basic.sqrt"] = waEntryX("string int enum", "string") { a in wrv(try Stats.sqrt(try a.s(0), try a.i(1), try a.i(2))) }
    t["stats.basic.round"] = waEntryX("string int enum", "string") { a in wrv(try Stats.round(try a.s(0), try a.i(1), try a.i(2))) }
    return t
}
