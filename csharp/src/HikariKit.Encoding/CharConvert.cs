using System;
using System.Collections.Generic;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.CharEncoding
{
    /// <summary>
    /// 外字の置き換え表（<c>U+XXXX=U+YYYY,U+ZZZZ;…</c>）の適用。
    /// 文字の位置は「文字（コードポイント）の 0 始まり」、バイト列の位置は「バイトの 0 始まり」。
    /// （クラス名は <c>System.Convert</c> と紛れないよう <c>CharConvert</c> にした。関数 id は <c>encoding.convert.*</c>）
    /// </summary>
    public static class CharConvert
    {
        /// <summary>置き換え表の項目数の上限</summary>
        internal const int MaxMap = 10000;
        private const string HexDigits = "0123456789abcdefABCDEF";

        private static long ParseU(string tok)
        {
            if (!tok.StartsWith("U+", System.StringComparison.Ordinal)) return -1;
            string h = tok.Substring(2);
            if (h.Length < 4 || h.Length > 6) return -1;
            foreach (char c in h) if (HexDigits.IndexOf(c) < 0) return -1;
            long v = System.Convert.ToInt64(h, 16);
            if (v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF)) return -1;
            return v;
        }

        /// <summary>置き換え表 → {元の 1 文字: 置き換えの文字の並び}。誤りは !INVALID@map:何番目（1 始まり）</summary>
        internal static Dictionary<int, int[]> ParseMap(string m)
        {
            var o = new Dictionary<int, int[]>();
            if (m.Length == 0) return o;
            string[] items = m.Split(';');
            if (items.Length > MaxMap) throw Fail.Range("置き換え表の項目が多すぎます", EncodingErrorCodes.TableTooLarge);
            for (int n = 1; n <= items.Length; n++)
            {
                string item = items[n - 1];
                string where = "map:" + Num.Str(n);
                int eq = item.IndexOf('=');
                if (eq < 0) throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadReplaceTable);
                string left = item.Substring(0, eq), right = item.Substring(eq + 1);
                long src = ParseU(left);
                if (src < 0) throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadReplaceTable);
                var dst = new List<int>();
                if (right.Length != 0)
                {
                    foreach (string tok in right.Split(','))
                    {
                        long v = ParseU(tok);
                        if (v < 0) throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadReplaceTable);
                        dst.Add((int)v);
                    }
                }
                if (dst.Count > 8 || o.ContainsKey((int)src)) throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadReplaceTable);
                o[(int)src] = dst.ToArray();
            }
            return o;
        }

        /// <summary>置き換え表（<c>U+301C=U+FF5E</c> を <c>;</c> でつなぐ。右が空なら削除）を 1 回だけ適用する。誤りは !INVALID@map:何番目</summary>
        public static string ApplyReplaceTable(string s, string replaceMap)
        {
            try
            {
                Dictionary<int, int[]> mp = ParseMap(replaceMap);
                var sb = new StringBuilder();
                foreach (int c in CodePoints.ToArray(s))
                {
                    int[] r;
                    if (mp.TryGetValue(c, out r))
                    {
                        foreach (int x in r) sb.Append(CodePoints.ToStr(x));
                    }
                    else sb.Append(CodePoints.ToStr(c));
                }
                return sb.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookConvertApplyReplaceTable, new object[] { s, replaceMap }))
            {
                throw;
            }
        }
    }
}
