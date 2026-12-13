#if HAS_DOITSU
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Doitsu;

namespace HikariKitRunner
{
    internal static class DoitsuFuncs
    {
        private static IReadOnlyList<IReadOnlyList<string>> Table(object v)
        {
            var rows = new List<IReadOnlyList<string>>();
            foreach (string[] r in (List<string[]>)v) rows.Add(r);
            return rows;
        }

        private static IReadOnlyList<string> Row(object v)
        {
            var cells = new List<string>();
            foreach (object x in (List<object>)v) cells.Add((string)x);
            return cells;
        }

        private static object Pair(object[] a)
        {
            return Score.Pair(Row(a[0]), Row(a[1]), (string)a[2]).ToString();
        }

        private static object Group(object[] a)
        {
            var r = new List<string[]>();
            foreach (GroupRow x in Cluster.Group(Table(a[0]), (string)a[1]))
            {
                var cells = new List<string>(x.ToList());
                r.Add(cells.ToArray());
            }
            return r;
        }

        private static object Pairs(object[] a)
        {
            var r = new List<string[]>();
            foreach (PairRow x in Cluster.Pairs(Table(a[0]), (string)a[1]))
            {
                var cells = new List<string>(x.ToList());
                r.Add(cells.ToArray());
            }
            return r;
        }

        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "doitsu.score.pair", "list:string list:string string", "string", Pair);
            Program.Add(t, "doitsu.cluster.group", "table string", "table", Group);
            Program.Add(t, "doitsu.cluster.pairs", "table string", "table", Pairs);
        }
    }
}
#endif
