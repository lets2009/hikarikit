using System;
using System.Collections.Generic;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Allocate
{
    /// <summary>加重平均の単価・在庫単価（移動平均法・総平均法）。数量は小数点以下 3 桁まで（内部は 1000 倍の整数）</summary>
    public static class Average
    {
        private const int QtyScale = 3;

        private sealed class Row
        {
            public char Kind;
            public BigInteger Q;
            public BigInteger A;
        }

        private static BigInteger Qty(string cell)
        {
            int s;
            BigInteger q = AllocCore.ParseDec(cell, out s);
            if (s > QtyScale) throw Fail.Invalid(null, "数量は小数点以下 3 桁までです", AllocateErrorCodes.QtyTooManyDecimals);
            q *= Num.Pow10(QtyScale - s);
            if (q.Sign < 0) throw Fail.Invalid(null, "数量が負です", AllocateErrorCodes.NegativeValue);
            return q;
        }

        private static BigInteger Amt(string cell)
        {
            int s;
            BigInteger a = AllocCore.ParseDec(cell, out s);
            if (s != 0 || a.Sign < 0) throw Fail.Invalid(null, "金額は 0 以上の整数です", AllocateErrorCodes.AmountNotNonnegInteger);
            return a;
        }

        private static List<Row> Rows(IList<string[]> rows, bool onlyIn)
        {
            if (rows.Count == 0) throw Fail.Invalid(null, "表が空です", AllocateErrorCodes.TableEmpty);
            var outl = new List<Row>();
            foreach (string[] r in rows)
            {
                if (r.Length == 3 && r[0] == "I")
                {
                    BigInteger q = Qty(r[1]);
                    BigInteger a = Amt(r[2]);
                    if (q.Sign <= 0) throw Fail.Invalid(null, "数量が 0 以下です", AllocateErrorCodes.QtyNotPositive);
                    outl.Add(new Row { Kind = 'I', Q = q, A = a });
                }
                else if (r.Length == 2 && r[0] == "O" && !onlyIn)
                {
                    BigInteger q = Qty(r[1]);
                    if (q.Sign <= 0) throw Fail.Invalid(null, "数量が 0 以下です", AllocateErrorCodes.QtyNotPositive);
                    outl.Add(new Row { Kind = 'O', Q = q, A = BigInteger.Zero });
                }
                else throw Fail.Invalid(null, "受払の行の形が不正です", AllocateErrorCodes.BadLedgerRow);
            }
            return outl;
        }

        private static BigInteger PriceOf(BigInteger a, BigInteger q, int ps, int mode)
        {
            return q.Sign > 0 ? Num.RoundDiv(a * Num.Pow10(ps + QtyScale), q, mode) : BigInteger.Zero;
        }

        private static BigInteger Pay(BigInteger qOut, BigInteger qAll, BigInteger aAll, BigInteger price, int ps, int mode)
        {
            if (qOut == qAll) return aAll;
            return BigInteger.Min(aAll, Num.RoundDiv(qOut * price, Num.Pow10(ps + QtyScale), mode));
        }

        /// <summary>Σ(単価×数量) ÷ Σ数量。単価・数量は小数の文字列の一覧（全体 12 桁・小数点以下 6 桁まで）で同じ件数・0 以上。途中は 128 ビットを超えるので多倍長で計算する</summary>
        public static string Weighted(IList<string> prices, IList<string> quantities, int scale, int rounding)
        {
            try
            {
                AllocCore.CheckEnum(rounding, 4);
                int[] fp, fq;
                BigInteger[] pr = AllocCore.ParseDecList(prices, out fp, 12, 6);
                BigInteger[] qs = AllocCore.ParseDecList(quantities, out fq, 12, 6);
                if (pr.Length == 0 || pr.Length != qs.Length || scale < 0 || scale > 6) throw Fail.Invalid(null, "件数・桁数が不正です", AllocateErrorCodes.WeightedArgsInvalid);
                foreach (BigInteger p in pr) if (p.Sign < 0) throw Fail.Invalid(null, "負の単価・数量です", AllocateErrorCodes.NegativeValue);
                foreach (BigInteger q in qs) if (q.Sign < 0) throw Fail.Invalid(null, "負の単価・数量です", AllocateErrorCodes.NegativeValue);
                int sp = 0, sq = 0;
                foreach (int s in fp) if (s > sp) sp = s;
                foreach (int s in fq) if (s > sq) sq = s;
                BigInteger sumQ = BigInteger.Zero, num = BigInteger.Zero;
                for (int i = 0; i < pr.Length; i++)
                {
                    BigInteger p = pr[i] * Num.Pow10(sp - fp[i]);
                    BigInteger q = qs[i] * Num.Pow10(sq - fq[i]);
                    sumQ += q;
                    num += p * q;
                }
                if (sumQ.IsZero) throw Fail.Invalid(null, "数量の合計が 0 です", AllocateErrorCodes.QtyTotalZero);
                return AllocCore.FmtDecChecked(Num.RoundDiv(num * Num.Pow10(scale), sumQ * Num.Pow10(sp), rounding), scale);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookAverageWeighted, new object[] { prices, quantities, scale, rounding }))
            {
                throw;
            }
        }

        /// <summary>移動平均法の在庫の推移。rows は ["I", 数量, 受入金額]・["O", 数量] の表。各行は [在庫数量, 在庫金額, 平均単価, 払出金額]（文字列）</summary>
        public static List<string[]> Moving(IList<string[]> rows, int priceScale, int rounding)
        {
            try
            {
                AllocCore.CheckEnum(rounding, 4);
                AllocCore.NeedItems(rows);
                int ps = priceScale;
                if (ps < 0 || ps > 6) throw Fail.Invalid(null, "平均単価の桁数が不正です", AllocateErrorCodes.PriceScaleOutOfRange);
                List<Row> rs = Rows(rows, false);
                BigInteger Q = BigInteger.Zero, A = BigInteger.Zero, price = BigInteger.Zero;
                var outl = new List<string[]>();
                foreach (Row r in rs)
                {
                    BigInteger pay = BigInteger.Zero;
                    if (r.Kind == 'I')
                    {
                        Q += r.Q;
                        A += r.A;
                        price = PriceOf(A, Q, ps, rounding);
                    }
                    else
                    {
                        if (r.Q > Q) throw Fail.Invalid(null, "在庫より多い払出です", AllocateErrorCodes.IssueMoreThanStock);
                        pay = Pay(r.Q, Q, A, price, ps, rounding);
                        Q -= r.Q;
                        A -= pay;
                        if (Q.IsZero) price = BigInteger.Zero;
                    }
                    if (Q >= AllocCore.AmountLimit || A >= AllocCore.AmountLimit || price >= AllocCore.FixedLimit)
                        throw Fail.Range("在庫が範囲の外です", AllocateErrorCodes.StockOutOfRange);
                    outl.Add(new[] { Decimals.Format(Q, QtyScale), Num.Str(A), Decimals.Format(price, ps), Num.Str(pay) });
                }
                return outl;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookAverageMoving, new object[] { rows, priceScale, rounding }))
            {
                throw;
            }
        }

        /// <summary>総平均法。rows は ["I", 数量, 金額] の表（期首の繰越も I）。結果は [平均単価, 払出金額, 期末数量, 期末金額]（文字列）</summary>
        public static List<string> Total(IList<string[]> rows, string issueQty, int priceScale, int rounding)
        {
            try
            {
                AllocCore.CheckEnum(rounding, 4);
                AllocCore.NeedItems(rows);
                int isc;
                BigInteger iq = AllocCore.ParseDec(issueQty, out isc);
                int ps = priceScale;
                if (ps < 0 || ps > 6) throw Fail.Invalid(null, "平均単価の桁数が不正です", AllocateErrorCodes.PriceScaleOutOfRange);
                List<Row> rs = Rows(rows, true);
                if (isc > QtyScale || iq.Sign < 0) throw Fail.Invalid(null, "払出数量が不正です", AllocateErrorCodes.IssueQtyInvalid);
                iq *= Num.Pow10(QtyScale - isc);
                BigInteger Q = BigInteger.Zero, A = BigInteger.Zero;
                foreach (Row r in rs)
                {
                    Q += r.Q;
                    A += r.A;
                }
                if (iq > Q) throw Fail.Invalid(null, "払出数量が在庫より多いです", AllocateErrorCodes.IssueMoreThanStock);
                if (Q >= AllocCore.AmountLimit || A >= AllocCore.AmountLimit) throw Fail.Range("在庫が範囲の外です", AllocateErrorCodes.StockOutOfRange);
                BigInteger price = PriceOf(A, Q, ps, rounding);
                BigInteger pay = iq.Sign > 0 ? Pay(iq, Q, A, price, ps, rounding) : BigInteger.Zero;
                return new List<string> { AllocCore.FmtDecChecked(price, ps), Num.Str(pay), Decimals.Format(Q - iq, QtyScale), Num.Str(A - pay) };
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AllocateErrorCodes.LookAverageTotal, new object[] { rows, issueQty, priceScale, rounding }))
            {
                throw;
            }
        }
    }
}
