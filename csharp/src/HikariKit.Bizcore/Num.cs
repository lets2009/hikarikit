using System;
using System.Globalization;
using System.Numerics;

namespace MileageTechno.HikariKit.Bizcore
{
    /// <summary>
    /// 整数の部品: 64 ビットの範囲・ASCII の整数の読み取り・端数処理・muldiv。
    /// 端数処理の番号（どのモジュールも同じ）: 0 切り捨て・1 四捨五入（半分は 0 から遠い方）・2 切り上げ・3 銀行型（半分は偶数へ）・4 五捨六入（半分は 0 に近い方）。
    /// 負の数は 0 を中心に対称（絶対値で処理して符号を戻す）。
    /// </summary>
    public static class Num
    {
        /// <summary>2^63−1</summary>
        public static readonly BigInteger I64 = new BigInteger(long.MaxValue);

        /// <summary>10^n</summary>
        public static BigInteger Pow10(int n)
        {
            return BigInteger.Pow(new BigInteger(10), n);
        }

        /// <summary>端数処理: 切り捨て（0）</summary>
        public const int RoundDown = 0;
        /// <summary>端数処理: 四捨五入（1）</summary>
        public const int HalfUp = 1;
        /// <summary>端数処理: 切り上げ（2）</summary>
        public const int RoundUp = 2;
        /// <summary>端数処理: 銀行型（3）</summary>
        public const int HalfEven = 3;
        /// <summary>端数処理: 五捨六入（4）</summary>
        public const int HalfDown = 4;

        /// <summary>空でなく、ASCII の 0〜9 だけか（全角数字・ほかの文字の数字は数字としない）</summary>
        public static bool IsAsciiDigits(string s)
        {
            if (s == null || s.Length == 0) return false;
            for (int i = 0; i < s.Length; i++)
            {
                if (s[i] < '0' || s[i] > '9') return false;
            }
            return true;
        }

        /// <summary>|x| が 2^63−1 を超えたら !RANGE（64 ビットの最小値も使わない）。x を返す</summary>
        public static long CheckI64(BigInteger x)
        {
            if (x > long.MaxValue || x < -long.MaxValue) throw Fail.Range("64 ビットの整数に入りません", BizcoreErrorCodes.Int64Overflow);
            return (long)x;
        }

        /// <summary>long の引数の −2^63 はどの関数でも受けない（!INVALID）</summary>
        public static long CheckLongArg(long x)
        {
            if (x == long.MinValue) throw Fail.Invalid(null, "64 ビットの最小値は受けません", ComErrorCodes.Int64Min);
            return x;
        }

        /// <summary>端数処理の番号が 0〜3（allowHalfDown なら 0〜4）でなければ !INVALID</summary>
        public static int CheckRoundMode(long mode, bool allowHalfDown = false)
        {
            if (mode < 0 || mode > (allowHalfDown ? 4 : 3)) throw Fail.Invalid(null, "端数処理の番号が不正です", ComErrorCodes.BadEnum);
            return (int)mode;
        }

        /// <summary>BigInteger の絶対値</summary>
        private static BigInteger Abs(BigInteger v)
        {
            return v.Sign < 0 ? BigInteger.Negate(v) : v;
        }

        /// <summary>BigInteger の床の商（割る数は正）</summary>
        public static BigInteger FloorDiv(BigInteger a, BigInteger b)
        {
            BigInteger r;
            BigInteger q = BigInteger.DivRem(a, b, out r);
            if (r.Sign != 0 && ((r.Sign < 0) != (b.Sign < 0))) q -= 1;
            return q;
        }

        /// <summary>BigInteger の床の余り（割る数は正。結果は 0 以上）</summary>
        public static BigInteger FloorMod(BigInteger a, BigInteger b)
        {
            BigInteger r = BigInteger.Remainder(a, b);
            if (r.Sign != 0 && ((r.Sign < 0) != (b.Sign < 0))) r += b;
            return r;
        }

        /// <summary>n ÷ d（d &gt; 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す（0 を中心に対称）</summary>
        public static BigInteger RoundDiv(BigInteger n, BigInteger d, int mode)
        {
            if (d.Sign <= 0) throw Fail.Invalid(null, "割る数が 0 以下です", BizcoreErrorCodes.BadDivisor);
            if (mode < 0 || mode > 4) throw Fail.Invalid(null, "端数処理の番号が不正です", ComErrorCodes.BadEnum);
            BigInteger a = Abs(n);
            BigInteger r;
            BigInteger q = BigInteger.DivRem(a, d, out r);
            bool up;
            if (r.IsZero || mode == RoundDown) up = false;
            else if (mode == RoundUp) up = true;
            else
            {
                BigInteger twice = r * 2;
                int c = twice.CompareTo(d);
                if (c != 0) up = c > 0;
                else if (mode == HalfUp) up = true;
                else if (mode == HalfEven) up = !q.IsEven;
                else up = false;
            }
            BigInteger v = up ? q + 1 : q;
            return n.Sign < 0 ? BigInteger.Negate(v) : v;
        }

        /// <summary>n（0 以上）の平方根の整数部（ニュートン法。浮動小数点を使わない）</summary>
        public static BigInteger Isqrt(BigInteger n)
        {
            if (n.Sign < 0) throw Fail.Invalid(null, "負の数の平方根です", BizcoreErrorCodes.NegativeSqrt);
            if (n.IsZero) return BigInteger.Zero;
            int bits = 0;
            for (BigInteger t = n; !t.IsZero; t >>= 1) bits++;
            BigInteger x = BigInteger.One << ((bits + 1) / 2);
            while (true)
            {
                BigInteger y = (x + n / x) >> 1;
                if (y >= x) return x;
                x = y;
            }
        }

        /// <summary>
        /// 文字列の中の整数（spec・表の欄など）。形は <c>-?[0-9]+</c>（ASCII だけ。<c>+</c>・空白・全角は不可）で 18 桁まで。
        /// 形の誤り・18 桁を超える・lo 未満は !INVALID@where。hi を超えると !INVALID@where（rangeIsError なら !RANGE）。
        /// </summary>
        public static long ParseAsciiInt(string s, long? lo = null, long? hi = null, string where = null, bool rangeIsError = false)
        {
            if (s == null) throw Fail.Invalid(where, "整数ではありません", BizcoreErrorCodes.NotInteger);
            int st = s.Length > 0 && s[0] == '-' ? 1 : 0;
            if (s.Length - st < 1 || s.Length - st > 18 || !IsAsciiDigits(s.Substring(st)))
                throw Fail.Invalid(where, "整数ではありません", BizcoreErrorCodes.NotInteger);
            long v = long.Parse(s, NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture);
            if (lo.HasValue && v < lo.Value) throw Fail.Invalid(where, "範囲の外です", BizcoreErrorCodes.IntegerNotAllowed);
            if (hi.HasValue && v > hi.Value)
            {
                if (rangeIsError) throw Fail.Range("範囲の外です", BizcoreErrorCodes.IntegerTooLarge);
                throw Fail.Invalid(where, "範囲の外です", BizcoreErrorCodes.IntegerNotAllowed);
            }
            return v;
        }

        /// <summary>整数を文字にする（地域設定に左右されない）</summary>
        public static string Str(long v)
        {
            return v.ToString(CultureInfo.InvariantCulture);
        }

        /// <summary>整数を文字にする（地域設定に左右されない）</summary>
        public static string Str(BigInteger v)
        {
            return v.ToString(CultureInfo.InvariantCulture);
        }
    }
}
