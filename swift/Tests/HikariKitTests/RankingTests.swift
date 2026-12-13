import XCTest
@testable import HikariKit

// ranking の単体テスト: 正解表（ranking_abc.tsv・ranking_rank.tsv）を、実行役と同じ関数の表で全件照合する（実行役の runner/Modules/Ranking.swift と同じ表。生成）。
final class RankingTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waRankingFunctions(), ["ranking_abc.tsv", "ranking_rank.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}

func waRankingFunctions() -> [String: WAEntry] {
    var t: [String: WAEntry] = [:]
    t["ranking.rank.rank"] = waEntryX("list:string enum enum", "list:string") { a in wrv(try Rank.rank(try a.ls(0), try a.i(1), try a.i(2))) }
    t["ranking.rank.rank_table"] = waEntryX("table enum enum", "table") { a in wrv(try Rank.rankTable(try a.t(0), try a.i(1), try a.i(2))) }
    t["ranking.rank.top_n"] = waEntryX("table int enum bool", "table") { a in wrv(try Rank.topN(try a.t(0), try a.i(1), try a.i(2), try a.b(3))) }
    t["ranking.rank.percent_rank"] = waEntryX("list:string string int enum", "string") { a in wrv(try Rank.percentRank(try a.ls(0), try a.s(1), try a.i(2), try a.i(3))) }
    t["ranking.rank.deviation_score"] = waEntryX("list:string int enum", "list:string") { a in wrv(try Rank.deviationScore(try a.ls(0), try a.i(1), try a.i(2))) }
    t["ranking.abc.classify"] = waEntryX("table string", "table") { a in wrv(try Abc.classify(try a.t(0), try a.s(1))) }
    t["ranking.abc.summary"] = waEntryX("table int enum", "table") { a in wrv(try Abc.summary(try a.t(0), try a.i(1), try a.i(2))) }
    t["ranking.abc.pareto_count"] = waEntryX("list:string string", "int") { a in wrv(try Abc.paretoCount(try a.ls(0), try a.s(1))) }
    return t
}
