using System;
using System.Collections.Generic;
using System.Linq;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Stats
{
    /// <summary>基本の統計（stats.basic.*）。値の一覧は小数の文字列のリスト（空のリストは 0 件）。値が無いときは null</summary>
    public static class StatsCalc
    {
        private static Dictionary<BigInteger, int> ModeCounts(List<BigInteger> xs)
        {
            var cnt = new Dictionary<BigInteger, int>();
            foreach (BigInteger x in xs)
            {
                int c;
                cnt.TryGetValue(x, out c);
                cnt[x] = c + 1;
            }
            return cnt;
        }

        /// <summary>昇順の ys の p=a/b 分位を有理数 (分子, 分母) で返す。方法 1〜9 は Hyndman &amp; Fan (1996)</summary>
        private static BigInteger[] QuantileRat(List<BigInteger> ys, BigInteger a, BigInteger b, int method)
        {
            int n = ys.Count;
            Func<BigInteger, BigInteger> X = k =>
            {
                if (k < 1) return ys[0];
                if (k > n) return ys[n - 1];
                return ys[(int)k - 1];
            };
            if (method == 1)
            {
                BigInteger j1 = Num.FloorDiv(n * a + b - 1, b);
                return new[] { X(j1), BigInteger.One };
            }
            if (method == 2)
            {
                BigInteger na2 = n * a;
                if (Num.FloorMod(na2, b).IsZero)
                {
                    BigInteger j2 = Num.FloorDiv(na2, b);
                    return new[] { X(j2) + X(j2 + 1), new BigInteger(2) };
                }
                return new[] { X(Num.FloorDiv(na2 + b - 1, b)), BigInteger.One };
            }
            if (method == 3)
            {
                BigInteger H3 = 2 * n * a - b;
                BigInteger D2 = 2 * b;
                BigInteger j3 = Num.FloorDiv(H3, D2);
                BigInteger r3 = Num.FloorMod(H3, D2);
                bool gamma0 = r3.IsZero && Num.FloorMod(j3, 2).IsZero;
                return new[] { gamma0 ? X(j3) : X(j3 + 1), BigInteger.One };
            }
            BigInteger na = n * a;
            BigInteger H, Dn;
            if (method == 4) { H = na; Dn = b; }
            else if (method == 5) { H = 2 * na + b; Dn = 2 * b; }
            else if (method == 6) { H = (n + 1) * a; Dn = b; }
            else if (method == 7) { H = (n - 1) * a + b; Dn = b; }
            else if (method == 8) { H = (3 * n + 1) * a + b; Dn = 3 * b; }
            else { H = (8 * n + 2) * a + 3 * b; Dn = 8 * b; }
            BigInteger j = Num.FloorDiv(H, Dn);
            BigInteger r = Num.FloorMod(H, Dn);
            return new[] { X(j) * (Dn - r) + X(j + 1) * r, Dn };
        }

        /// <summary>分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ (分子, 分母)</summary>
        private static BigInteger[] ParseP(string p)
        {
            Dec d = Scaled.ParseDec(p);
            if (d.Sc > 4 || d.M.Sign < 0 || d.M > Num.Pow10(d.Sc)) throw Fail.Invalid(null, "位置は 0〜1（小数点以下 4 桁まで）です", StatsErrorCodes.BadQuantilePosition);
            return new[] { d.M, Num.Pow10(d.Sc) };
        }

        private static int NeedMethod(long method)
        {
            if (method < 1 || method > 9) throw Fail.Invalid(null, "方法は 1〜9 です", ComErrorCodes.BadEnum);
            return (int)method;
        }

        private static int NeedFlag(long v)
        {
            if (v < 0 || v > 1) throw Fail.Invalid(null, "0 か 1 です", ComErrorCodes.BadEnum);
            return (int)v;
        }

        /// <summary>n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）。n² × 分散（母集団）に等しい</summary>
        private static BigInteger Ss(List<BigInteger> xs)
        {
            int n = xs.Count;
            BigInteger t = BigInteger.Zero, q = BigInteger.Zero;
            foreach (BigInteger x in xs)
            {
                BigInteger r = x - xs[0];
                t += r;
                q += r * r;
            }
            return n * q - t * t;
        }

        private static BigInteger VarDen(int n, int kind)
        {
            return kind == 0 ? (BigInteger)n * n : (BigInteger)n * (n - 1);
        }

        private static BigInteger Sum(List<BigInteger> xs)
        {
            BigInteger s = BigInteger.Zero;
            foreach (BigInteger x in xs) s += x;
            return s;
        }

        private static BigInteger Min(List<BigInteger> xs)
        {
            BigInteger m = xs[0];
            foreach (BigInteger x in xs) if (x < m) m = x;
            return m;
        }

        private static BigInteger Max(List<BigInteger> xs)
        {
            BigInteger m = xs[0];
            foreach (BigInteger x in xs) if (x > m) m = x;
            return m;
        }

        /// <summary>件数</summary>
        public static int Count(IList<string> values)
        {
            try
            {
                int S;
                return Scaled.ParseDlist(values, out S).Count;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicCount, new object[] { values }))
            {
                throw;
            }
        }

        /// <summary>合計（答えが 64 ビットに入らなければ !RANGE）</summary>
        public static string Sum(IList<string> values)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                return Scaled.FmtAns(Sum(xs), S);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicSum, new object[] { values }))
            {
                throw;
            }
        }

        /// <summary>最小（空なら null）</summary>
        public static string Min(IList<string> values)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                return xs.Count > 0 ? Scaled.FmtDec(Min(xs), S) : null;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicMin, new object[] { values }))
            {
                throw;
            }
        }

        /// <summary>最大（空なら null）</summary>
        public static string Max(IList<string> values)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                return xs.Count > 0 ? Scaled.FmtDec(Max(xs), S) : null;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicMax, new object[] { values }))
            {
                throw;
            }
        }

        /// <summary>範囲（最大 − 最小。空なら null）</summary>
        public static string Range(IList<string> values)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                return xs.Count > 0 ? Scaled.FmtDec(Max(xs) - Min(xs), S) : null;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicRange, new object[] { values }))
            {
                throw;
            }
        }

        /// <summary>平均（空なら null）</summary>
        public static string Mean(IList<string> values, long digits, long mode)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                if (xs.Count == 0) return null;
                return Scaled.FmtDec(Scaled.ScaledDiv(Sum(xs), xs.Count, S, d, m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicMean, new object[] { values, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>中央値（空なら null）</summary>
        public static string Median(IList<string> values, long digits, long mode)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                if (xs.Count == 0) return null;
                xs.Sort();
                int n = xs.Count;
                if (n % 2 == 1) return Scaled.FmtDec(Scaled.ScaledDiv(xs[n / 2], 1, S, d, m), d);
                return Scaled.FmtDec(Scaled.ScaledDiv(xs[n / 2 - 1] + xs[n / 2], 2, S, d, m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicMedian, new object[] { values, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>最頻値（tie 0: 小さい方・1: 大きい方）。全部 1 回ずつなら null</summary>
        public static string Mode(IList<string> values, long tie)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                int t = NeedFlag(tie);
                if (xs.Count == 0) return null;
                var cnt = ModeCounts(xs);
                int mx = cnt.Values.Max();
                if (mx == 1) return null;
                var cands = cnt.Where(kv => kv.Value == mx).Select(kv => kv.Key).ToList();
                cands.Sort();
                return Scaled.FmtDec(t == 0 ? cands[0] : cands[cands.Count - 1], S);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicMode, new object[] { values, tie }))
            {
                throw;
            }
        }

        /// <summary>最頻値の全部（昇順）。全部 1 回ずつなら null</summary>
        public static IList<string> Modes(IList<string> values)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                if (xs.Count == 0) return null;
                var cnt = ModeCounts(xs);
                int mx = cnt.Values.Max();
                if (mx == 1) return null;
                var cands = cnt.Where(kv => kv.Value == mx).Select(kv => kv.Key).ToList();
                cands.Sort();
                return cands.Select(k => Scaled.FmtDec(k, S)).ToList();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicModes, new object[] { values }))
            {
                throw;
            }
        }

        /// <summary>分位（p は 0〜1 の小数・方法 1〜9）</summary>
        public static string Quantile(IList<string> values, string p, long method, long digits, long mode)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                BigInteger[] pr = ParseP(p);
                int meth = NeedMethod(method);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                if (xs.Count == 0) return null;
                xs.Sort();
                BigInteger[] q = QuantileRat(xs, pr[0], pr[1], meth);
                return Scaled.FmtDec(Scaled.ScaledDiv(q[0], q[1], S, d, m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicQuantile, new object[] { values, p, method, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>四分位範囲</summary>
        public static string Iqr(IList<string> values, long method, long digits, long mode)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                int meth = NeedMethod(method);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                if (xs.Count == 0) return null;
                xs.Sort();
                BigInteger[] a = QuantileRat(xs, 1, 4, meth);
                BigInteger[] b = QuantileRat(xs, 3, 4, meth);
                return Scaled.FmtDec(Scaled.ScaledDiv(b[0] * a[1] - a[0] * b[1], a[1] * b[1], S, d, m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicIqr, new object[] { values, method, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>分散（kind 0: 母集団・1: 標本）</summary>
        public static string Variance(IList<string> values, long kind, long digits, long mode)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                int k = NeedFlag(kind);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                int n = xs.Count;
                if (n == 0 || (k == 1 && n < 2)) return null;
                BigInteger w = Ss(xs);
                return Scaled.FmtDec(Scaled.ScaledDiv(w, VarDen(n, k), 2 * S, d, m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicVariance, new object[] { values, kind, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>標準偏差</summary>
        public static string Stddev(IList<string> values, long kind, long digits, long mode)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                int k = NeedFlag(kind);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                int n = xs.Count;
                if (n == 0 || (k == 1 && n < 2)) return null;
                BigInteger w = Ss(xs);
                return Scaled.FmtDec(Scaled.SqrtRatioRound(w, VarDen(n, k) * Scaled.Pow10(2 * S), d, m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicStddev, new object[] { values, kind, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>共分散</summary>
        public static string Covariance(IList<string> xsIn, IList<string> ysIn, long kind, long digits, long mode)
        {
            try
            {
                int sx, sy;
                var xs = Scaled.ParseDlist(xsIn, out sx);
                var ys = Scaled.ParseDlist(ysIn, out sy);
                int k = NeedFlag(kind);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                if (xs.Count != ys.Count) throw Fail.Invalid(null, "件数が違います", StatsErrorCodes.CountMismatch);
                int n = xs.Count;
                if (n == 0 || (k == 1 && n < 2)) return null;
                BigInteger tx = BigInteger.Zero, ty = BigInteger.Zero, q = BigInteger.Zero;
                for (int i = 0; i < n; i++)
                {
                    BigInteger rx = xs[i] - xs[0], ry = ys[i] - ys[0];
                    tx += rx;
                    ty += ry;
                    q += rx * ry;
                }
                return Scaled.FmtDec(Scaled.ScaledDiv(n * q - tx * ty, VarDen(n, k), sx + sy, d, m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicCovariance, new object[] { xsIn, ysIn, kind, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>加重平均</summary>
        public static string WeightedMean(IList<string> values, IList<string> weights, long digits, long mode)
        {
            try
            {
                int sx, sw;
                var xs = Scaled.ParseDlist(values, out sx);
                var ws = Scaled.ParseDlist(weights, out sw);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                if (xs.Count != ws.Count) throw Fail.Invalid(null, "件数が違います", StatsErrorCodes.CountMismatch);
                if (ws.Any(w => w.Sign < 0)) throw Fail.Invalid(null, "重みが負です", StatsErrorCodes.NegativeWeight);
                if (xs.Count == 0) return null;
                BigInteger num = BigInteger.Zero;
                for (int i = 0; i < xs.Count; i++) num += xs[i] * ws[i];
                BigInteger tw = Sum(ws);
                if (tw.IsZero) return null;
                return Scaled.FmtDec(Scaled.ScaledDiv(num, tw, sx, d, m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicWeightedMean, new object[] { values, weights, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>平方根（整数の開平。浮動小数点を使わない）</summary>
        public static string Sqrt(string value, long digits, long mode)
        {
            try
            {
                Dec v = Scaled.ParseDec(value);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                if (v.M.Sign < 0) throw Fail.Invalid(null, "負の値の平方根です", BizcoreErrorCodes.NegativeSqrt);
                return Scaled.FmtDec(Scaled.SqrtRatioRound(v.M, Scaled.Pow10(v.Sc), d, m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicSqrt, new object[] { value, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>桁数をそろえる（端数処理）</summary>
        public static string Round(string value, long digits, long mode)
        {
            try
            {
                Dec v = Scaled.ParseDec(value);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                if (d >= v.Sc) return Scaled.FmtDec(Scaled.Ck(v.M * Scaled.Pow10(d - v.Sc)), d);
                return Scaled.FmtDec(Num.RoundDiv(v.M, Scaled.Pow10(v.Sc - d), m), d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, StatsErrorCodes.LookBasicRound, new object[] { value, digits, mode }))
            {
                throw;
            }
        }
    }
}
