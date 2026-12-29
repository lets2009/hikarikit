using System;
using System.Text;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.CharEncoding;

namespace MileageTechno.HikariKit.Fixed
{
    /// <summary>
    /// 固定長の幅の部品（位置・長さは CP932 のバイトで数える。全角＝2・半角＝1）。
    /// 文字の位置は「文字（コードポイント）の 0 始まり」。依存は文字コード（CP932 の表）
    /// </summary>
    internal static class Limits
    {
        /// <summary>幅・レコードの長さの上限（バイト）</summary>
        internal const int MaxWidth = 100000;

        /// <summary>項目の数の上限</summary>
        internal const int MaxFields = 1000;

        /// <summary>1 文字の CP932 のバイト数。表せない文字は other 0 なら !INVALID@位置・ほかは other（1 か 2）</summary>
        internal static int W(int c, int other, int pos)
        {
            int? w = Cp932.CharWidth(c);
            if (!w.HasValue)
            {
                if (other == 0) throw Fail.Invalid(Num.Str(pos), "不正な値です", FixedErrorCodes.CharNotInCp932);
                return other;
            }
            return w.Value;
        }

        internal static void OtherOk(int other)
        {
            if (other < 0 || other > 2) throw Fail.Invalid(null, "CP932 に無い文字の扱いが不正です", ComErrorCodes.BadEnum);
        }

        internal static void WidthArg(long width)
        {
            if (width < 0) throw Fail.Invalid(null, "幅が負です", FixedErrorCodes.BadWidth);
            if (width > MaxWidth) throw Fail.Range("幅が大きすぎます", FixedErrorCodes.WidthTooLarge);
        }

        internal static long ByteLength(int[] cps, int other)
        {
            long n = 0;
            for (int i = 0; i < cps.Length; i++) n += W(cps[i], other, i);
            return n;
        }

        /// <summary>width バイトに収まる先頭の文字数</summary>
        internal static int TruncateCount(int[] cps, long width, int other)
        {
            long tot = 0;
            for (int i = 0; i < cps.Length; i++)
            {
                int w = W(cps[i], other, i);
                if (tot + w > width) return i;
                tot += w;
            }
            return cps.Length;
        }
    }

    /// <summary>文字列の幅（CP932 のバイト数）。other は CP932 に無い文字の扱い: 0 エラー（!INVALID@位置）・1 1 バイトと数える・2 2 バイトと数える</summary>
    public static class Width
    {
        /// <summary>CP932 に直したときのバイト数</summary>
        public static long ByteLength(string s, int other)
        {
            try
            {
                Limits.OtherOk(other);
                return Limits.ByteLength(CodePoints.ToArray(s), other);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, FixedErrorCodes.LookWidthByteLength, new object[] { s, other }))
            {
                throw;
            }
        }

        /// <summary>width バイトに収まるか。width が負は !INVALID・100000 超は !RANGE</summary>
        public static bool Fits(string s, long width, int other)
        {
            try
            {
                Limits.OtherOk(other);
                Limits.WidthArg(width);
                return Limits.ByteLength(CodePoints.ToArray(s), other) <= width;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, FixedErrorCodes.LookWidthFits, new object[] { s, width, other }))
            {
                throw;
            }
        }

        /// <summary>width バイトに収まる先頭の部分（全角を半分に切らない）</summary>
        public static string Truncate(string s, long width, int other)
        {
            try
            {
                Limits.OtherOk(other);
                Limits.WidthArg(width);
                int[] cps = CodePoints.ToArray(s);
                return CodePoints.FromArray(cps, 0, Limits.TruncateCount(cps, width, other));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, FixedErrorCodes.LookWidthTruncate, new object[] { s, width, other }))
            {
                throw;
            }
        }
    }
}
