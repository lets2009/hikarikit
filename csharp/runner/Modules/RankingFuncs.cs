#if HAS_RANKING
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Ranking;

namespace HikariKitRunner
{
    internal static class RankingFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "ranking.rank.rank", "list:string enum enum", "list:string",
                a => Rank.RankOf(Program.Strs(a[0]), (int)a[1], (int)a[2]));
            Program.Add(t, "ranking.rank.rank_table", "table enum enum", "table",
                a => Rank.RankTable(Program.Tbl(a[0]), (int)a[1], (int)a[2]));
            Program.Add(t, "ranking.rank.top_n", "table int enum bool", "table",
                a => Rank.TopN(Program.Tbl(a[0]), (int)a[1], (int)a[2], (bool)a[3]));
            Program.Add(t, "ranking.rank.percent_rank", "list:string string int enum", "string",
                a => Rank.PercentRank(Program.Strs(a[0]), (string)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "ranking.rank.deviation_score", "list:string int enum", "list:string",
                a => Rank.DeviationScore(Program.Strs(a[0]), (int)a[1], (int)a[2]));
            Program.Add(t, "ranking.abc.classify", "table string", "table",
                a => Abc.Classify(Program.Tbl(a[0]), (string)a[1]));
            Program.Add(t, "ranking.abc.summary", "table int enum", "table",
                a => Abc.Summary(Program.Tbl(a[0]), (int)a[1], (int)a[2]));
            Program.Add(t, "ranking.abc.pareto_count", "list:string string", "int",
                a => Abc.ParetoCount(Program.Strs(a[0]), (string)a[1]));
        }
    }
}
#endif
