using System;
using System.Numerics;
using System.Text;

namespace MileageTechno.HikariKit.Bizcore
{
    /// <summary>小数の文字列（<c>12.345</c>・<c>-0.5</c>）の読み書き。値は 10^scale 倍の整数で持つ（浮動小数点を使わない）</summary>
    public static class Decimals
    {
        private struct Parts
        {
            public bool Neg;
            public string Ip;
            public string Fp;
        }

        /// <summary>書き方 <c>-?[0-9]+(\.[0-9]+)?</c>（ASCII の数字だけ）</summary>
        private static bool Match(string s, out Parts p)
        {
            p = new Parts();
            if (s == null) return false;
            int i = 0;
            if (s.Length > 0 && s[0] == '-')
            {
                p.Neg = true;
                i = 1;
            }
            int st = i;
            while (i < s.Length && s[i] >= '0' && s[i] <= '9') i++;
            if (i == st) return false;
            p.Ip = s.Substring(st, i - st);
            p.Fp = "";
            if (i == s.Length) return true;
            if (s[i] != '.') return false;
            i++;
            int fs = i;
            while (i < s.Length && s[i] >= '0' && s[i] <= '9') i++;
            if (i == fs || i != s.Length) return false;
            p.Fp = s.Substring(fs);
            return true;
        }

        /// <summary>小数の文字列を 符号・整数部・小数部（ASCII の数字だけ）に分ける。書き方（<c>-?[0-9]+(\.[0-9]+)?</c>）に合わなければ false</summary>
        public static bool Split(string s, out bool neg, out string ip, out string fp)
        {
            Parts p;
            bool ok = Match(s, out p);
            neg = p.Neg;
            ip = p.Ip;
            fp = p.Fp;
            return ok;
        }

        /// <summary>小数の文字列 → (符号つきの整数, 小数点以下の桁数)。<c>-1.50</c> → (-150, 2)。形の誤りは !INVALID@where</summary>
        public static BigInteger ParseParts(string s, out int scale, string where = null)
        {
            Parts p;
            if (!Match(s, out p)) throw Fail.Invalid(where, "小数ではありません", BizcoreErrorCodes.NotDecimal);
            BigInteger v = BigInteger.Parse(p.Ip + p.Fp, System.Globalization.CultureInfo.InvariantCulture);
            scale = p.Fp.Length;
            return p.Neg ? BigInteger.Negate(v) : v;
        }

        /// <summary>
        /// 小数の文字列を 10^scale 倍の整数にする。形の誤り・負（allowNeg でないとき）・小数点以下が scale 桁を超える・
        /// 整数部（先頭の 0 を除く）が maxIntDigits 桁を超えるときは !INVALID@where
        /// </summary>
        public static BigInteger Parse(string s, int scale, bool allowNeg = false, string where = null, int? maxIntDigits = null)
        {
            Parts p;
            if (!Match(s, out p) || (p.Neg && !allowNeg)) throw Fail.Invalid(where, "小数ではありません", BizcoreErrorCodes.NotDecimal);
            if (p.Fp.Length > scale) throw Fail.Invalid(where, "小数点以下の桁が多すぎます", BizcoreErrorCodes.TooManyDecimals);
            if (maxIntDigits.HasValue && p.Ip.TrimStart('0').Length > maxIntDigits.Value) throw Fail.Invalid(where, "桁が多すぎます", BizcoreErrorCodes.TooManyIntDigits);
            string digits = p.Ip + p.Fp.PadRight(scale, '0');
            BigInteger v = BigInteger.Parse(digits, System.Globalization.CultureInfo.InvariantCulture);
            return p.Neg ? BigInteger.Negate(v) : v;
        }

        /// <summary>
        /// 10^scale 倍の整数 v を小数の文字列にする（<c>Format(-150, 2)</c> → <c>-1.50</c>）。
        /// trim なら小数点以下の末尾の 0（と小数点）を省く。0 は符号を付けない
        /// </summary>
        public static string Format(BigInteger v, int scale, bool trim = false)
        {
            bool neg = v.Sign < 0;
            BigInteger a = neg ? BigInteger.Negate(v) : v;
            string s;
            if (scale <= 0) s = a.ToString(System.Globalization.CultureInfo.InvariantCulture);
            else
            {
                BigInteger fp;
                BigInteger ip = BigInteger.DivRem(a, Num.Pow10(scale), out fp);
                string f = fp.ToString(System.Globalization.CultureInfo.InvariantCulture).PadLeft(scale, '0');
                if (trim) f = f.TrimEnd('0');
                s = ip.ToString(System.Globalization.CultureInfo.InvariantCulture) + (f.Length > 0 ? "." + f : "");
            }
            return neg && !a.IsZero ? "-" + s : s;
        }
    }
}
