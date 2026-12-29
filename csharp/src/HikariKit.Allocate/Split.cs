using System;
using System.Collections.Generic;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Money;

namespace MileageTechno.HikariKit.Allocate
{
    /// <summary>按分・均等割り・値引きの配分・消費税の明細への戻し。金額は整数（円）</summary>
    public static class Split
    {
        private const int RemainderModes = 4;

        private static List<BigInteger> SplitAbs(BigInteger total, IList<long> w, int mode)
        {
            BigInteger s = AllocCore.Sum(w);
            int n = w.Count;
            var pos = new List<int>();
            for (int i = 0; i < n; i++) if (w[i] > 0) pos.Add(i);
            var shares = new List<BigInteger>();
            if (mode == 3)
            {
                BigInteger sum3 = BigInteger.Zero;
                for (int i = 0; i < n; i++)
                {
                    BigInteger v = Num.RoundDiv(total * w[i], s, 1);
                    shares.Add(v);
                    sum3 += v;
                }
                int last = pos[pos.Count - 1];
                shares[last] += total - sum3;
                if (shares[last].Sign < 0) throw Fail.Range("調整した値が負になります", AllocateErrorCodes.AdjustedNegative);
                return shares;
            }
            BigInteger sumd = BigInteger.Zero;
            for (int i = 0; i < n; i++)
            {
                BigInteger v = Num.FloorDiv(total * w[i], s);
                shares.Add(v);
                sumd += v;
            }
            BigInteger rem = total - sumd;
            if (mode == 0)
            {
                var order = new List<int>(pos);
                var rems = new Dictionary<int, BigInteger>();
                foreach (int i in order) rems[i] = Num.FloorMod(total * w[i], s);
                order.Sort((x, y) =>
                {
                    int c = rems[y].CompareTo(rems[x]);
                    return c != 0 ? c : x.CompareTo(y);
                });
                for (int k = 0; k < order.Count && k < rem; k++) shares[order[k]] += 1;
            }
            else if (mode == 1) shares[pos[0]] += rem;
            else shares[pos[pos.Count - 1]] += rem;
            return shares;
        }

        private static List<long> ByRatioInner(long total, IList<long> weights, int mode)
        {
            AllocCore.CheckEnum(mode, RemainderModes);
            if (weights.Count == 0 || AllocCore.AnyNegative(weights) || AllocCore.Sum(weights).IsZero) throw Fail.Invalid(null, "重みが不正です", AllocateErrorCodes.WeightsInvalid);
            AllocCore.AmountOk(total);
            if (AllocCore.Sum(weights) >= AllocCore.AmountLimit) throw Fail.Range("重みの合計が範囲の外です", AllocateErrorCodes.SumOutOfRange);
            List<BigInteger> sh = SplitAbs(BigInteger.Abs(total), weights, mode);
            var res = new List<long>();
            foreach (BigInteger x in sh) res.Add((long)(total < 0 ? BigInteger.Negate(x) : x));
            return res;
        }

        /// <summary>total を重み（0 以上の整数の一覧）の比で配る。remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整。重みが空・負・合計 0 は !INVALID、範囲の外は !RANGE</summary>
        public static List<long> ByRatio(long total, IList<long> weights, int remainder)
        {
            try
            {
                AllocCore.CheckEnum(remainder, RemainderModes);
                Num.CheckLongArg(total);
                AllocCore.CheckLongs(weights);
                AllocCore.NeedItems(weights);
                return ByRatioInner(total, weights, remainder);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookSplitByRatio, new object[] { total, weights, remainder }))
            {
                throw;
            }
        }

        /// <summary>total を n 等分する。remainder: 0 先頭から 1 円ずつ・1 最後から 1 円ずつ・2 先頭にまとめる・3 最後にまとめる</summary>
        public static List<long> Equal(long total, int n, int remainder)
        {
            try
            {
                AllocCore.CheckEnum(remainder, 4);
                Num.CheckLongArg(total);
                if (n < 1) throw Fail.Invalid(null, "人数が 1 未満です", AllocateErrorCodes.PeopleLessThan1);
                AllocCore.AmountOk(total);
                if (n > 1000) throw Fail.Range("人数が多すぎます", AllocateErrorCodes.PeopleTooMany);
                long a = total < 0 ? -total : total;
                long q = a / n, r = a % n;
                var outl = new List<long>();
                for (int i = 0; i < n; i++) outl.Add(q);
                if (remainder == 0) { for (int i = 0; i < r; i++) outl[i] += 1; }
                else if (remainder == 1) { for (int i = 0; i < r; i++) outl[n - 1 - i] += 1; }
                else if (remainder == 2) outl[0] += r;
                else outl[n - 1] += r;
                if (total < 0) for (int i = 0; i < n; i++) outl[i] = -outl[i];
                return outl;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookSplitEqual, new object[] { total, n, remainder }))
            {
                throw;
            }
        }

        /// <summary>明細ごとの値引き額（行ごと）を返す（tsuhan が使う内部 API）。どの行も 0 以上・行の金額以下で、合計は discount に一致する。範囲の上限は見ない</summary>
        public static List<long> DiscountShares(IList<long> amounts, long discount, int remainder)
        {
            AllocCore.CheckEnum(remainder, RemainderModes);
            AllocCore.CheckLongs(amounts);
            Num.CheckLongArg(discount);
            if (amounts.Count == 0 || AllocCore.AnyNegative(amounts) || discount < 0 || discount > AllocCore.Sum(amounts))
                throw Fail.Invalid(null, "明細・値引きが不正です", AllocateErrorCodes.LinesDiscountInvalid);
            return DiscountSharesInner(amounts, discount, remainder);
        }

        /// <summary>明細ごとの値引きの配分。値引きの合計を明細の金額の比で配り、値引き後の金額を返す</summary>
        public static List<long> Discount(IList<long> amounts, long discountAmount, int remainder)
        {
            try
            {
                AllocCore.CheckEnum(remainder, RemainderModes);
                AllocCore.CheckLongs(amounts);
                Num.CheckLongArg(discountAmount);
                AllocCore.NeedItems(amounts);
                if (amounts.Count == 0 || AllocCore.AnyNegative(amounts) || discountAmount < 0 || discountAmount > AllocCore.Sum(amounts))
                    throw Fail.Invalid(null, "明細・値引きが不正です", AllocateErrorCodes.LinesDiscountInvalid);
                if (discountAmount == 0) return new List<long>(amounts);
                AllocCore.AmountOk(discountAmount);
                if (AllocCore.Sum(amounts) >= AllocCore.AmountLimit) throw Fail.Range("明細の合計が範囲の外です", AllocateErrorCodes.SumOutOfRange);
                List<long> sh = DiscountSharesInner(amounts, discountAmount, remainder);
                var res = new List<long>();
                for (int i = 0; i < sh.Count; i++) res.Add(amounts[i] - sh[i]);
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookSplitDiscount, new object[] { amounts, discountAmount, remainder }))
            {
                throw;
            }
        }

        /// <summary>税抜の合計に 1 回だけ消費税を計算し、その税を明細の税抜金額の比で配る。行は [税抜, 消費税, 税込]（文字列）</summary>
        public static List<string[]> TaxToLines(IList<long> nets, int rate, int rounding, int remainder)
        {
            try
            {
                AllocCore.CheckEnum(rounding, 4);
                AllocCore.CheckEnum(remainder, RemainderModes);
                AllocCore.CheckLongs(nets);
                AllocCore.NeedItems(nets);
                if (nets.Count == 0 || AllocCore.AnyNegative(nets) || rate < 0 || rate > 100) throw Fail.Invalid(null, "明細・税率が不正です", AllocateErrorCodes.LinesTaxInvalid);
                BigInteger total = AllocCore.Sum(nets);
                AllocCore.AmountOk(total);
                long tax = Tax.TaxOfNet((long)total, rate, (Rounding)rounding);
                List<long> sh;
                if (total.Sign > 0) sh = ByRatioInner(tax, nets, remainder);
                else
                {
                    sh = new List<long>();
                    for (int i = 0; i < nets.Count; i++) sh.Add(0);
                }
                var res = new List<string[]>();
                for (int i = 0; i < nets.Count; i++)
                    res.Add(new[] { Num.Str(nets[i]), Num.Str(sh[i]), Num.Str(new BigInteger(nets[i]) + sh[i]) });
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookSplitTaxToLines, new object[] { nets, rate, rounding, remainder }))
            {
                throw;
            }
        }

        private static List<long> DiscountSharesInner(IList<long> amounts, long disc, int mode)
        {
            int n = amounts.Count;
            BigInteger total = AllocCore.Sum(amounts);
            var zero = new List<long>();
            for (int i = 0; i < n; i++) zero.Add(0);
            if (disc == 0 || total.IsZero) return zero;
            var sh = new BigInteger[n];
            BigInteger d = disc;
            if (mode == 3)
            {
                BigInteger sum = BigInteger.Zero;
                for (int i = 0; i < n; i++)
                {
                    sh[i] = Num.RoundDiv(d * amounts[i], total, 1);
                    sum += sh[i];
                }
                BigInteger carry = d - sum;
                for (int i = n - 1; i >= 0; i--)
                {
                    BigInteger v = sh[i] + carry;
                    BigInteger c = v < 0 ? BigInteger.Zero : v;
                    if (c > amounts[i]) c = amounts[i];
                    sh[i] = c;
                    carry = v - c;
                }
            }
            else
            {
                BigInteger sum = BigInteger.Zero;
                for (int i = 0; i < n; i++)
                {
                    sh[i] = Num.FloorDiv(d * amounts[i], total);
                    sum += sh[i];
                }
                BigInteger rem = d - sum;
                if (mode == 0)
                {
                    var order = new List<int>();
                    var rems = new BigInteger[n];
                    for (int i = 0; i < n; i++)
                    {
                        if (amounts[i] > 0) order.Add(i);
                        rems[i] = Num.FloorMod(d * amounts[i], total);
                    }
                    order.Sort((x, y) =>
                    {
                        int c = rems[y].CompareTo(rems[x]);
                        return c != 0 ? c : x.CompareTo(y);
                    });
                    for (int k = 0; k < order.Count && k < rem; k++) sh[order[k]] += 1;
                }
                else
                {
                    for (int k = 0; k < n; k++)
                    {
                        int i = mode == 1 ? k : n - 1 - k;
                        BigInteger take = BigInteger.Min(rem, amounts[i] - sh[i]);
                        sh[i] += take;
                        rem -= take;
                    }
                }
            }
            var res = new List<long>();
            for (int i = 0; i < n; i++) res.Add((long)sh[i]);
            return res;
        }
    }
}
