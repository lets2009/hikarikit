using System;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Allocate
{
    /// <summary>単価・掛け率・値引き・利益率・値入率。金額は整数（円）。小数の文字列は全体 18 桁・小数点以下 9 桁まで（超えたら !RANGE）。端数処理は一度だけ</summary>
    public static class Price
    {
        /// <summary>単価（小数の文字列）× 数量（小数の文字列）= 金額（円）。rounding: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型</summary>
        public static long LineTotal(string unitPrice, string quantity, int rounding)
        {
            try
            {
                AllocCore.CheckEnum(rounding, 4);
                int sp, sq;
                BigInteger p = AllocCore.ParseDec(unitPrice, out sp);
                BigInteger q = AllocCore.ParseDec(quantity, out sq);
                return (long)AllocCore.AmountOk(Num.RoundDiv(p * q, Num.Pow10(sp + sq), rounding));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookPriceLineTotal, new object[] { unitPrice, quantity, rounding }))
            {
                throw;
            }
        }

        /// <summary>金額 × 掛け率（% の小数。7 掛けは 70）。rate は 0 以上、負は !INVALID</summary>
        public static long ApplyRate(long amount, string rate, int rounding)
        {
            try
            {
                AllocCore.CheckEnum(rounding, 4);
                Num.CheckLongArg(amount);
                int s;
                BigInteger r = AllocCore.ParseDec(rate, out s);
                if (r.Sign < 0) throw Fail.Invalid(null, "掛け率が負です", AllocateErrorCodes.NegativeValue);
                AllocCore.AmountOk(amount);
                return (long)AllocCore.AmountOk(Num.RoundDiv(amount * r, 100 * Num.Pow10(s), rounding));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookPriceApplyRate, new object[] { amount, rate, rounding }))
            {
                throw;
            }
        }

        /// <summary>値引き後の金額。kind 0 率（0〜100）・kind 1 額（整数で 0〜金額）</summary>
        public static long Discount(long amount, int kind, string value, int rounding)
        {
            try
            {
                AllocCore.CheckEnum(kind, 2);
                AllocCore.CheckEnum(rounding, 4);
                Num.CheckLongArg(amount);
                int s;
                BigInteger v = AllocCore.ParseDec(value, out s);
                if (amount < 0 || v.Sign < 0) throw Fail.Invalid(null, "金額・値が負です", AllocateErrorCodes.NegativeValue);
                bool haveD = false;
                BigInteger d = BigInteger.Zero;
                if (kind == 0)
                {
                    if (v > 100 * Num.Pow10(s)) throw Fail.Invalid(null, "率が 100 を超えています", AllocateErrorCodes.DiscountRateOver100);
                }
                else
                {
                    if (s != 0 || v > amount) throw Fail.Invalid(null, "値引きの額が不正です", AllocateErrorCodes.DiscountAmountInvalid);
                    d = v;
                    haveD = true;
                }
                AllocCore.AmountOk(amount);
                if (!haveD) d = Num.RoundDiv(amount * v, 100 * Num.Pow10(s), rounding);
                return (long)(amount - d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookPriceDiscount, new object[] { amount, kind, value, rounding }))
            {
                throw;
            }
        }

        /// <summary>利益率（%）→ 値入率（%）。利益率 100 以上は !INVALID（負は可）。結果は小数点以下 scale 桁（0〜9）の文字列</summary>
        public static string MarginToMarkup(string margin, int scale, int rounding)
        {
            try
            {
                AllocCore.CheckEnum(rounding, 4);
                int s;
                BigInteger m = AllocCore.ParseDec(margin, out s);
                if (scale < 0 || scale > 9 || m >= 100 * Num.Pow10(s)) throw Fail.Invalid(null, "桁数・利益率が不正です", AllocateErrorCodes.MarginInvalid);
                return AllocCore.FmtDecChecked(Num.RoundDiv(100 * m * Num.Pow10(scale), 100 * Num.Pow10(s) - m, rounding), scale);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookPriceMarginToMarkup, new object[] { margin, scale, rounding }))
            {
                throw;
            }
        }

        /// <summary>値入率（%）→ 利益率（%）。値入率が −100 以下は !INVALID</summary>
        public static string MarkupToMargin(string markup, int scale, int rounding)
        {
            try
            {
                AllocCore.CheckEnum(rounding, 4);
                int s;
                BigInteger u = AllocCore.ParseDec(markup, out s);
                if (scale < 0 || scale > 9 || 100 * Num.Pow10(s) + u <= 0) throw Fail.Invalid(null, "桁数・値入率が不正です", AllocateErrorCodes.MarkupInvalid);
                return AllocCore.FmtDecChecked(Num.RoundDiv(100 * u * Num.Pow10(scale), 100 * Num.Pow10(s) + u, rounding), scale);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookPriceMarkupToMargin, new object[] { markup, scale, rounding }))
            {
                throw;
            }
        }

        /// <summary>原価 → 売価。kind 0 利益率（100 以上は !INVALID）・kind 1 値入率（−100 以下は !INVALID）。cost は 0 以上・10^15 未満、結果も 10^15 未満</summary>
        public static long PriceFromCost(long cost, int kind, string percent, int rounding)
        {
            try
            {
                AllocCore.CheckEnum(kind, 2);
                AllocCore.CheckEnum(rounding, 4);
                Num.CheckLongArg(cost);
                int s;
                BigInteger p = AllocCore.ParseDec(percent, out s);
                BigInteger one = 100 * Num.Pow10(s);
                if (cost < 0) throw Fail.Invalid(null, "原価が負です", AllocateErrorCodes.NegativeValue);
                if (kind == 0 && p >= one) throw Fail.Invalid(null, "利益率が 100 以上です", AllocateErrorCodes.MarginInvalid);
                if (kind == 1 && one + p <= 0) throw Fail.Invalid(null, "値入率が −100 以下です", AllocateErrorCodes.MarkupInvalid);
                AllocCore.AmountOk(cost);
                BigInteger v;
                if (kind == 0) v = Num.RoundDiv(new BigInteger(cost) * one, one - p, rounding);
                else v = Num.RoundDiv(new BigInteger(cost) * (one + p), one, rounding);
                return (long)AllocCore.AmountOk(v);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookPricePriceFromCost, new object[] { cost, kind, percent, rounding }))
            {
                throw;
            }
        }
    }
}
