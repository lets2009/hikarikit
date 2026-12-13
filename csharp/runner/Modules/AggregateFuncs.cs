#if HAS_AGGREGATE
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Aggregate;

namespace HikariKitRunner
{
    internal static class AggregateFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "aggregate.period.period_of", "string enum string", "string",
                a => Period.PeriodOf((string)a[0], (int)a[1], (string)a[2]));
            Program.Add(t, "aggregate.period.list_periods", "string string enum string", "list:string",
                a => Period.ListPeriods((string)a[0], (string)a[1], (int)a[2], (string)a[3]));
            Program.Add(t, "aggregate.period.by_period", "table enum string", "table",
                a => Period.ByPeriod(Program.Tbl(a[0]), (int)a[1], (string)a[2]));
            Program.Add(t, "aggregate.age.age_band", "int int int", "string",
                a => Age.AgeBand((int)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "aggregate.age.by_age_band", "list:string string int int", "table",
                a => Age.ByAgeBand(Program.Strs(a[0]), (string)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "aggregate.histogram.bins", "list:string string", "table",
                a => Histogram.Bins(Program.Strs(a[0]), (string)a[1]));
            Program.Add(t, "aggregate.histogram.class_of", "string string string int", "list:string",
                a => Histogram.ClassOf((string)a[0], (string)a[1], (string)a[2], (int)a[3]));
            Program.Add(t, "aggregate.cross.crosstab", "table string", "table",
                a => Cross.Crosstab(Program.Tbl(a[0]), (string)a[1]));
            Program.Add(t, "aggregate.group.group_by", "table string", "table",
                a => Group.GroupBy(Program.Tbl(a[0]), (string)a[1]));
        }
    }
}
#endif
