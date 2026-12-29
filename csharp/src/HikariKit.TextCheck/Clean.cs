using System;
using System.Collections.Generic;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.TextCheck
{
    /// <summary>文字の整え。空白の範囲 scope 0 空白類（U+0020・U+3000・U+00A0・タブ）・1 Unicode の White_Space 全部</summary>
    public static class Clean
    {
        private const char BomChar = '﻿';

        private static readonly HashSet<int> WsSpaces = new HashSet<int> { 0x20, 0x3000, 0xA0, 0x09 };
        private static readonly HashSet<int> WsAll = MakeWsAll();

        private static HashSet<int> MakeWsAll()
        {
            var h = new HashSet<int> { 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000 };
            for (int i = 0x2000; i < 0x200B; i++) h.Add(i);
            return h;
        }

        private static HashSet<int> Ws(int scope)
        {
            if (scope == 0) return WsSpaces;
            if (scope == 1) return WsAll;
            throw Fail.Invalid(null, "空白の範囲の番号が不正です", ComErrorCodes.BadEnum);
        }

        /// <summary>前後の空白を取り除く。mode 0 両端・1 前だけ・2 後ろだけ</summary>
        public static string Trim(string s, int scope, int mode)
        {
            try
            {
                HashSet<int> ws = Ws(scope);
                if (mode < 0 || mode > 2) throw Fail.Invalid(null, "取り除く側の番号が不正です", ComErrorCodes.BadEnum);
                int a = 0, b = s.Length;
                if (mode == 0 || mode == 1)
                {
                    while (a < b && ws.Contains(s[a])) a++;
                }
                if (mode == 0 || mode == 2)
                {
                    while (b > a && ws.Contains(s[b - 1])) b--;
                }
                return s.Substring(a, b - a);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookCleanTrim, new object[] { s, scope, mode }))
            {
                throw;
            }
        }

        /// <summary>空白の並びを 1 つにする。keep 0 半角空白にする・1 並びの最初の文字を残す</summary>
        public static string SqueezeSpaces(string s, int scope, int keep)
        {
            try
            {
                HashSet<int> ws = Ws(scope);
                if (keep != 0 && keep != 1) throw Fail.Invalid(null, "残し方の番号が不正です", ComErrorCodes.BadEnum);
                var o = new StringBuilder();
                int i = 0;
                while (i < s.Length)
                {
                    if (ws.Contains(s[i]))
                    {
                        int j = i;
                        while (j < s.Length && ws.Contains(s[j])) j++;
                        o.Append(keep == 0 ? ' ' : s[i]);
                        i = j;
                    }
                    else
                    {
                        o.Append(s[i]);
                        i++;
                    }
                }
                return o.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookCleanSqueezeSpaces, new object[] { s, scope, keep }))
            {
                throw;
            }
        }

        /// <summary>CRLF・LF・CR を style（0 CRLF・1 LF・2 CR）にそろえる。U+2028・U+0085・VT・FF は改行として扱わない</summary>
        public static string NormalizeNewline(string s, int style)
        {
            try
            {
                if (style < 0 || style > 2) throw Fail.Invalid(null, "改行の番号が不正です", ComErrorCodes.BadEnum);
                string nl = style == 0 ? "\r\n" : style == 1 ? "\n" : "\r";
                var o = new StringBuilder();
                int i = 0;
                while (i < s.Length)
                {
                    char c = s[i];
                    if (c == '\r')
                    {
                        o.Append(nl);
                        i += (i + 1 < s.Length && s[i + 1] == '\n') ? 2 : 1;
                    }
                    else if (c == '\n')
                    {
                        o.Append(nl);
                        i++;
                    }
                    else
                    {
                        o.Append(c);
                        i++;
                    }
                }
                return o.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookCleanNormalizeNewline, new object[] { s, style }))
            {
                throw;
            }
        }

        /// <summary>先頭が U+FEFF か</summary>
        public static bool HasBom(string s)
        {
            return s.Length > 0 && s[0] == BomChar;
        }

        /// <summary>先頭の U+FEFF を 1 つだけ取り除く</summary>
        public static string StripBom(string s)
        {
            return HasBom(s) ? s.Substring(1) : s;
        }

        /// <summary>先頭が U+FEFF でなければ付ける</summary>
        public static string AddBom(string s)
        {
            return HasBom(s) ? s : BomChar + s;
        }

        /// <summary><see cref="Kind.FindControl"/> と同じ種類の文字を取り除く</summary>
        public static string RemoveControl(string s, int flags)
        {
            try
            {
                Kind.FlagsOk(flags, 15);
                var o = new StringBuilder();
                foreach (int c in CodePoints.ToArray(s))
                {
                    if (!Kind.IsCtl(c, flags)) o.Append(CodePoints.ToStr(c));
                }
                return o.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookCleanRemoveControl, new object[] { s, flags }))
            {
                throw;
            }
        }
    }
}
