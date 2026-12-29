using System;
using System.Collections.Generic;
using System.Linq;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Report
{
    /// <summary>キーが変わる所（report.break.*）</summary>
    public static class Break
    {
        private static readonly string[] BreakKnown = new[] { "keys", "sum", "grand", "labelcol", "single", "detail", "g" }
            .Concat(Enumerable.Range(1, ReportCommon.KeyMax).Select(i => "s" + i)).ToArray();
        private static readonly string[] RunKnown = { "keys", "sum" };

        /// <summary>キーが変わるところに小計の行・最後に合計の行を差し込む。行の先頭に種類（D 明細・S1〜S8 小計・G 合計）を付ける</summary>
        public static IList<string[]> InsertTotals(IList<string[]> table, string spec)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                IList<string[]> rows = table;
                Spec sp = Spec.Parse(spec, BreakKnown);
                List<int> keys = ReportCommon.Cols(ReportCommon.GetOr(sp, "keys", ""), "keys");
                List<int> sums = ReportCommon.Cols(ReportCommon.GetOr(sp, "sum", ""), "sum");
                long grand = sp.IntOr("grand", 1, 0, 1);
                long single = sp.IntOr("single", 1, 0, 1);
                long detail = sp.IntOr("detail", 1, 0, 1);
                int labelcol = 0;
                if (sp.Has("labelcol"))
                {
                    List<int> lcs = ReportCommon.Cols(sp.Get("labelcol"), "labelcol");
                    if (lcs.Count != 1) throw Fail.Invalid("labelcol", "labelcol は列 1 つです", ReportErrorCodes.BadLabelColumn);
                    labelcol = lcs[0];
                }
                if (keys.Count > ReportCommon.KeyMax) throw Fail.Invalid("keys", "キーは 8 つまでです", ReportErrorCodes.TooManyKeys);
                if (keys.Intersect(sums).Any()) throw Fail.Invalid("sum", "キーの列は合計できません", ReportErrorCodes.SumKeyOverlap);
                if (labelcol != 0 && (keys.Contains(labelcol) || sums.Contains(labelcol)))
                    throw Fail.Invalid("labelcol", "見出しの列がキー・合計の列と重なっています", ReportErrorCodes.BadLabelColumn);
                int nKeys = keys.Count;
                var labels = new Dictionary<int, string>();
                for (int j = 1; j <= nKeys; j++) labels[j] = ReportCommon.GetOr(sp, "s" + j, "小計");
                string glabel = ReportCommon.GetOr(sp, "g", "合計");
                foreach (string name in sp.Names)
                    if (name.StartsWith("s", StringComparison.Ordinal) && ReportCommon.Digits(name.Substring(1))
                        && BigInteger.Parse(name.Substring(1), System.Globalization.CultureInfo.InvariantCulture) > nKeys)
                        throw Fail.Invalid(name, "キーの数より大きい段の見出しです", ReportErrorCodes.BadLevelLabel);
                int w = ReportCommon.Rect(rows);
                var all = new List<int>(keys);
                all.AddRange(sums);
                if (labelcol != 0) all.Add(labelcol);
                foreach (int c in all) if (c > w) throw Fail.Invalid(null, "列番号が列数を超えています", ReportErrorCodes.ColumnOutOfTable);
                var res = new List<string[]>();
                if (rows.Count == 0) return res;
                var sc = new Dictionary<int, int>();
                var xs = new Dictionary<int, List<BigInteger>>();
                foreach (int c in sums)
                {
                    int S;
                    xs[c] = ReportCommon.ColValues(rows, c, out S);
                    sc[c] = S;
                }
                List<int> lv = ReportCommon.Levels(rows, keys);
                int n = rows.Count;
                var acc = new Dictionary<int, BigInteger>[nKeys + 1];
                for (int i = 0; i <= nKeys; i++) acc[i] = NewAcc(sums);
                var cnt = new int[nKeys + 1];

                Func<int, int, string[]> totalRow = (level, iLast) =>
                {
                    var row = new string[w];
                    for (int i = 0; i < w; i++) row[i] = "";
                    for (int j = 0; j < level; j++) row[keys[j] - 1] = rows[iLast][keys[j] - 1];
                    foreach (int c in sums) row[c - 1] = Scaled.FmtAns(acc[level][c], sc[c]);
                    if (labelcol != 0) row[labelcol - 1] = level >= 1 ? labels[level] : glabel;
                    var o = new string[w + 1];
                    o[0] = level >= 1 ? "S" + level : "G";
                    Array.Copy(row, 0, o, 1, w);
                    return o;
                };
                Action<int, int> close = (levelFrom, iLast) =>
                {
                    for (int lev = nKeys; lev >= levelFrom; lev--)
                    {
                        if (cnt[lev] >= 2 || single == 1) res.Add(totalRow(lev, iLast));
                        acc[lev] = NewAcc(sums);
                        cnt[lev] = 0;
                    }
                };
                for (int i = 0; i < n; i++)
                {
                    if (i > 0 && lv[i] > 0) close(lv[i], i - 1);
                    if (detail == 1)
                    {
                        var d = new string[rows[i].Length + 1];
                        d[0] = "D";
                        Array.Copy(rows[i], 0, d, 1, rows[i].Length);
                        res.Add(d);
                    }
                    for (int lev = 0; lev <= nKeys; lev++)
                    {
                        foreach (int c in sums) acc[lev][c] += xs[c][i];
                        cnt[lev]++;
                    }
                }
                close(1, n - 1);
                if (grand == 1) res.Add(totalRow(0, n - 1));
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReportErrorCodes.LookBreakInsertTotals, new object[] { table, spec }))
            {
                throw;
            }
        }

        private static Dictionary<int, BigInteger> NewAcc(List<int> sums)
        {
            var d = new Dictionary<int, BigInteger>();
            foreach (int c in sums) d[c] = BigInteger.Zero;
            return d;
        }

        /// <summary>各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）</summary>
        public static IList<long> BreakLevels(IList<string[]> table, string keys)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                List<int> ks = ReportCommon.Cols(keys, "keys");
                if (ks.Count > ReportCommon.KeyMax) throw Fail.Invalid("keys", "キーは 8 つまでです", ReportErrorCodes.TooManyKeys);
                int w = ReportCommon.Rect(table);
                if (ks.Any(k => k > w)) throw Fail.Invalid(null, "列番号が列数を超えています", ReportErrorCodes.ColumnOutOfTable);
                return ReportCommon.Levels(table, ks).Select(x => (long)x).ToList();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReportErrorCodes.LookBreakBreakLevels, new object[] { table, keys }))
            {
                throw;
            }
        }

        /// <summary>キーが変わるたびにリセットする累計</summary>
        public static IList<string> RunningTotal(IList<string[]> table, string spec)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                Spec sp = Spec.Parse(spec, RunKnown);
                List<int> keys = ReportCommon.Cols(ReportCommon.GetOr(sp, "keys", ""), "keys");
                List<int> sc = ReportCommon.Cols(ReportCommon.GetOr(sp, "sum", ""), "sum");
                if (sc.Count != 1) throw Fail.Invalid("sum", "sum は列 1 つです", ReportErrorCodes.BadSumCount);
                if (keys.Count > ReportCommon.KeyMax) throw Fail.Invalid("keys", "キーは 8 つまでです", ReportErrorCodes.TooManyKeys);
                int w = ReportCommon.Rect(table);
                if (keys.Concat(sc).Any(k => k > w)) throw Fail.Invalid(null, "列番号が列数を超えています", ReportErrorCodes.ColumnOutOfTable);
                var res = new List<string>();   // 空の表は列番号の検査（w = 0）で弾かれるので、ここでは表は 1 行以上
                int S;
                List<BigInteger> xs = ReportCommon.ColValues(table, sc[0], out S);
                List<int> lv = ReportCommon.Levels(table, keys);
                BigInteger t = BigInteger.Zero;
                for (int i = 0; i < xs.Count; i++)
                {
                    if (lv[i] > 0) t = BigInteger.Zero;
                    t += xs[i];
                    res.Add(Scaled.FmtAns(t, S));
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReportErrorCodes.LookBreakRunningTotal, new object[] { table, spec }))
            {
                throw;
            }
        }
    }
}
