using System;
using System.Collections.Generic;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Ranking
{
    /// <summary>順位づけ（ranking.rank.*）。小数は文字列で受け渡す</summary>
    public static class Rank
    {
        /// <summary>表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID</summary>
        internal static List<BigInteger> ColDec(IList<string[]> rows, int c, out int S)
        {
            var ps = new List<Dec>();
            foreach (string[] r in rows)
            {
                if (r.Length <= c) throw Fail.Invalid(null, "行の列が足りません", RankingErrorCodes.RowTooShort);
                ps.Add(Scaled.ParseDec(r[c]));
            }
            S = 0;
            var res = new List<BigInteger>();
            if (ps.Count == 0) return res;
            foreach (Dec d in ps) if (d.Sc > S) S = d.Sc;
            foreach (Dec d in ps) res.Add(Scaled.Rescale(d.M, d.Sc, S));
            return res;
        }

        internal static int Need01(long v)
        {
            if (v < 0 || v > 1) throw Fail.Invalid(null, "0 か 1 です", ComErrorCodes.BadEnum);
            return (int)v;
        }

        private static int NeedTies(long v)
        {
            if (v < 0 || v > 3) throw Fail.Invalid(null, "同順位の付け方は 0〜3 です", ComErrorCodes.BadEnum);
            return (int)v;
        }

        /// <summary>順位づけの並び（順位 1 が先頭）。同じ値は入力の順</summary>
        internal static List<int> OrderIdx(IList<BigInteger> xs, int order)
        {
            var idx = new List<int>();
            for (int i = 0; i < xs.Count; i++) idx.Add(i);
            if (order == 0)
                idx.Sort((a, b) => { int c = xs[b].CompareTo(xs[a]); return c != 0 ? c : a.CompareTo(b); });
            else
                idx.Sort((a, b) => { int c = xs[a].CompareTo(xs[b]); return c != 0 ? c : a.CompareTo(b); });
            return idx;
        }

        /// <summary>各要素の順位（文字列）を入力の順に返す</summary>
        private static string[] Ranks(IList<BigInteger> xs, int order, int ties, out List<int> idxOut)
        {
            List<int> idx = OrderIdx(xs, order);
            var outp = new string[xs.Count];
            int pos = 0, dense = 0;
            while (pos < idx.Count)
            {
                int q = pos;
                while (q < idx.Count && xs[idx[q]] == xs[idx[pos]]) q++;
                dense++;
                int k = q - pos;
                for (int t = pos; t < q; t++)
                {
                    string r;
                    if (ties == 0) r = (pos + 1).ToString(System.Globalization.CultureInfo.InvariantCulture);
                    else if (ties == 1) r = dense.ToString(System.Globalization.CultureInfo.InvariantCulture);
                    else if (ties == 2)
                    {
                        long v2 = 2L * (pos + 1) + k - 1;
                        r = (v2 / 2).ToString(System.Globalization.CultureInfo.InvariantCulture) + "." + (v2 % 2 != 0 ? "5" : "0");
                    }
                    else r = (t + 1).ToString(System.Globalization.CultureInfo.InvariantCulture);
                    outp[idx[t]] = r;
                }
                pos = q;
            }
            idxOut = idx;
            return outp;
        }

        /// <summary>n·Σ(x−x0)² − (Σ(x−x0))² と Σ(x−x0)</summary>
        private static BigInteger Ss(IList<BigInteger> xs, out BigInteger tt)
        {
            int n = xs.Count;
            BigInteger t = BigInteger.Zero, q = BigInteger.Zero;
            foreach (BigInteger x in xs)
            {
                BigInteger r = x - xs[0];
                t += r;
                q += r * r;
            }
            tt = t;
            return n * q - t * t;
        }

        /// <summary>順位（入力の順に返す）。order 0: 大きい順・1: 小さい順。ties 0: 競技順位・1: 密な順位・2: 平均順位・3: 入力順</summary>
        public static IList<string> RankOf(IList<string> values, long order, long ties)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                int o = Need01(order), t = NeedTies(ties);
                List<int> idx;
                return Ranks(xs, o, t, out idx);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RankingErrorCodes.LookRankRank, new object[] { values, order, ties }))
            {
                throw;
            }
        }

        /// <summary>表（名前・値）に順位を付けて、順位の順に返す</summary>
        public static IList<string[]> RankTable(IList<string[]> table, long order, long ties)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                int o = Need01(order), t = NeedTies(ties);
                int S;
                var xs = ColDec(table, 1, out S);
                List<int> idx;
                string[] rk = Ranks(xs, o, t, out idx);
                var res = new List<string[]>();
                foreach (int i in idx) res.Add(new[] { table[i][0], table[i][1], rk[i] });
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RankingErrorCodes.LookRankRankTable, new object[] { table, order, ties }))
            {
                throw;
            }
        }

        /// <summary>上位 n 件（withTies なら同順位を含める）</summary>
        public static IList<string[]> TopN(IList<string[]> table, long n, long order, bool withTies)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                if (n < 0) throw Fail.Invalid(null, "件数が負です", RankingErrorCodes.TopNNegative);
                if (n > Scaled.NMax) throw Fail.Range("件数が多すぎます", RankingErrorCodes.TopNTooLarge);
                int o = Need01(order);
                int S;
                var xs = ColDec(table, 1, out S);
                List<int> idx;
                string[] rk = Ranks(xs, o, 0, out idx);
                var res = new List<string[]>();
                if (n == 0 || table.Count == 0) return res;
                int cut = (int)Math.Min(n, idx.Count);
                if (withTies)
                    while (cut < idx.Count && xs[idx[cut]] == xs[idx[cut - 1]]) cut++;
                for (int j = 0; j < cut; j++) res.Add(new[] { rk[idx[j]], table[idx[j]][0], table[idx[j]][1] });
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RankingErrorCodes.LookRankTopN, new object[] { table, n, order, withTies }))
            {
                throw;
            }
        }

        /// <summary>百分位順位（値より小さい要素の割合 %）。値が一覧に無い・2 件未満は null</summary>
        public static string PercentRank(IList<string> values, string value, long digits, long mode)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                Dec v = Scaled.ParseDec(value);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                int S2 = Math.Max(S, v.Sc);
                var xs2 = Scaled.Realign(xs, S, S2);
                BigInteger v2 = Scaled.Rescale(v.M, v.Sc, S2);
                int n = xs2.Count;
                if (n < 2 || !xs2.Contains(v2)) return null;
                int less = 0;
                foreach (BigInteger x in xs2) if (x < v2) less++;
                return Scaled.FmtDec(Scaled.ScaledDiv((BigInteger)less * 100, n - 1, 0, d, m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RankingErrorCodes.LookRankPercentRank, new object[] { values, value, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>偏差値（平均 50・標準偏差 10。母集団）</summary>
        public static IList<string> DeviationScore(IList<string> values, long digits, long mode)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                int n = xs.Count;
                var res = new List<string>();
                if (n == 0) return res;
                BigInteger tt;
                BigInteger w = Ss(xs, out tt);
                BigInteger bas = 50 * Scaled.Pow10(d);
                foreach (BigInteger x in xs)
                {
                    if (w.IsZero)
                    {
                        res.Add(Scaled.FmtDec(bas, d));
                        continue;
                    }
                    BigInteger dev = n * (x - xs[0]) - tt;
                    BigInteger v = Scaled.SqrtRatioRound(dev * dev, w, d + 1, m);
                    res.Add(Scaled.FmtAns(bas + (dev.Sign < 0 ? -v : v), d));
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RankingErrorCodes.LookRankDeviationScore, new object[] { values, digits, mode }))
            {
                throw;
            }
        }
    }
}
