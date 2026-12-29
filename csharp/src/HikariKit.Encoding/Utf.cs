using System;
using System.Collections.Generic;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.CharEncoding
{
    /// <summary>UTF-8（厳密。最短形のみ・サロゲート・U+10FFFF 超は不可）</summary>
    public static class Utf8
    {
        private static string Decode0(byte[] d)
        {
            var sb = new StringBuilder();
            int i = 0, n = d.Length;
            while (i < n)
            {
                int b = d[i];
                if (b < 0x80)
                {
                    sb.Append((char)b);
                    i++;
                    continue;
                }
                int need, lo, hi;
                if (b >= 0xC2 && b <= 0xDF) { need = 1; lo = 0x80; hi = 0xBF; }
                else if (b == 0xE0) { need = 2; lo = 0xA0; hi = 0xBF; }
                else if ((b >= 0xE1 && b <= 0xEC) || b == 0xEE || b == 0xEF) { need = 2; lo = 0x80; hi = 0xBF; }
                else if (b == 0xED) { need = 2; lo = 0x80; hi = 0x9F; }
                else if (b == 0xF0) { need = 3; lo = 0x90; hi = 0xBF; }
                else if (b >= 0xF1 && b <= 0xF3) { need = 3; lo = 0x80; hi = 0xBF; }
                else if (b == 0xF4) { need = 3; lo = 0x80; hi = 0x8F; }
                else throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf8);
                if (i + need >= n) throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf8);
                if (d[i + 1] < lo || d[i + 1] > hi) throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf8);
                for (int k = 2; k <= need; k++)
                {
                    if (d[i + k] < 0x80 || d[i + k] > 0xBF) throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf8);
                }
                int o;
                if (need == 1) o = ((b & 0x1F) << 6) | (d[i + 1] & 0x3F);
                else if (need == 2) o = ((b & 0x0F) << 12) | ((d[i + 1] & 0x3F) << 6) | (d[i + 2] & 0x3F);
                else o = ((b & 0x07) << 18) | ((d[i + 1] & 0x3F) << 12) | ((d[i + 2] & 0x3F) << 6) | (d[i + 3] & 0x3F);
                sb.Append(CodePoints.ToStr(o));
                i += need + 1;
            }
            return sb.ToString();
        }

        /// <summary>文字列 → UTF-8 のバイト列（BOM は付けない）</summary>
        public static byte[] Encode(string s)
        {
            var o = new List<byte>();
            foreach (int c in CodePoints.ToArray(s))
            {
                if (c < 0x80) o.Add((byte)c);
                else if (c < 0x800)
                {
                    o.Add((byte)(0xC0 | (c >> 6)));
                    o.Add((byte)(0x80 | (c & 0x3F)));
                }
                else if (c < 0x10000)
                {
                    o.Add((byte)(0xE0 | (c >> 12)));
                    o.Add((byte)(0x80 | ((c >> 6) & 0x3F)));
                    o.Add((byte)(0x80 | (c & 0x3F)));
                }
                else
                {
                    o.Add((byte)(0xF0 | (c >> 18)));
                    o.Add((byte)(0x80 | ((c >> 12) & 0x3F)));
                    o.Add((byte)(0x80 | ((c >> 6) & 0x3F)));
                    o.Add((byte)(0x80 | (c & 0x3F)));
                }
            }
            return o.ToArray();
        }

        /// <summary>UTF-8 のバイト列 → 文字列。最短形でない・サロゲート・U+10FFFF 超は !INVALID@不正な並びの先頭のバイト位置。BOM は残す</summary>
        public static string Decode(byte[] data)
        {
            try
            {
                return Decode0(data);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookUtf8Decode, new object[] { data }))
            {
                throw;
            }
        }

        /// <summary>UTF-8 として正しいか</summary>
        public static bool IsValid(byte[] data)
        {
            try
            {
                Decode0(data);
                return true;
            }
            catch (HikariKitException)
            {
                return false;
            }
        }
    }

    /// <summary>UTF-16。endian 0 ビッグ・1 リトル（Decode だけ 2 は先頭の BOM で判定）</summary>
    public static class Utf16
    {
        /// <summary>文字列 → UTF-16 のバイト列。bom が true なら先頭に BOM（U+FEFF）を付ける</summary>
        public static byte[] Encode(string s, int endian, bool bom)
        {
            try
            {
                if (endian != 0 && endian != 1) throw Fail.Invalid(null, "バイト順が不正です", ComErrorCodes.BadEnum);
                var units = new List<int>();
                if (bom) units.Add(0xFEFF);
                foreach (int c0 in CodePoints.ToArray(s))
                {
                    int c = c0;
                    if (c >= 0x10000)
                    {
                        c -= 0x10000;
                        units.Add(0xD800 | (c >> 10));
                        units.Add(0xDC00 | (c & 0x3FF));
                    }
                    else units.Add(c);
                }
                var o = new List<byte>();
                foreach (int u in units)
                {
                    if (endian == 0) { o.Add((byte)(u >> 8)); o.Add((byte)(u & 0xFF)); }
                    else { o.Add((byte)(u & 0xFF)); o.Add((byte)(u >> 8)); }
                }
                return o.ToArray();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookUtf16Encode, new object[] { s, endian, bom }))
            {
                throw;
            }
        }

        /// <summary>
        /// UTF-16 のバイト列 → 文字列。対のないサロゲート・奇数の長さは !INVALID@バイト位置。
        /// endian 2 は先頭の BOM で判定して取り除く（無ければ !INVALID@0）
        /// </summary>
        public static string Decode(byte[] data, int endian)
        {
            var lookEndian = endian;
            try
            {
                if (endian < 0 || endian > 2) throw Fail.Invalid(null, "バイト順が不正です", ComErrorCodes.BadEnum);
                byte[] d = data;
                int start = 0;
                if (endian == 2)
                {
                    if (d.Length >= 2 && d[0] == 0xFE && d[1] == 0xFF) endian = 0;
                    else if (d.Length >= 2 && d[0] == 0xFF && d[1] == 0xFE) endian = 1;
                    else throw Fail.Invalid("0", "不正な値です", EncodingErrorCodes.NoBom);
                    start = 2;
                }
                var sb = new StringBuilder();
                int i = start, n = d.Length;
                while (i < n)
                {
                    if (i + 1 >= n) throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf16);
                    int u = endian == 0 ? ((d[i] << 8) | d[i + 1]) : ((d[i + 1] << 8) | d[i]);
                    if (u >= 0xD800 && u <= 0xDBFF)
                    {
                        if (i + 3 >= n) throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf16);
                        int v = endian == 0 ? ((d[i + 2] << 8) | d[i + 3]) : ((d[i + 3] << 8) | d[i + 2]);
                        if (v < 0xDC00 || v > 0xDFFF) throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf16);
                        sb.Append(CodePoints.ToStr(0x10000 + ((u - 0xD800) << 10) + (v - 0xDC00)));
                        i += 4;
                    }
                    else if (u >= 0xDC00 && u <= 0xDFFF) throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf16);
                    else
                    {
                        sb.Append((char)u);
                        i += 2;
                    }
                }
                return sb.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookUtf16Decode, new object[] { data, lookEndian }))
            {
                throw;
            }
        }
    }

    /// <summary>バイト列の先頭の BOM</summary>
    public static class Bom
    {
        private static bool Starts(byte[] d, params int[] p)
        {
            if (d.Length < p.Length) return false;
            for (int i = 0; i < p.Length; i++) if (d[i] != p[i]) return false;
            return true;
        }

        private static string Kind(byte[] d, out int len)
        {
            if (Starts(d, 0xEF, 0xBB, 0xBF)) { len = 3; return "utf8"; }
            if (Starts(d, 0xFF, 0xFE, 0x00, 0x00)) { len = 4; return "utf32le"; }
            if (Starts(d, 0x00, 0x00, 0xFE, 0xFF)) { len = 4; return "utf32be"; }
            if (Starts(d, 0xFF, 0xFE)) { len = 2; return "utf16le"; }
            if (Starts(d, 0xFE, 0xFF)) { len = 2; return "utf16be"; }
            len = 0;
            return "none";
        }

        /// <summary>BOM の種類: utf8・utf16le・utf16be・utf32le・utf32be・none</summary>
        public static string Detect(byte[] data)
        {
            int len;
            return Kind(data, out len);
        }

        /// <summary>先頭の BOM を取り除く（無ければそのまま）</summary>
        public static byte[] Strip(byte[] data)
        {
            int len;
            Kind(data, out len);
            var r = new byte[data.Length - len];
            System.Array.Copy(data, len, r, 0, r.Length);
            return r;
        }
    }
}
