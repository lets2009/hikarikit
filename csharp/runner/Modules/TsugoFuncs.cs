#if HAS_TSUGO
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Tsugo;

namespace HikariKitRunner
{
    internal static class TsugoFuncs
    {
        private static IReadOnlyList<IReadOnlyList<string>> Table(object v)
        {
            var rows = new List<IReadOnlyList<string>>();
            foreach (string[] r in (List<string[]>)v) rows.Add(r);
            return rows;
        }

        private static object Reconcile(object[] a)
        {
            var r = new List<string[]>();
            foreach (MatchRow x in Match.Reconcile(Table(a[0]), Table(a[1]), (string)a[2]))
            {
                var cells = new List<string>(x.ToList());
                r.Add(cells.ToArray());
            }
            return r;
        }

        private static object Summary(object[] a)
        {
            var rows = new List<MatchRow>();
            foreach (string[] r in (List<string[]>)a[0]) rows.Add(new MatchRow(r[0], 0, 0, ""));
            return Match.Summary(rows);
        }

        private static object Find(object[] a)
        {
            var amounts = new List<long>();
            foreach (object x in (List<object>)a[0]) amounts.Add((long)x);
            return string.Join("|", Combination.Find(amounts, (long)a[1], (string)a[2]));
        }

        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "tsugo.match.reconcile", "table table string", "table", Reconcile);
            Program.Add(t, "tsugo.match.summary", "table", "string", Summary);
            Program.Add(t, "tsugo.combination.find", "list:long long string", "string", Find);
        }
    }
}
#endif
