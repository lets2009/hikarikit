using System;
using System.Numerics;
using System.Text;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.CharEncoding;

namespace MileageTechno.HikariKit.Fixed
{
    /// <summary>埋め。overflow は幅を超えたときの扱い: 0 !RANGE・1 切り詰める</summary>
    public static class Pad
    {
        private static int FillWidth(string fill)
        {
            int[] f = CodePoints.ToArray(fill);
            if (f.Length != 1) throw Fail.Invalid(null, "埋め文字は 1 文字です", FixedErrorCodes.BadFillLength);
            int? w = Cp932.CharWidth(f[0]);
            if (!w.HasValue) throw Fail.Invalid(null, "埋め文字が CP932 に無い文字です", FixedErrorCodes.FillNotInCp932);
            return w.Value;
        }

        private static string DoPad(string s, long width, string fill, int overflow, int other, bool left)
        {
            Limits.OtherOk(other);
            Limits.WidthArg(width);
            if (overflow != 0 && overflow != 1) throw Fail.Invalid(null, "あふれたときの扱いが不正です", ComErrorCodes.BadEnum);
            int fw = FillWidth(fill);
            int[] cps = CodePoints.ToArray(s);
            long n = Limits.ByteLength(cps, other);
            string body = s;
            if (n > width)
            {
                if (overflow == 0) throw Fail.Range("幅を超えています", FixedErrorCodes.ValueTooLong);
                int k = Limits.TruncateCount(cps, width, other);
                body = CodePoints.FromArray(cps, 0, k);
                n = Limits.ByteLength(CodePoints.ToArray(body), other);
            }
            long rem = width - n;
            var pad = new StringBuilder();
            for (long i = 0; i < rem / fw; i++) pad.Append(fill);
            if (rem % fw != 0) pad.Append(' ');          // 全角の埋め文字で 1 バイト余るときは半角空白 1 つ
            return left ? pad.ToString() + body : body + pad.ToString();
        }

        /// <summary>左に寄せて右を fill で埋める（幅は CP932 のバイト）</summary>
        public static string Ljust(string s, long width, string fill, int overflow, int other)
        {
            try
            {
                return DoPad(s, width, fill, overflow, other, false);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, FixedErrorCodes.LookPadLjust, new object[] { s, width, fill, overflow, other }))
            {
                throw;
            }
        }

        /// <summary>右に寄せて左を fill で埋める</summary>
        public static string Rjust(string s, long width, string fill, int overflow, int other)
        {
            try
            {
                return DoPad(s, width, fill, overflow, other, true);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, FixedErrorCodes.LookPadRjust, new object[] { s, width, fill, overflow, other }))
            {
                throw;
            }
        }

        /// <summary>数を width 桁に 0 埋め。sign 0 負の数は !INVALID・1 先頭に - を付ける（- も 1 桁に数える）。width が 1 未満は !INVALID</summary>
        public static string ZeroPad(long n, long width, int sign)
        {
            try
            {
                Limits.WidthArg(width);
                if (sign != 0 && sign != 1) throw Fail.Invalid(null, "符号の扱いが不正です", ComErrorCodes.BadEnum);
                if (width < 1) throw Fail.Invalid(null, "幅は 1 以上です", FixedErrorCodes.BadWidth);
                if (n < 0)
                {
                    if (sign == 0) throw Fail.Invalid(null, "負の数です", FixedErrorCodes.NegativeNotAllowed);
                    string d = BigInteger.Negate(new BigInteger(n)).ToString(System.Globalization.CultureInfo.InvariantCulture);
                    if (d.Length + 1 > width) throw Fail.Range("桁があふれます", FixedErrorCodes.DigitsOverflow);
                    return "-" + new string('0', (int)(width - 1 - d.Length)) + d;
                }
                string e = Num.Str(n);
                if (e.Length > width) throw Fail.Range("桁があふれます", FixedErrorCodes.DigitsOverflow);
                return new string('0', (int)(width - e.Length)) + e;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, FixedErrorCodes.LookPadZeroPad, new object[] { n, width, sign }))
            {
                throw;
            }
        }
    }
}
