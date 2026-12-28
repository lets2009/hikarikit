using System.Collections.Generic;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Allocate
{
    /// <summary>allocate の内部部品: 小数の文字列の読み取り・書き出しと、引数の確かめ</summary>
    internal static class AllocCore
    {
        public static readonly BigInteger AmountLimit = Num.Pow10(15);
        public static readonly BigInteger FixedLimit = Num.Pow10(18);
        public const int ListMax = 1000;

        public static void CheckEnum(int v, int n)
        {
            if (v < 0 || v >= n) throw Fail.Invalid(null, "番号が不正です", ComErrorCodes.BadEnum);
        }

        public static void CheckLongs(IList<long> xs)
        {
            foreach (long x in xs) Num.CheckLongArg(x);
        }

        public static void NeedItems<T>(IList<T> xs)
        {
            if (xs.Count > ListMax) throw Fail.Range("件数が多すぎます（" + ListMax + " 件まで）", BizcoreErrorCodes.TooManyItems);
        }

        /// <summary>小数の文字列 → 符号つきの整数と小数点以下の桁数。形の誤りは !INVALID、桁数の上限超過は !RANGE</summary>
        public static BigInteger ParseDec(string s, out int frac, int maxDigits = 18, int maxFrac = 9)
        {
            BigInteger v = Decimals.ParseParts(s, out frac);
            int digits = s.Length - (s[0] == '-' ? 1 : 0) - (s.IndexOf('.') >= 0 ? 1 : 0);
            if (frac > maxFrac || digits > maxDigits) throw Fail.Range("桁数が多すぎます", BizcoreErrorCodes.DecimalTooLong);
            return v;
        }

        public static BigInteger[] ParseDecList(IList<string> items, out int[] fracs, int maxDigits, int maxFrac)
        {
            NeedItems(items);
            var vs = new BigInteger[items.Count];
            fracs = new int[items.Count];
            for (int i = 0; i < items.Count; i++) vs[i] = ParseDec(items[i], out fracs[i], maxDigits, maxFrac);
            return vs;
        }

        public static BigInteger AmountOk(BigInteger a)
        {
            if (BigInteger.Abs(a) >= AmountLimit) throw Fail.Range("金額が範囲の外です", AllocateErrorCodes.AmountOutOfRange);
            return a;
        }

        public static string FmtDecChecked(BigInteger u, int scale)
        {
            if (BigInteger.Abs(u) >= FixedLimit) throw Fail.Range("結果が範囲の外です", AllocateErrorCodes.ResultOutOfRange);
            return Decimals.Format(u, scale);
        }

        public static BigInteger Sum(IList<long> xs)
        {
            BigInteger s = BigInteger.Zero;
            foreach (long x in xs) s += x;
            return s;
        }

        public static bool AnyNegative(IList<long> xs)
        {
            foreach (long x in xs) if (x < 0) return true;
            return false;
        }
    }
}
