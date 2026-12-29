using System;
using System.Collections.Generic;
using System.Numerics;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Migrate
{
    /// <summary>項目の値 1 つの変換（関数 id <c>migrate.value.*</c>）: 空・真偽・数のゆれの読み取り、桁数・文字数・型の範囲への収め方、文字列の切り出し</summary>
    public static class MigrateValue
    {
        private static void NeedMode4(int m)
        {
            if (m < 0 || m > 3) throw Fail.Invalid(null, "不正な値です", ComErrorCodes.BadEnum);
        }

        /// <summary>空のゆれ（空・NULL・-・n/a など）かどうか調べる</summary>
        public static bool IsBlank(string t)
        {
            return MigrateCore.IsBlank(t);
        }

        /// <summary>真偽のゆれ（1・Y・有・○ など）を真偽にする。空なら null</summary>
        public static bool? ParseBool(string t)
        {
            try
            {
                return MigrateCore.ParseBool(t);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueParseBool, new object[] { t }))
            {
                throw;
            }
        }

        /// <summary>数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする。mode 0 そのまま・1 整数だけ・2 末尾の 0 を落とす</summary>
        public static string ParseNumber(string t, int mode)
        {
            try
            {
                if (mode < 0 || mode > 2) throw Fail.Invalid(null, "不正な値です", ComErrorCodes.BadEnum);
                DecNum d = MigrateCore.ReadNumber(t, mode);
                return MigrateCore.FmtDec(d.V, d.S);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueParseNumber, new object[] { t, mode }))
            {
                throw;
            }
        }

        /// <summary>小数点以下の桁数をそろえる（端数処理 mode を選ぶ）</summary>
        public static string SetScale(string t, int scale, int mode)
        {
            try
            {
                if (scale < 0 || scale > 18) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadArgument);
                NeedMode4(mode);
                DecNum d = MigrateCore.ReadNumber(t, 0);
                BigInteger r = MigrateCore.Rescale(d.V, d.S, scale, mode);
                if (MigrateCore.NDigits(r) > MigrateCore.MaxDigits) throw Fail.Range("範囲の外です", MigrateErrorCodes.NumberTooLong);
                return MigrateCore.FmtDec(r, scale);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueSetScale, new object[] { t, scale, mode }))
            {
                throw;
            }
        }

        /// <summary>DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り）</summary>
        public static string FitDecimal(string t, int prec, int scale, int mode)
        {
            try
            {
                if (prec < 1 || prec > MigrateCore.MaxDigits || scale < 0 || scale > prec) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadArgument);
                NeedMode4(mode);
                DecNum d = MigrateCore.ReadNumber(t, 0);
                BigInteger r = MigrateCore.Rescale(d.V, d.S, scale, mode);
                // 整数部の桁数（整数部が 0 なら 0 桁）が prec − scale を超えたら範囲外
                BigInteger ip = BigInteger.Abs(r) / Num.Pow10(scale);
                int len = ip.IsZero ? 0 : ip.ToString(System.Globalization.CultureInfo.InvariantCulture).Length;
                if (len > prec - scale) throw Fail.Range("範囲の外です", MigrateErrorCodes.DecimalOverflow);
                return MigrateCore.FmtDec(r, scale);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueFitDecimal, new object[] { t, prec, scale, mode }))
            {
                throw;
            }
        }

        /// <summary>整数の型（8・16・32・64 ビット）に収まるか確かめる</summary>
        public static string FitInt(string t, int bits, bool isSigned)
        {
            try
            {
                if (bits != 8 && bits != 16 && bits != 32 && bits != 64) throw Fail.Invalid(null, "不正な値です", ComErrorCodes.BadEnum);
                DecNum d = MigrateCore.ReadNumber(t, 1);
                BigInteger lo, hi;
                if (isSigned)
                {
                    lo = BigInteger.Negate(BigInteger.One << (bits - 1));
                    hi = (BigInteger.One << (bits - 1)) - 1;
                }
                else
                {
                    lo = BigInteger.Zero;
                    hi = (BigInteger.One << bits) - 1;
                }
                if (d.V < lo || d.V > hi) throw Fail.Range("範囲の外です", MigrateErrorCodes.IntOverflow);
                return Num.Str(d.V);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueFitInt, new object[] { t, bits, isSigned }))
            {
                throw;
            }
        }

        /// <summary>文字列の長さを数える（unit 0 文字数・1 CP932 のバイト数・2 UTF-8 のバイト数）</summary>
        public static int Length(string t, int unit)
        {
            try
            {
                if (unit < 0 || unit > 2) throw Fail.Invalid(null, "不正な値です", ComErrorCodes.BadEnum);
                MigrateCore.SurrogateFree(t);
                return MigrateCore.TextLength(t, unit);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueLength, new object[] { t, unit }))
            {
                throw;
            }
        }

        /// <summary>文字列を上限の長さに切る（mode 0）／誤りにする（mode 1）</summary>
        public static string FitText(string t, int mx, int unit, int mode)
        {
            try
            {
                if (mx < 1) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadArgument);
                if (mx > MigrateCore.MaxLen) throw Fail.Range("範囲の外です", MigrateErrorCodes.ValueTooLarge);
                if (unit < 0 || unit > 2 || mode < 0 || mode > 1) throw Fail.Invalid(null, "不正な値です", ComErrorCodes.BadEnum);
                MigrateCore.SurrogateFree(t);
                int[] cps = CodePoints.ToArray(t);
                var lens = new int[cps.Length];
                for (int i = 0; i < cps.Length; i++) lens[i] = MigrateCore.CharLen(cps[i], unit);      // CP932 で表せない文字があれば、長さの判定より先に !INVALID
                long total = 0;
                int k = 0;
                while (k < cps.Length && total + lens[k] <= mx)
                {
                    total += lens[k];
                    k++;
                }
                if (k < cps.Length && mode == 1) throw Fail.Range("範囲の外です", MigrateErrorCodes.TextTooLong);
                return CodePoints.FromArray(cps, 0, k);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueFitText, new object[] { t, mx, unit, mode }))
            {
                throw;
            }
        }

        /// <summary>決まった幅まで詰める（side 0 は左に fill を足す＝ゼロ埋めなど・1 は右）</summary>
        public static string Pad(string t, int w, string fill, int side)
        {
            try
            {
                if (w < 0) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadArgument);
                if (w > MigrateCore.MaxLen) throw Fail.Range("範囲の外です", MigrateErrorCodes.ValueTooLarge);
                if (CodePoints.Length(fill) != 1 || (side != 0 && side != 1)) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadArgument);
                int n = CodePoints.Length(t);
                if (n >= w) return t;
                var sb = new StringBuilder();
                for (int i = 0; i < w - n; i++) sb.Append(fill);
                return side == 0 ? sb.ToString() + t : t + sb.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookValuePad, new object[] { t, w, fill, side }))
            {
                throw;
            }
        }

        /// <summary>文字列を切り出す（1 始まり・文字単位）</summary>
        public static string Substr(string t, int start, int ln)
        {
            try
            {
                if (start < 1 || ln < 0) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadArgument);
                if (start > MigrateCore.MaxLen || ln > MigrateCore.MaxLen) throw Fail.Range("範囲の外です", MigrateErrorCodes.ValueTooLarge);
                int[] cps = CodePoints.ToArray(t);
                int from = start - 1;
                if (from >= cps.Length) return "";
                int cnt = System.Math.Min(ln, cps.Length - from);
                return CodePoints.FromArray(cps, from, cnt);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueSubstr, new object[] { t, start, ln }))
            {
                throw;
            }
        }

        /// <summary>区切り文字で分けて n 番目を取る（1 始まり。無ければ空）</summary>
        public static string SplitPart(string t, string delim, int idx)
        {
            try
            {
                if (delim.Length == 0 || idx < 1) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadArgument);
                if (idx > MigrateCore.MaxLen) throw Fail.Range("範囲の外です", MigrateErrorCodes.ValueTooLarge);
                string[] parts = t.Split(new[] { delim }, System.StringSplitOptions.None);
                return idx <= parts.Length ? parts[idx - 1] : "";
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookValueSplitPart, new object[] { t, delim, idx }))
            {
                throw;
            }
        }
    }
}
