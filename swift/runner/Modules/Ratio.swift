#if HAS_RATIO
import HikariKit

// 実行役の関数の表（tools/ の生成ではなく、Python 版の実行役 python/runner/runner.py の _ratio() に合わせた手書きの対応）。
func ratioFunctions() -> [String: Entry] {
    var t: [String: Entry] = [:]
    t["ratio.rate.percent"] = entryX("string string enum int enum", "string") { a in rv(try Rate.percent(try a.s(0), try a.s(1), try a.i(2), try a.i(3), try a.i(4))) }
    t["ratio.rate.share"] = entryX("list:string int enum", "list:string") { a in rv(try Rate.share(try a.ls(0), try a.i(1), try a.i(2))) }
    t["ratio.rate.share_fit"] = entryX("list:string int", "list:string") { a in rv(try Rate.shareFit(try a.ls(0), try a.i(1))) }
    t["ratio.rate.growth"] = entryX("string string int enum", "string") { a in rv(try Rate.growth(try a.s(0), try a.s(1), try a.i(2), try a.i(3))) }
    t["ratio.rate.achievement"] = entryX("string string string int enum", "string") { a in rv(try Rate.achievement(try a.s(0), try a.s(1), try a.s(2), try a.i(3), try a.i(4))) }
    t["ratio.rate.contribution"] = entryX("list:string list:string enum int enum", "list:string") { a in rv(try Rate.contribution(try a.ls(0), try a.ls(1), try a.i(2), try a.i(3), try a.i(4))) }
    t["ratio.rate.series_change"] = entryX("table int int enum", "table") { a in rv(try Rate.seriesChange(try a.t(0), try a.i(1), try a.i(2), try a.i(3))) }
    t["ratio.series.moving_average"] = entryX("list:string int int int enum", "list:string") { a in rv(try Series.movingAverage(try a.ls(0), try a.i(1), try a.i(2), try a.i(3), try a.i(4))) }
    t["ratio.series.cumulative"] = entryX("list:string", "list:string") { a in rv(try Series.cumulative(try a.ls(0))) }
    t["ratio.series.cumulative_share"] = entryX("list:string int enum", "list:string") { a in rv(try Series.cumulativeShare(try a.ls(0), try a.i(1), try a.i(2))) }
    t["ratio.series.index"] = entryX("list:string int int enum", "list:string") { a in rv(try Series.index(try a.ls(0), try a.i(1), try a.i(2), try a.i(3))) }
    return t
}
#endif
