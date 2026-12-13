#if HAS_STATS
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Stats;

namespace HikariKitRunner
{
    internal static class StatsFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "stats.basic.count", "list:string", "int", a => StatsCalc.Count(Program.Strs(a[0])));
            Program.Add(t, "stats.basic.sum", "list:string", "string", a => StatsCalc.Sum(Program.Strs(a[0])));
            Program.Add(t, "stats.basic.min", "list:string", "string", a => StatsCalc.Min(Program.Strs(a[0])));
            Program.Add(t, "stats.basic.max", "list:string", "string", a => StatsCalc.Max(Program.Strs(a[0])));
            Program.Add(t, "stats.basic.range", "list:string", "string", a => StatsCalc.Range(Program.Strs(a[0])));
            Program.Add(t, "stats.basic.mean", "list:string int enum", "string", a => StatsCalc.Mean(Program.Strs(a[0]), (int)a[1], (int)a[2]));
            Program.Add(t, "stats.basic.median", "list:string int enum", "string", a => StatsCalc.Median(Program.Strs(a[0]), (int)a[1], (int)a[2]));
            Program.Add(t, "stats.basic.mode", "list:string enum", "string", a => StatsCalc.Mode(Program.Strs(a[0]), (int)a[1]));
            Program.Add(t, "stats.basic.modes", "list:string", "list:string", a => StatsCalc.Modes(Program.Strs(a[0])));
            Program.Add(t, "stats.basic.quantile", "list:string string enum int enum", "string",
                a => StatsCalc.Quantile(Program.Strs(a[0]), (string)a[1], (int)a[2], (int)a[3], (int)a[4]));
            Program.Add(t, "stats.basic.iqr", "list:string enum int enum", "string",
                a => StatsCalc.Iqr(Program.Strs(a[0]), (int)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "stats.basic.variance", "list:string enum int enum", "string",
                a => StatsCalc.Variance(Program.Strs(a[0]), (int)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "stats.basic.stddev", "list:string enum int enum", "string",
                a => StatsCalc.Stddev(Program.Strs(a[0]), (int)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "stats.basic.covariance", "list:string list:string enum int enum", "string",
                a => StatsCalc.Covariance(Program.Strs(a[0]), Program.Strs(a[1]), (int)a[2], (int)a[3], (int)a[4]));
            Program.Add(t, "stats.basic.weighted_mean", "list:string list:string int enum", "string",
                a => StatsCalc.WeightedMean(Program.Strs(a[0]), Program.Strs(a[1]), (int)a[2], (int)a[3]));
            Program.Add(t, "stats.basic.sqrt", "string int enum", "string", a => StatsCalc.Sqrt((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "stats.basic.round", "string int enum", "string", a => StatsCalc.Round((string)a[0], (int)a[1], (int)a[2]));
        }
    }
}
#endif
