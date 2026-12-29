using System;
using System.Collections.Generic;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Ratio
{
    /// <summary>割合・伸び率（ratio.rate.*）。小数は文字列で受け渡す</summary>
    public static class Rate
    {
        private static readonly int[] Units = { 100, 1000, 1 };

        /// <summary>(mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0</summary>
        internal static BigInteger DecRatio(BigInteger mn, int sn, BigInteger md, int sd, BigInteger factor, int d, int mode)
        {
            BigInteger num = mn * factor;
            BigInteger den = md;
            if (den.Sign < 0)
            {
                num = -num;
                den = -den;
            }
            return Scaled.DivRound(num, den, d + sd - sn, mode);
        }

        internal static List<BigInteger> ColDec(IList<string[]> rows, int c, out int S)
        {
            var ps = new List<Dec>();
            foreach (string[] r in rows)
            {
                if (r.Length <= c) throw Fail.Invalid(null, "行の列が足りません", RatioErrorCodes.RowTooShort);
                ps.Add(Scaled.ParseDec(r[c]));
            }
            S = 0;
            var res = new List<BigInteger>();
            if (ps.Count == 0) return res;
            foreach (Dec d in ps) if (d.Sc > S) S = d.Sc;
            foreach (Dec d in ps) res.Add(Scaled.Rescale(d.M, d.Sc, S));
            return res;
        }

        internal static int NeedFlag(long v)
        {
            if (v < 0 || v > 1) throw Fail.Invalid(null, "0 か 1 です", ComErrorCodes.BadEnum);
            return (int)v;
        }

        private static bool AllDigits(string s)
        {
            return Num.IsAsciiDigits(s);
        }

        /// <summary>期の書き方（年 YYYY か 年月 YYYY-MM）→ (種類, 番号)</summary>
        private static long[] SeriesKey(string s)
        {
            if (s.Length == 4 && AllDigits(s))
            {
                long y = long.Parse(s, System.Globalization.CultureInfo.InvariantCulture);
                if (y < 1) throw Fail.Range("0000 年は扱えません", RatioErrorCodes.YearZero);
                return new long[] { 0, y };
            }
            if (s.Length == 7 && s[4] == '-' && AllDigits(s.Substring(0, 4)) && AllDigits(s.Substring(5)))
            {
                long y = long.Parse(s.Substring(0, 4), System.Globalization.CultureInfo.InvariantCulture);
                long mo = long.Parse(s.Substring(5), System.Globalization.CultureInfo.InvariantCulture);
                if (mo < 1 || mo > 12) throw Fail.Invalid(null, "月が不正です", RatioErrorCodes.BadPeriodMonth);
                if (y < 1) throw Fail.Range("0000 年は扱えません", RatioErrorCodes.YearZero);
                return new long[] { 1, y * 12 + mo - 1 };
            }
            throw Fail.Invalid(null, "期の書き方が不正です", RatioErrorCodes.BadPeriodText);
        }

        /// <summary>割合（unit 0: %・1: ‰・2: 倍）。分母が 0 なら null</summary>
        public static string Percent(string numer, string denom, long unit, long digits, long mode)
        {
            try
            {
                Dec n = Scaled.ParseDec(numer);
                Dec dd = Scaled.ParseDec(denom);
                if (unit < 0 || unit > 2) throw Fail.Invalid(null, "単位は 0〜2 です", ComErrorCodes.BadEnum);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                if (dd.M.IsZero) return null;
                return Scaled.FmtDec(DecRatio(n.M, n.Sc, dd.M, dd.Sc, Units[unit], d, m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RatioErrorCodes.LookRatePercent, new object[] { numer, denom, unit, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>構成比（%）。合計 0 なら null</summary>
        public static IList<string> Share(IList<string> values, long digits, long mode)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                var res = new List<string>();
                if (xs.Count == 0) return res;
                BigInteger total = Sum(xs);
                if (total.IsZero) return null;
                foreach (BigInteger x in xs) res.Add(Scaled.FmtDec(DecRatio(x, S, total, S, 100, d, m), d));
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RatioErrorCodes.LookRateShare, new object[] { values, digits, mode }))
            {
                throw;
            }
        }

        internal static BigInteger Sum(IEnumerable<BigInteger> xs)
        {
            BigInteger t = BigInteger.Zero;
            foreach (BigInteger x in xs) t += x;
            return t;
        }

        /// <summary>構成比（%）を、合計がちょうど 100 になるように最大剰余法で配る。合計 0 なら null</summary>
        public static IList<string> ShareFit(IList<string> values, long digits)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                int d = Scaled.PDigits(digits);
                foreach (BigInteger x in xs) if (x.Sign < 0) throw Fail.Invalid(null, "値が負です", RatioErrorCodes.NegativeValue);
                var res = new List<string>();
                if (xs.Count == 0) return res;
                BigInteger total = Sum(xs);
                if (total.IsZero) return null;
                BigInteger u = 100 * Scaled.Pow10(d);
                var fl = new List<BigInteger>();
                var rem = new List<BigInteger>();
                foreach (BigInteger x in xs)
                {
                    BigInteger r;
                    BigInteger q = BigInteger.DivRem(x * u, total, out r);
                    fl.Add(q);
                    rem.Add(r);
                }
                BigInteger left = u - Sum(fl);
                var order = new List<int>();
                for (int i = 0; i < xs.Count; i++) order.Add(i);
                order.Sort((a, b) => { int c = rem[b].CompareTo(rem[a]); return c != 0 ? c : a.CompareTo(b); });
                for (int j = 0; j < order.Count && j < left; j++) fl[order[j]] += 1;
                foreach (BigInteger v in fl) res.Add(Scaled.FmtDec(v, d));
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RatioErrorCodes.LookRateShareFit, new object[] { values, digits }))
            {
                throw;
            }
        }

        /// <summary>伸び率（%）。前期が 0 なら null</summary>
        public static string Growth(string current, string previous, long digits, long mode)
        {
            try
            {
                Dec cu = Scaled.ParseDec(current);
                Dec pr = Scaled.ParseDec(previous);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                int s = Math.Max(cu.Sc, pr.Sc);
                BigInteger c = Scaled.Rescale(cu.M, cu.Sc, s), p = Scaled.Rescale(pr.M, pr.Sc, s);
                if (p.IsZero) return null;
                return Scaled.FmtDec(DecRatio(c - p, s, BigInteger.Abs(p), s, 100, d, m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RatioErrorCodes.LookRateGrowth, new object[] { current, previous, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>達成率（%）。cap（上限。空文字は上限なし）。目標が 0 なら null</summary>
        public static string Achievement(string actual, string target, string cap, long digits, long mode)
        {
            try
            {
                Dec a = Scaled.ParseDec(actual);
                Dec t = Scaled.ParseDec(target);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                BigInteger? capv = null;
                if (cap != "")
                {
                    Dec c = Scaled.ParseDec(cap);
                    if (c.M.Sign < 0) throw Fail.Invalid(null, "上限が負です", RatioErrorCodes.NegativeValue);
                    capv = Scaled.DivRoundNock(c.M, 1, d - c.Sc, m);
                }
                if (a.M.Sign < 0 || t.M.Sign < 0) throw Fail.Invalid(null, "実績・目標が負です", RatioErrorCodes.NegativeValue);
                if (t.M.IsZero) return null;
                BigInteger v = DecRatio(a.M, a.Sc, t.M, t.Sc, 100, d, m);
                if (capv.HasValue && v > capv.Value) v = capv.Value;
                return Scaled.FmtAns(v, d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RatioErrorCodes.LookRateAchievement, new object[] { actual, target, cap, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>寄与度（%）。kind 0: 前期の合計に対して・1: 増減の合計に対して。分母 0 なら null</summary>
        public static IList<string> Contribution(IList<string> current, IList<string> previous, long kind, long digits, long mode)
        {
            try
            {
                int sc, sp;
                var cs = Scaled.ParseDlist(current, out sc);
                var ps = Scaled.ParseDlist(previous, out sp);
                int k = NeedFlag(kind);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                if (cs.Count != ps.Count) throw Fail.Invalid(null, "件数が違います", RatioErrorCodes.CountMismatch);
                var res = new List<string>();
                if (cs.Count == 0) return res;
                int s = Math.Max(sc, sp);
                var cs2 = Scaled.Realign(cs, sc, s);
                var ps2 = Scaled.Realign(ps, sp, s);
                BigInteger cAll = Sum(cs2), pAll = Sum(ps2);
                BigInteger den = k == 0 ? pAll : cAll - pAll;
                if (den.IsZero) return null;
                for (int i = 0; i < cs2.Count; i++) res.Add(Scaled.FmtDec(DecRatio(cs2[i] - ps2[i], s, den, s, 100, d, m), d));
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RatioErrorCodes.LookRateContribution, new object[] { current, previous, kind, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>前年同期比などの系列。表は 期・値（期は YYYY か YYYY-MM）。lag は何期前と比べるか（1〜1200）</summary>
        public static IList<string[]> SeriesChange(IList<string[]> table, long lag, long digits, long mode)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                if (lag < 1 || lag > 1200) throw Fail.Invalid(null, "期数は 1〜1200 です", RatioErrorCodes.BadLag);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                foreach (string[] r in table)
                    if (r.Length < 2) throw Fail.Invalid(null, "行の列が足りません", RatioErrorCodes.RowTooShort);
                var keys = new List<long[]>();
                foreach (string[] r in table) keys.Add(SeriesKey(r[0]));
                int S;
                var xs = ColDec(table, 1, out S);
                var res = new List<string[]>();
                if (table.Count == 0) return res;
                long kind0 = keys[0][0];
                foreach (long[] k in keys) if (k[0] != kind0) throw Fail.Invalid(null, "期の書き方がそろっていません", RatioErrorCodes.PeriodStyleMixed);
                var pos = new Dictionary<long, BigInteger>();
                for (int i = 0; i < keys.Count; i++)
                {
                    if (pos.ContainsKey(keys[i][1])) throw Fail.Invalid(null, "同じ期が 2 回あります", RatioErrorCodes.DuplicatePeriod);
                    pos[keys[i][1]] = xs[i];
                }
                for (int i = 0; i < table.Count; i++)
                {
                    BigInteger x = xs[i];
                    BigInteger bs;
                    if (!pos.TryGetValue(keys[i][1] - lag, out bs))
                        res.Add(new[] { table[i][0], Scaled.FmtDec(x, S), "", "", "" });
                    else if (bs.IsZero)
                        res.Add(new[] { table[i][0], Scaled.FmtDec(x, S), Scaled.FmtDec(bs, S), "", "" });
                    else
                    {
                        BigInteger ratio = DecRatio(x, S, bs, S, 100, d, m);
                        BigInteger growth = DecRatio(x - bs, S, BigInteger.Abs(bs), S, 100, d, m);
                        res.Add(new[] { table[i][0], Scaled.FmtDec(x, S), Scaled.FmtDec(bs, S), Scaled.FmtDec(ratio, d), Scaled.FmtDec(growth, d) });
                    }
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RatioErrorCodes.LookRateSeriesChange, new object[] { table, lag, digits, mode }))
            {
                throw;
            }
        }
    }
}
