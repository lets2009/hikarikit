package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;
import static com.mileagetechno.hikarikit.runner.Args.strs;

import com.mileagetechno.hikarikit.aggregate.Age;
import com.mileagetechno.hikarikit.aggregate.Cross;
import com.mileagetechno.hikarikit.aggregate.Group;
import com.mileagetechno.hikarikit.aggregate.Histogram;
import com.mileagetechno.hikarikit.aggregate.Period;

/** aggregate モジュール（hikarikit.aggregate）の関数。python/runner/runner.py の表と同じ。 */
public final class AggregateFns {
    private AggregateFns() {
    }

    public static void register(Reg r) {
        r.add("aggregate.period.period_of", "string enum string", "string", a -> Period.periodOf(s(a, 0), i(a, 1), s(a, 2)));
        r.add("aggregate.period.list_periods", "string string enum string", "list:string",
                a -> Period.listPeriods(s(a, 0), s(a, 1), i(a, 2), s(a, 3)));
        r.add("aggregate.period.by_period", "table enum string", "table", a -> Period.byPeriod(table(a, 0), i(a, 1), s(a, 2)));
        r.add("aggregate.age.age_band", "int int int", "string", a -> Age.ageBand(i(a, 0), i(a, 1), i(a, 2)));
        r.add("aggregate.age.by_age_band", "list:string string int int", "table",
                a -> Age.byAgeBand(strs(a, 0), s(a, 1), i(a, 2), i(a, 3)));
        r.add("aggregate.histogram.bins", "list:string string", "table", a -> Histogram.bins(strs(a, 0), s(a, 1)));
        r.add("aggregate.histogram.class_of", "string string string int", "list:string",
                a -> Histogram.classOf(s(a, 0), s(a, 1), s(a, 2), i(a, 3)));
        r.add("aggregate.cross.crosstab", "table string", "table", a -> Cross.crosstab(table(a, 0), s(a, 1)));
        r.add("aggregate.group.group_by", "table string", "table", a -> Group.groupBy(table(a, 0), s(a, 1)));
    }
}
