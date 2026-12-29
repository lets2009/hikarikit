using System;
using System.Collections.Generic;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Ranking
{
    /// <summary>ABC 分析（ranking.abc.*）</summary>
    public static class Abc
    {
        private static readonly string[] Known = { "a", "b", "edge", "digits", "mode" };

        /// <summary>spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数。誤りは !INVALID@名前</summary>
        private static BigInteger Pct2(Spec sp, string name)
        {
            Dec d = Scaled.SDec(sp, name);
            if (d.Sc > 2) throw Fail.Invalid(name, "小数点以下は 2 桁までです", RankingErrorCodes.PercentTooManyDecimals);
            return d.M * Num.Pow10(2 - d.Sc);
        }

        private static BigInteger Pct2Arg(string s)
        {
            Dec d = Scaled.ParseDec(s);
            if (d.Sc > 2) throw Fail.Invalid(null, "小数点以下は 2 桁までです", RankingErrorCodes.PercentTooManyDecimals);
            return d.M * Num.Pow10(2 - d.Sc);
        }

        /// <summary>ABC 分類。spec は a・b（境目の %。必須）・edge（0/1）・digits・mode。結果は 順位・名前・金額・構成比・累積構成比・区分</summary>
        public static IList<string[]> Classify(IList<string[]> table, string spec)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                Spec sp = Spec.Parse(spec, Known, new[] { "a", "b" });
                BigInteger a100 = Pct2(sp, "a");
                BigInteger b100 = Pct2(sp, "b");
                if (!(a100.Sign > 0 && a100 < b100 && b100 <= 10000)) throw Fail.Invalid("b", "境目は 0 < a < b <= 100 です", RankingErrorCodes.BadAbcBoundary);
                long edge = sp.IntOr("edge", 0, 0, 1);
                int d = (int)sp.IntOr("digits", 2, 0, Scaled.DigFrac);
                int m = (int)sp.IntOr("mode", 1, 0, 3);
                int S;
                var xs = Rank.ColDec(table, 1, out S);
                foreach (BigInteger x in xs) if (x.Sign < 0) throw Fail.Invalid(null, "金額が負です", RankingErrorCodes.NegativeAmount);
                var res = new List<string[]>();
                if (table.Count == 0) return res;
                BigInteger total = BigInteger.Zero;
                foreach (BigInteger x in xs) total += x;
                if (total.IsZero) throw Fail.Invalid(null, "合計が 0 です", RankingErrorCodes.TotalZero);
                List<int> idx = Rank.OrderIdx(xs, 0);
                BigInteger cum = BigInteger.Zero;
                int rk = 0;
                foreach (int i in idx)
                {
                    rk++;
                    BigInteger before = cum;
                    cum += xs[i];
                    BigInteger rf = edge == 0 ? cum : before;
                    BigInteger lhs = rf * 10000;
                    string cls;
                    if (edge == 0) cls = lhs <= a100 * total ? "A" : (lhs <= b100 * total ? "B" : "C");
                    else cls = lhs < a100 * total ? "A" : (lhs < b100 * total ? "B" : "C");
                    BigInteger share = Scaled.ScaledDiv(xs[i] * 100, total, 0, d, m);
                    BigInteger cs = Scaled.ScaledDiv(cum * 100, total, 0, d, m);
                    res.Add(new[] { rk.ToString(System.Globalization.CultureInfo.InvariantCulture), table[i][0], Scaled.FmtDec(xs[i], S),
                        Scaled.FmtDec(share, d), Scaled.FmtDec(cs, d), cls });
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RankingErrorCodes.LookAbcClassify, new object[] { table, spec }))
            {
                throw;
            }
        }

        /// <summary>classify の結果を A・B・C ごとに集計する（件数・金額・構成比）。合計 0 なら null</summary>
        public static IList<string[]> Summary(IList<string[]> result, long digits, long mode)
        {
            try
            {
                Scaled.NeedRows(result.Count);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                int S;
                var xs = Rank.ColDec(result, 2, out S);
                foreach (string[] r in result)
                    if (r.Length < 6 || (r[5] != "A" && r[5] != "B" && r[5] != "C"))
                        throw Fail.Invalid(null, "classify の結果の形ではありません", RankingErrorCodes.BadClassifyResult);
                var cnt = new Dictionary<string, int> { { "A", 0 }, { "B", 0 }, { "C", 0 } };
                var amt = new Dictionary<string, BigInteger> { { "A", BigInteger.Zero }, { "B", BigInteger.Zero }, { "C", BigInteger.Zero } };
                BigInteger total = BigInteger.Zero;
                for (int i = 0; i < result.Count; i++)
                {
                    string c = result[i][5];
                    cnt[c]++;
                    amt[c] += xs[i];
                    total += xs[i];
                }
                if (total.IsZero) return null;
                var res = new List<string[]>();
                foreach (string c in new[] { "A", "B", "C" })
                    res.Add(new[] { c, cnt[c].ToString(System.Globalization.CultureInfo.InvariantCulture), Scaled.FmtAns(amt[c], S),
                        Scaled.FmtDec(Scaled.ScaledDiv(amt[c] * 100, total, 0, d, m), d) });
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RankingErrorCodes.LookAbcSummary, new object[] { result, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>累積構成比が pct % に達するまでの件数（金額の大きい順）。合計 0 なら null</summary>
        public static int? ParetoCount(IList<string> values, string pct)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                BigInteger p = Pct2Arg(pct);
                if (!(p.Sign > 0 && p <= 10000)) throw Fail.Invalid(null, "累積構成比は 0 より大きく 100 以下です", RankingErrorCodes.BadParetoPercent);
                foreach (BigInteger x in xs) if (x.Sign < 0) throw Fail.Invalid(null, "金額が負です", RankingErrorCodes.NegativeAmount);
                BigInteger total = BigInteger.Zero;
                foreach (BigInteger x in xs) total += x;
                if (total.IsZero) return null;
                var sorted = new List<BigInteger>(xs);
                sorted.Sort((a, b) => b.CompareTo(a));
                BigInteger cum = BigInteger.Zero;
                for (int k = 0; k < sorted.Count; k++)
                {
                    cum += sorted[k];
                    if (cum * 10000 >= p * total) return k + 1;
                }
                return xs.Count;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RankingErrorCodes.LookAbcParetoCount, new object[] { values, pct }))
            {
                throw;
            }
        }
    }
}
