#if HAS_RATIO
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Ratio;

namespace HikariKitRunner
{
    internal static class RatioFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "ratio.rate.percent", "string string enum int enum", "string",
                a => Rate.Percent((string)a[0], (string)a[1], (int)a[2], (int)a[3], (int)a[4]));
            Program.Add(t, "ratio.rate.share", "list:string int enum", "list:string",
                a => Rate.Share(Program.Strs(a[0]), (int)a[1], (int)a[2]));
            Program.Add(t, "ratio.rate.share_fit", "list:string int", "list:string",
                a => Rate.ShareFit(Program.Strs(a[0]), (int)a[1]));
            Program.Add(t, "ratio.rate.growth", "string string int enum", "string",
                a => Rate.Growth((string)a[0], (string)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "ratio.rate.achievement", "string string string int enum", "string",
                a => Rate.Achievement((string)a[0], (string)a[1], (string)a[2], (int)a[3], (int)a[4]));
            Program.Add(t, "ratio.rate.contribution", "list:string list:string enum int enum", "list:string",
                a => Rate.Contribution(Program.Strs(a[0]), Program.Strs(a[1]), (int)a[2], (int)a[3], (int)a[4]));
            Program.Add(t, "ratio.rate.series_change", "table int int enum", "table",
                a => Rate.SeriesChange(Program.Tbl(a[0]), (int)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "ratio.series.moving_average", "list:string int int int enum", "list:string",
                a => Series.MovingAverage(Program.Strs(a[0]), (int)a[1], (int)a[2], (int)a[3], (int)a[4]));
            Program.Add(t, "ratio.series.cumulative", "list:string", "list:string",
                a => Series.Cumulative(Program.Strs(a[0])));
            Program.Add(t, "ratio.series.cumulative_share", "list:string int enum", "list:string",
                a => Series.CumulativeShare(Program.Strs(a[0]), (int)a[1], (int)a[2]));
            Program.Add(t, "ratio.series.index", "list:string int int enum", "list:string",
                a => Series.Index(Program.Strs(a[0]), (int)a[1], (int)a[2], (int)a[3]));
        }
    }
}
#endif
