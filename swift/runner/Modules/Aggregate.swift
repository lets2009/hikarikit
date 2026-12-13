#if HAS_AGGREGATE
import HikariKit

// 実行役の関数の表（tools/ の生成ではなく、Python 版の実行役 python/runner/runner.py の _aggregate() に合わせた手書きの対応）。
func aggregateFunctions() -> [String: Entry] {
    var t: [String: Entry] = [:]
    t["aggregate.period.period_of"] = entryX("string enum string", "string") { a in rv(try AggPeriod.periodOf(try a.s(0), try a.i(1), try a.s(2))) }
    t["aggregate.period.list_periods"] = entryX("string string enum string", "list:string") { a in rv(try AggPeriod.listPeriods(try a.s(0), try a.s(1), try a.i(2), try a.s(3))) }
    t["aggregate.period.by_period"] = entryX("table enum string", "table") { a in rv(try AggPeriod.byPeriod(try a.t(0), try a.i(1), try a.s(2))) }
    t["aggregate.age.age_band"] = entryX("int int int", "string") { a in rv(try AggAge.ageBand(try a.i(0), try a.i(1), try a.i(2))) }
    t["aggregate.age.by_age_band"] = entryX("list:string string int int", "table") { a in rv(try AggAge.byAgeBand(try a.ls(0), try a.s(1), try a.i(2), try a.i(3))) }
    t["aggregate.histogram.bins"] = entryX("list:string string", "table") { a in rv(try AggHistogram.bins(try a.ls(0), try a.s(1))) }
    t["aggregate.histogram.class_of"] = entryX("string string string int", "list:string") { a in rv(try AggHistogram.classOf(try a.s(0), try a.s(1), try a.s(2), try a.i(3))) }
    t["aggregate.cross.crosstab"] = entryX("table string", "table") { a in rv(try AggCross.crosstab(try a.t(0), try a.s(1))) }
    t["aggregate.group.group_by"] = entryX("table string", "table") { a in rv(try AggGroup.groupBy(try a.t(0), try a.s(1))) }
    return t
}
#endif
