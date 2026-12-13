#if HAS_RANKING
import HikariKit

// 実行役の関数の表（tools/ の生成ではなく、Python 版の実行役 python/runner/runner.py の _ranking() に合わせた手書きの対応）。
func rankingFunctions() -> [String: Entry] {
    var t: [String: Entry] = [:]
    t["ranking.rank.rank"] = entryX("list:string enum enum", "list:string") { a in rv(try Rank.rank(try a.ls(0), try a.i(1), try a.i(2))) }
    t["ranking.rank.rank_table"] = entryX("table enum enum", "table") { a in rv(try Rank.rankTable(try a.t(0), try a.i(1), try a.i(2))) }
    t["ranking.rank.top_n"] = entryX("table int enum bool", "table") { a in rv(try Rank.topN(try a.t(0), try a.i(1), try a.i(2), try a.b(3))) }
    t["ranking.rank.percent_rank"] = entryX("list:string string int enum", "string") { a in rv(try Rank.percentRank(try a.ls(0), try a.s(1), try a.i(2), try a.i(3))) }
    t["ranking.rank.deviation_score"] = entryX("list:string int enum", "list:string") { a in rv(try Rank.deviationScore(try a.ls(0), try a.i(1), try a.i(2))) }
    t["ranking.abc.classify"] = entryX("table string", "table") { a in rv(try Abc.classify(try a.t(0), try a.s(1))) }
    t["ranking.abc.summary"] = entryX("table int enum", "table") { a in rv(try Abc.summary(try a.t(0), try a.i(1), try a.i(2))) }
    t["ranking.abc.pareto_count"] = entryX("list:string string", "int") { a in rv(try Abc.paretoCount(try a.ls(0), try a.s(1))) }
    return t
}
#endif
