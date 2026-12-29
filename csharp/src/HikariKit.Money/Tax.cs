using System;
using System.Collections.Generic;
using System.Globalization;

namespace MileageTechno.HikariKit.Money
{
    /// <summary>
    /// 消費税と端数処理。すべて long（円）で計算し、decimal・double は使わない。
    /// 金額の絶対値は 1,000 兆円未満（10^15 未満）、税率は 0〜100（%）の整数。範囲外は <see cref="HikariKitMoneyException"/>。
    /// </summary>
    public static class Tax
    {
        /// <summary>扱う金額の絶対値の上限（この値未満）</summary>
        public const long Limit = 1000000000000000L;

        /// <summary>端数処理の番号（0〜3）から <see cref="Rounding"/> を得る。範囲外は例外</summary>
        public static Rounding RoundingOfCode(int code)
        {
            if (code < 0 || code > 3)
            {
                throw new HikariKitMoneyException("端数処理の番号が不正です: " + code.ToString(CultureInfo.InvariantCulture), ComErrorCodes.BadEnum);
            }
            return (Rounding)code;
        }

        /// <summary>numerator / denominator を端数処理して整数にする（denominator は正）</summary>
        public static long Round(long numerator, long denominator, Rounding mode)
        {
            try
            {
                if (denominator <= 0)
                {
                    throw new HikariKitMoneyException("割る数は正にしてください", MoneyErrorCodes.DenominatorNotPositive);
                }
                if (numerator == long.MinValue)
                {
                    throw new HikariKitMoneyException("範囲外です", ComErrorCodes.Int64Min);
                }
                long a = numerator < 0 ? -numerator : numerator;
                long q = a / denominator;
                long r = a % denominator;
                bool up;
                switch (mode)
                {
                    case Rounding.Down:
                        up = false;
                        break;
                    case Rounding.Up:
                        up = r > 0;
                        break;
                    case Rounding.HalfUp:
                        up = r >= denominator - r; // 2r >= d（桁あふれしない書き方）
                        break;
                    case Rounding.HalfEven:
                        up = r > denominator - r || (r == denominator - r && q % 2 == 1);
                        break;
                    default:
                        throw new HikariKitMoneyException("端数処理の指定が不正です: " + ((int)mode).ToString(CultureInfo.InvariantCulture), ComErrorCodes.BadEnum);
                }
                long v = up ? q + 1 : q;
                return numerator < 0 ? -v : v;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MoneyErrorCodes.LookTaxRound, new object[] { numerator, denominator, mode }))
            {
                throw;
            }
        }

        /// <summary>税抜金額の消費税（外税）</summary>
        public static long TaxOfNet(long net, int rate, Rounding mode)
        {
            try
            {
                CheckAmount(net);
                CheckRate(rate);
                return Round(net * rate, 100, mode);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MoneyErrorCodes.LookTaxTaxOfNet, new object[] { net, rate, mode }))
            {
                throw;
            }
        }

        /// <summary>税抜 → 税込</summary>
        public static long GrossOfNet(long net, int rate, Rounding mode)
        {
            try
            {
                return net + TaxOfNet(net, rate, mode);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MoneyErrorCodes.LookTaxGrossOfNet, new object[] { net, rate, mode }))
            {
                throw;
            }
        }

        /// <summary>税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値</summary>
        public static long TaxInGross(long gross, int rate, Rounding mode)
        {
            try
            {
                CheckAmount(gross);
                CheckRate(rate);
                return Round(gross * rate, 100 + rate, mode);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MoneyErrorCodes.LookTaxTaxInGross, new object[] { gross, rate, mode }))
            {
                throw;
            }
        }

        /// <summary>税込 → 税抜</summary>
        public static long NetOfGross(long gross, int rate, Rounding mode)
        {
            try
            {
                return gross - TaxInGross(gross, rate, mode);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MoneyErrorCodes.LookTaxNetOfGross, new object[] { gross, rate, mode }))
            {
                throw;
            }
        }

        // ---- インボイス ------------------------------------------------------

        /// <summary>明細 1 行（税率と金額）</summary>
        public sealed class Line
        {
            /// <summary>明細を作る</summary>
            public Line(int rate, long amount)
            {
                Rate = rate;
                Amount = amount;
            }

            /// <summary>税率（%）</summary>
            public int Rate { get; }

            /// <summary>金額</summary>
            public long Amount { get; }
        }

        /// <summary>税率ごとの合計</summary>
        public sealed class RateTotal
        {
            internal RateTotal(int rate, long net, long tax, long gross)
            {
                Rate = rate;
                Net = net;
                Tax = tax;
                Gross = gross;
            }

            /// <summary>税率（%）</summary>
            public int Rate { get; }

            /// <summary>税抜の合計</summary>
            public long Net { get; }

            /// <summary>消費税</summary>
            public long Tax { get; }

            /// <summary>税込の合計</summary>
            public long Gross { get; }
        }

        /// <summary>
        /// インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
        /// </summary>
        /// <param name="lines">明細（税率と金額）</param>
        /// <param name="inclusive">true なら明細の金額は税込、false なら税抜</param>
        /// <param name="mode">端数処理</param>
        /// <returns>税率の大きい順の合計（10% → 8% → …）</returns>
        public static IList<RateTotal> Invoice(IEnumerable<Line> lines, bool inclusive, Rounding mode)
        {
            try
            {
                // 1 行 1,000 兆円未満なので 9,000 行まではあふれない
                var totals = new SortedDictionary<int, long>(Comparer<int>.Create((x, y) => y.CompareTo(x)));
                foreach (Line l in lines)
                {
                    CheckAmount(l.Amount);
                    CheckRate(l.Rate);
                    long cur;
                    totals.TryGetValue(l.Rate, out cur);
                    totals[l.Rate] = cur + l.Amount;
                }
                var result = new List<RateTotal>();
                foreach (KeyValuePair<int, long> e in totals)
                {
                    int rate = e.Key;
                    long t = e.Value;
                    if (inclusive)
                    {
                        long tax = TaxInGross(t, rate, mode);
                        result.Add(new RateTotal(rate, t - tax, tax, t));
                    }
                    else
                    {
                        long tax = TaxOfNet(t, rate, mode);
                        result.Add(new RateTotal(rate, t, tax, t + tax));
                    }
                }
                return result;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MoneyErrorCodes.LookTaxInvoice, new object[] { lines, inclusive, mode }))
            {
                throw;
            }
        }

        internal static void CheckAmount(long a)
        {
            if (a <= -Limit || a >= Limit)
            {
                throw new HikariKitMoneyException("金額が範囲外です（絶対値 1,000 兆円未満）", MoneyErrorCodes.AmountOutOfRange);
            }
        }

        internal static void CheckRate(int rate)
        {
            if (rate < 0 || rate > 100)
            {
                throw new HikariKitMoneyException("税率が範囲外です（0〜100）", MoneyErrorCodes.RateOutOfRange);
            }
        }
    }
}
