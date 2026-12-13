#if HAS_STATS
import HikariKit

// 実行役の関数の表（tools/ の生成ではなく、Python 版の実行役 python/runner/runner.py の _stats() に合わせた手書きの対応）。
func statsFunctions() -> [String: Entry] {
    var t: [String: Entry] = [:]
    t["stats.basic.count"] = entryX("list:string", "int") { a in rv(try Stats.count(try a.ls(0))) }
    t["stats.basic.sum"] = entryX("list:string", "string") { a in rv(try Stats.sum(try a.ls(0))) }
    t["stats.basic.min"] = entryX("list:string", "string") { a in rv(try Stats.min(try a.ls(0))) }
    t["stats.basic.max"] = entryX("list:string", "string") { a in rv(try Stats.max(try a.ls(0))) }
    t["stats.basic.range"] = entryX("list:string", "string") { a in rv(try Stats.range(try a.ls(0))) }
    t["stats.basic.mean"] = entryX("list:string int enum", "string") { a in rv(try Stats.mean(try a.ls(0), try a.i(1), try a.i(2))) }
    t["stats.basic.median"] = entryX("list:string int enum", "string") { a in rv(try Stats.median(try a.ls(0), try a.i(1), try a.i(2))) }
    t["stats.basic.mode"] = entryX("list:string enum", "string") { a in rv(try Stats.mode(try a.ls(0), try a.i(1))) }
    t["stats.basic.modes"] = entryX("list:string", "list:string") { a in rv(try Stats.modes(try a.ls(0))) }
    t["stats.basic.quantile"] = entryX("list:string string enum int enum", "string") { a in rv(try Stats.quantile(try a.ls(0), try a.s(1), try a.i(2), try a.i(3), try a.i(4))) }
    t["stats.basic.iqr"] = entryX("list:string enum int enum", "string") { a in rv(try Stats.iqr(try a.ls(0), try a.i(1), try a.i(2), try a.i(3))) }
    t["stats.basic.variance"] = entryX("list:string enum int enum", "string") { a in rv(try Stats.variance(try a.ls(0), try a.i(1), try a.i(2), try a.i(3))) }
    t["stats.basic.stddev"] = entryX("list:string enum int enum", "string") { a in rv(try Stats.stddev(try a.ls(0), try a.i(1), try a.i(2), try a.i(3))) }
    t["stats.basic.covariance"] = entryX("list:string list:string enum int enum", "string") { a in rv(try Stats.covariance(try a.ls(0), try a.ls(1), try a.i(2), try a.i(3), try a.i(4))) }
    t["stats.basic.weighted_mean"] = entryX("list:string list:string int enum", "string") { a in rv(try Stats.weightedMean(try a.ls(0), try a.ls(1), try a.i(2), try a.i(3))) }
    t["stats.basic.sqrt"] = entryX("string int enum", "string") { a in rv(try Stats.sqrt(try a.s(0), try a.i(1), try a.i(2))) }
    t["stats.basic.round"] = entryX("string int enum", "string") { a in rv(try Stats.round(try a.s(0), try a.i(1), try a.i(2))) }
    return t
}
#endif
