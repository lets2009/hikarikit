using System;
using System.Collections.Generic;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Ratio
{
    /// <summary>時系列（ratio.series.*）</summary>
    public static class Series
    {
        /// <summary>移動平均。window は窓（1〜100000）。partial 0: 窓がそろうまで空・1: 足りない分は短い窓で</summary>
        public static IList<string> MovingAverage(IList<string> values, long window, long partial, long digits, long mode)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                if (window < 1 || window > Scaled.NMax) throw Fail.Invalid(null, "窓は 1〜100000 です", RatioErrorCodes.BadWindow);
                int pt = Rate.NeedFlag(partial);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                var pre = new List<BigInteger> { BigInteger.Zero };
                foreach (BigInteger x in xs) pre.Add(pre[pre.Count - 1] + x);
                var res = new List<string>();
                for (int i = 0; i < xs.Count; i++)
                {
                    long lo = Math.Max(0, i - window + 1);
                    long cnt = i - lo + 1;
                    if (cnt < window && pt == 0) res.Add("");
                    else res.Add(Scaled.FmtDec(Scaled.DivRound(pre[i + 1] - pre[(int)lo], cnt, d - S, m), d));
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RatioErrorCodes.LookSeriesMovingAverage, new object[] { values, window, partial, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>累計</summary>
        public static IList<string> Cumulative(IList<string> values)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                var res = new List<string>();
                BigInteger t = BigInteger.Zero;
                foreach (BigInteger x in xs)
                {
                    t += x;
                    res.Add(Scaled.FmtAns(t, S));
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RatioErrorCodes.LookSeriesCumulative, new object[] { values }))
            {
                throw;
            }
        }

        /// <summary>累計構成比（%）。合計 0 なら null</summary>
        public static IList<string> CumulativeShare(IList<string> values, long digits, long mode)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                var res = new List<string>();
                if (xs.Count == 0) return res;
                BigInteger total = Rate.Sum(xs);
                if (total.IsZero) return null;
                BigInteger t = BigInteger.Zero;
                foreach (BigInteger x in xs)
                {
                    t += x;
                    res.Add(Scaled.FmtDec(Rate.DecRatio(t, S, total, S, 100, d, m), d));
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RatioErrorCodes.LookSeriesCumulativeShare, new object[] { values, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>指数（基準の位置の値を 100 とする）。基準が 0 なら null</summary>
        public static IList<string> Index(IList<string> values, long basePos, long digits, long mode)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                if (basePos < 1) throw Fail.Invalid(null, "基準の位置は 1 以上です", RatioErrorCodes.BadBasePosition);
                int d = Scaled.PDigits(digits), m = Scaled.PMode(mode);
                if (basePos > xs.Count) throw Fail.Invalid(null, "基準の位置が件数を超えています", RatioErrorCodes.BadBasePosition);
                BigInteger bs = xs[(int)basePos - 1];
                if (bs.IsZero) return null;
                var res = new List<string>();
                foreach (BigInteger x in xs) res.Add(Scaled.FmtDec(Rate.DecRatio(x, S, bs, S, 100, d, m), d));
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, RatioErrorCodes.LookSeriesIndex, new object[] { values, basePos, digits, mode }))
            {
                throw;
            }
        }
    }
}
