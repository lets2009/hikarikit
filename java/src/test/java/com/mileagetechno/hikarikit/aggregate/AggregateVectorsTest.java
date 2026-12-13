package com.mileagetechno.hikarikit.aggregate;

import static com.mileagetechno.hikarikit.WireVectors.check;
import static com.mileagetechno.hikarikit.WireVectors.def;
import static com.mileagetechno.hikarikit.WireVectors.i;
import static com.mileagetechno.hikarikit.WireVectors.s;
import static com.mileagetechno.hikarikit.WireVectors.table;
import static com.mileagetechno.hikarikit.WireVectors.strs;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.mileagetechno.hikarikit.WireVectors.Def;
import java.util.Map;
import java.util.TreeMap;
import org.junit.jupiter.api.Test;

/** aggregate モジュールのテスト（全言語共通の正解表 aggregate_age.tsv aggregate_cross.tsv aggregate_histogram.tsv aggregate_period.tsv を、全関数・全件で照合）。表は実行役（AggregateFns）と同じ形。 */
class AggregateVectorsTest {
    private static Map<String, Def> fns() {
        Map<String, Def> f = new TreeMap<String, Def>();
        f.put("aggregate.period.period_of", def("string enum string", "string", a -> Period.periodOf(s(a, 0), i(a, 1), s(a, 2))));
        f.put("aggregate.period.list_periods", def("string string enum string", "list:string",
                a -> Period.listPeriods(s(a, 0), s(a, 1), i(a, 2), s(a, 3))));
        f.put("aggregate.period.by_period", def("table enum string", "table", a -> Period.byPeriod(table(a, 0), i(a, 1), s(a, 2))));
        f.put("aggregate.age.age_band", def("int int int", "string", a -> Age.ageBand(i(a, 0), i(a, 1), i(a, 2))));
        f.put("aggregate.age.by_age_band", def("list:string string int int", "table",
                a -> Age.byAgeBand(strs(a, 0), s(a, 1), i(a, 2), i(a, 3))));
        f.put("aggregate.histogram.bins", def("list:string string", "table", a -> Histogram.bins(strs(a, 0), s(a, 1))));
        f.put("aggregate.histogram.class_of", def("string string string int", "list:string",
                a -> Histogram.classOf(s(a, 0), s(a, 1), s(a, 2), i(a, 3))));
        f.put("aggregate.cross.crosstab", def("table string", "table", a -> Cross.crosstab(table(a, 0), s(a, 1))));
        f.put("aggregate.group.group_by", def("table string", "table", a -> Group.groupBy(table(a, 0), s(a, 1))));
        return f;
    }

    @Test
    void 全関数の正解表() throws Exception {
        Map<String, Def> f = fns();
        assertEquals(9, f.size());
        int n = check(f, "aggregate_age.tsv", "aggregate_cross.tsv", "aggregate_histogram.tsv", "aggregate_period.tsv");
        assertTrue(n >= 1523, "照合した件数: " + n);
    }
}
