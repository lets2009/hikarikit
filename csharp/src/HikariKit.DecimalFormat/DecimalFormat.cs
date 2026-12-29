using System;
using System.Collections.Generic;
using System.Numerics;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.DecimalFormat
{
    /// <summary>decimal_format の内部部品</summary>
    internal static class DfCore
    {
        public const int MaxDigits = 18;
        public const int MaxPackedBytes = 16;
        public const int MaxZonedBytes = 31;
        public static readonly BigInteger Limit18 = Num.Pow10(18);

        public static void CheckDigits(int digits)
        {
            if (digits < 1 || digits > MaxDigits) throw Fail.Invalid(null, "桁数が 1〜18 の外です", DecimalFormatErrorCodes.BadDigitCount);
        }

        public static void CheckEnum(int v, int n)
        {
            if (v < 0 || v >= n) throw Fail.Invalid(null, "番号が不正です", ComErrorCodes.BadEnum);
        }

        public static long Pow10L(int n)
        {
            long r = 1;
            for (int i = 0; i < n; i++) r *= 10;
            return r;
        }

        /// <summary>書き込む値 → 絶対値と負か。overflow 0 は入らなければ !RANGE、1 は桁数で上位を切り捨てる</summary>
        public static long StoreMagnitude(long value, int digits, bool signed, int overflow, out bool neg)
        {
            long lim = Pow10L(digits);
            neg = value < 0;
            long a = neg ? -value : value;
            if (overflow == 0)
            {
                if (a >= lim || (neg && !signed)) throw Fail.Range("桁があふれます", DecimalFormatErrorCodes.DigitsOverflow);
                return a;
            }
            a %= lim;
            if (!signed) neg = false;
            if (a == 0) neg = false;
            return a;
        }

        public static string Hex(byte[] data)
        {
            var sb = new StringBuilder();
            foreach (byte b in data) sb.Append(b.ToString("x2", System.Globalization.CultureInfo.InvariantCulture));
            return sb.ToString();
        }

        public static int HexVal(char c)
        {
            return c <= '9' ? c - '0' : c - 'a' + 10;
        }

        public static long Finish(string digits, bool neg)
        {
            BigInteger v = BigInteger.Parse(digits, System.Globalization.CultureInfo.InvariantCulture);
            if (v >= Limit18) throw Fail.Range("18 桁を超えます", DecimalFormatErrorCodes.ValueTooManyDigits);
            return (long)(neg ? BigInteger.Negate(v) : v);
        }
    }

    /// <summary>パック 10 進（COMP-3）。1 バイトに 2 桁、最後の半バイトが符号。桁数が偶数なら先頭に 0 の半バイトを足す</summary>
    public static class Packed
    {
        /// <summary>符号の半バイト → 1 負・0 正・-1 有効でない</summary>
        private static int Sign(int sign, int style, bool signed)
        {
            if (style == 2) return sign == 0xD ? 1 : 0;
            if (!signed) return sign == 0xF ? 0 : -1;
            if (style == 0)
            {
                if (sign == 0xC || sign == 0xF) return 0;
                if (sign == 0xD) return 1;
                return -1;
            }
            if (sign >= 0xA && sign <= 0xF) return (sign == 0xB || sign == 0xD) ? 1 : 0;
            return -1;
        }

        private static string Read(string h, int style, bool signed, out bool neg)
        {
            if (h.Length == 0) throw Fail.Parse("空です", null, DecimalFormatErrorCodes.EmptyData);
            int n = h.Length;
            for (int i = 0; i < n - 1; i++)
            {
                if (DfCore.HexVal(h[i]) > 9) throw Fail.Parse("桁に 0〜9 以外があります", null, DecimalFormatErrorCodes.BadDigitByte);
            }
            int sg = Sign(DfCore.HexVal(h[n - 1]), style, signed);
            if (sg < 0) throw Fail.Parse("符号の半バイトが不正です", null, DecimalFormatErrorCodes.BadSign);
            neg = sg == 1;
            return h.Substring(0, n - 1);
        }

        /// <summary>値をパック 10 進にする。positiveSign: 0 は C・1 は F。overflow: 0 は入らなければ !RANGE・1 は桁数で上位を切り捨てる。符号なしは符号の半バイトが F</summary>
        public static byte[] Encode(long value, int digits, bool signed, int positiveSign, int overflow)
        {
            try
            {
                DfCore.CheckEnum(positiveSign, 2);
                DfCore.CheckEnum(overflow, 2);
                Num.CheckLongArg(value);
                DfCore.CheckDigits(digits);
                bool neg;
                long a = DfCore.StoreMagnitude(value, digits, signed, overflow, out neg);
                int sign;
                if (!signed) sign = 0xF;
                else if (neg) sign = 0xD;
                else sign = positiveSign == 0 ? 0xC : 0xF;
                string nibbles = Num.Str(a).PadLeft(digits, '0');
                if (digits % 2 == 0) nibbles = "0" + nibbles;
                nibbles += "0123456789abcdef"[sign];
                var res = new byte[nibbles.Length / 2];
                for (int i = 0; i < res.Length; i++) res[i] = (byte)(DfCore.HexVal(nibbles[2 * i]) * 16 + DfCore.HexVal(nibbles[2 * i + 1]));
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookPackedEncode, new object[] { value, digits, signed, positiveSign, overflow }))
            {
                throw;
            }
        }

        /// <summary>パック 10 進を読む。style: 0 IBM（C・D・F）・1 IBM 拡張（A〜F）・2 GnuCOBOL（D だけ負）。読めなければ !PARSE。16 バイトを超える・18 桁を超える値は !RANGE</summary>
        public static long Decode(byte[] data, int style, bool signed)
        {
            try
            {
                DfCore.CheckEnum(style, 3);
                string h = DfCore.Hex(data);
                bool neg;
                string digits = Read(h, style, signed, out neg);
                if (h.Length / 2 > DfCore.MaxPackedBytes) throw Fail.Range("バイト数が多すぎます", DecimalFormatErrorCodes.TooManyBytes);
                return DfCore.Finish(digits, neg);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookPackedDecode, new object[] { data, style, signed }))
            {
                throw;
            }
        }

        /// <summary>パック 10 進として正しいか（数値クラステスト）。形が読めなければ偽。style の番号の誤りは !INVALID</summary>
        public static bool IsValid(byte[] data, int style, bool signed)
        {
            try
            {
                DfCore.CheckEnum(style, 3);
                try
                {
                    bool neg;
                    Read(DfCore.Hex(data), style, signed, out neg);
                }
                catch (HikariKitException)   // Read が投げるのは形の誤り（Parse）だけ
                {
                    return false;
                }
                return true;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookPackedIsValid, new object[] { data, style, signed }))
            {
                throw;
            }
        }
    }

    /// <summary>ゾーン 10 進（1 バイトに 1 桁。符号は最後の桁）</summary>
    public static class Zoned
    {
        private const string PosLetters = "{ABCDEFGHI";
        private const string NegLetters = "}JKLMNOPQR";

        private static string Read(byte[] bs, int style, bool signed, out bool neg)
        {
            if (bs.Length == 0) throw Fail.Parse("空です", null, DecimalFormatErrorCodes.EmptyData);
            neg = false;
            var sb = new StringBuilder();
            for (int i = 0; i < bs.Length; i++)
            {
                int b = bs[i];
                bool last = i == bs.Length - 1;
                int d;
                if (style == 0 || style == 1)
                {
                    int z = b >> 4;
                    d = b & 15;
                    if (d > 9) throw Fail.Parse("桁に 0〜9 以外があります", null, DecimalFormatErrorCodes.BadDigitByte);
                    if (!last || !signed)
                    {
                        if (z != 0xF) throw Fail.Parse("ゾーンが F ではありません", null, DecimalFormatErrorCodes.BadDigitByte);
                    }
                    else
                    {
                        int sg;
                        if (z == 0xC || z == 0xF) sg = 0;
                        else if (z == 0xD) sg = 1;
                        else if (style == 1 && z >= 0xA && z <= 0xE) sg = (z == 0xB) ? 1 : 0;
                        else throw Fail.Parse("符号のゾーンが不正です", null, DecimalFormatErrorCodes.BadSign);
                        neg = sg == 1;
                    }
                }
                else if (style == 2)
                {
                    if (b >= 0x30 && b <= 0x39) d = b - 0x30;
                    else if (last && signed && b >= 0x70 && b <= 0x79)
                    {
                        d = b - 0x70;
                        neg = true;
                    }
                    else throw Fail.Parse("桁が不正です", null, DecimalFormatErrorCodes.BadDigitByte);
                }
                else
                {
                    if (last && signed)
                    {
                        string ch = b < 128 ? ((char)b).ToString() : "";
                        int p = ch.Length > 0 ? PosLetters.IndexOf(ch, StringComparison.Ordinal) : -1;
                        int q = ch.Length > 0 ? NegLetters.IndexOf(ch, StringComparison.Ordinal) : -1;
                        if (p >= 0) d = p;
                        else if (q >= 0)
                        {
                            d = q;
                            neg = true;
                        }
                        else throw Fail.Parse("符号の文字が不正です", null, DecimalFormatErrorCodes.BadSign);
                    }
                    else if (b >= 0x30 && b <= 0x39) d = b - 0x30;
                    else throw Fail.Parse("桁が不正です", null, DecimalFormatErrorCodes.BadDigitByte);
                }
                sb.Append((char)('0' + d));
            }
            return sb.ToString();
        }

        /// <summary>値をゾーン 10 進にする。style: 0 EBCDIC・1 EBCDIC 拡張・2 ASCII（負は 0x70〜0x79）・3 ASCII の文字の符号（正 { A〜I・負 } J〜R）。positiveSign は EBCDIC だけ（0 C・1 F）</summary>
        public static byte[] Encode(long value, int digits, bool signed, int style, int positiveSign, int overflow)
        {
            try
            {
                DfCore.CheckEnum(style, 4);
                DfCore.CheckEnum(positiveSign, 2);
                DfCore.CheckEnum(overflow, 2);
                Num.CheckLongArg(value);
                DfCore.CheckDigits(digits);
                bool neg;
                long a = DfCore.StoreMagnitude(value, digits, signed, overflow, out neg);
                string ds = Num.Str(a).PadLeft(digits, '0');
                var res = new byte[digits];
                bool ebcdic = style == 0 || style == 1;
                for (int i = 0; i < digits; i++)
                {
                    int d = ds[i] - '0';
                    bool last = i == digits - 1;
                    if (ebcdic)
                    {
                        int zone = 0xF;
                        if (last && signed) zone = neg ? 0xD : (positiveSign == 0 ? 0xC : 0xF);
                        res[i] = (byte)(zone * 16 + d);
                    }
                    else if (style == 2) res[i] = (byte)((last && signed && neg ? 0x70 : 0x30) + d);
                    else if (last && signed) res[i] = (byte)(neg ? NegLetters[d] : PosLetters[d]);
                    else res[i] = (byte)(0x30 + d);
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookZonedEncode, new object[] { value, digits, signed, style, positiveSign, overflow }))
            {
                throw;
            }
        }

        /// <summary>ゾーン 10 進を読む。読めなければ !PARSE。31 バイトを超える・18 桁を超える値は !RANGE</summary>
        public static long Decode(byte[] data, int style, bool signed)
        {
            try
            {
                DfCore.CheckEnum(style, 4);
                bool neg;
                string digits = Read(data, style, signed, out neg);
                if (data.Length > DfCore.MaxZonedBytes) throw Fail.Range("バイト数が多すぎます", DecimalFormatErrorCodes.TooManyBytes);
                return DfCore.Finish(digits, neg);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookZonedDecode, new object[] { data, style, signed }))
            {
                throw;
            }
        }

        /// <summary>ゾーン 10 進として正しいか。形が読めなければ偽。style の番号の誤りは !INVALID</summary>
        public static bool IsValid(byte[] data, int style, bool signed)
        {
            try
            {
                DfCore.CheckEnum(style, 4);
                try
                {
                    bool neg;
                    Read(data, style, signed, out neg);
                }
                catch (HikariKitException)   // Read が投げるのは形の誤り（Parse）だけ
                {
                    return false;
                }
                return true;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookZonedIsValid, new object[] { data, style, signed }))
            {
                throw;
            }
        }
    }

    /// <summary>バイナリ（COMP）。桁数でバイト数が決まる（table 0 は 2-4-8・1 は 1-2-4-8）</summary>
    public static class Binary
    {
        private static int BinSize(int digits, int table)
        {
            if (table == 0) return digits <= 4 ? 2 : digits <= 9 ? 4 : 8;
            return digits <= 2 ? 1 : digits <= 4 ? 2 : digits <= 9 ? 4 : 8;
        }

        /// <summary>桁数 → バイト数</summary>
        public static int Size(int digits, int table)
        {
            try
            {
                DfCore.CheckEnum(table, 2);
                DfCore.CheckDigits(digits);
                return BinSize(digits, table);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookBinarySize, new object[] { digits, table }))
            {
                throw;
            }
        }

        /// <summary>値をバイナリにする。endian: 0 ビッグ・1 リトル。overflow: 0 入らなければ !RANGE・1 桁数で上位を切り捨てる・2 TRUNC(BIN)（バイト数の境界で切る・2 の補数）</summary>
        public static byte[] Encode(long value, int digits, bool signed, int endian, int table, int overflow)
        {
            try
            {
                DfCore.CheckEnum(endian, 2);
                DfCore.CheckEnum(table, 2);
                DfCore.CheckEnum(overflow, 3);
                Num.CheckLongArg(value);
                DfCore.CheckDigits(digits);
                int size = BinSize(digits, table);
                BigInteger mod = BigInteger.One << (size * 8);
                BigInteger v;
                if (overflow == 2) v = Num.FloorMod(value, mod);
                else
                {
                    bool neg;
                    long a = DfCore.StoreMagnitude(value, digits, signed, overflow, out neg);
                    v = Num.FloorMod(neg ? -a : a, mod);
                }
                var res = new byte[size];
                for (int i = 0; i < size; i++)
                {
                    int b = (int)(v & 0xFF);
                    v >>= 8;
                    res[endian == 0 ? size - 1 - i : i] = (byte)b;
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookBinaryEncode, new object[] { value, digits, signed, endian, table, overflow }))
            {
                throw;
            }
        }

        /// <summary>バイナリを読む。長さが合わなければ !PARSE。check なら PICTURE の桁数に収まらない値は !RANGE</summary>
        public static long Decode(byte[] data, int digits, bool signed, int endian, int table, bool check)
        {
            try
            {
                DfCore.CheckEnum(endian, 2);
                DfCore.CheckEnum(table, 2);
                DfCore.CheckDigits(digits);
                int size = BinSize(digits, table);
                if (data.Length != size) throw Fail.Parse("バイト数が合いません", null, DecimalFormatErrorCodes.ByteLengthMismatch);
                BigInteger v = BigInteger.Zero;
                for (int i = 0; i < size; i++) v = (v << 8) + data[endian == 0 ? i : size - 1 - i];
                if (signed && v >= (BigInteger.One << (size * 8 - 1))) v -= BigInteger.One << (size * 8);
                if (BigInteger.Abs(v) > long.MaxValue) throw Fail.Range("64 ビットに入りません", BizcoreErrorCodes.Int64Overflow);
                if (check && BigInteger.Abs(v) >= Num.Pow10(digits)) throw Fail.Range("PICTURE の桁数に収まりません", DecimalFormatErrorCodes.PictureOverflow);
                return (long)v;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookBinaryDecode, new object[] { data, digits, signed, endian, table, check }))
            {
                throw;
            }
        }
    }
}
