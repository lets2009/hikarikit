using System;
using System.Collections.Generic;
using System.Text;

namespace MileageTechno.HikariKit.Bizcore
{
    /// <summary>表（行 × 文字列の列）・一覧の引数の確かめと、文字の小さな部品</summary>
    public static class Tables
    {
        /// <summary>
        /// 表の各行の列の数が ncols のどれかでなければ、表の形の誤り（実行役では !PROTOCOL）。行を上から順に確かめる。rows を返す
        /// </summary>
        public static IList<string[]> NeedColumns(IList<string[]> rows, params int[] ncols)
        {
            foreach (string[] r in rows)
            {
                if (Array.IndexOf(ncols, r.Length) < 0)
                    throw Fail.Shape("表の列の数が " + string.Join("・", Array.ConvertAll(ncols, n => n.ToString(System.Globalization.CultureInfo.InvariantCulture))) + " ではありません");
            }
            return rows;
        }

        /// <summary>全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする（Unicode の正規化 NFKC は使わない）</summary>
        public static string FullwidthAsciiToHalf(string s)
        {
            var sb = new StringBuilder(s.Length);
            foreach (char c in s)
            {
                if (c >= 0xFF01 && c <= 0xFF5E) sb.Append((char)(c - 0xFEE0));
                else if (c == 0x3000) sb.Append(' ');
                else sb.Append(c);
            }
            return sb.ToString();
        }
    }

    /// <summary>文字の数え方は Unicode のコードポイント（UTF-16 のサロゲートの組を 1 文字に）。その部品</summary>
    public static class CodePoints
    {
        /// <summary>文字列 → コードポイントの並び</summary>
        public static int[] ToArray(string s)
        {
            var list = new List<int>(s.Length);
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i];
                if (char.IsHighSurrogate(c) && i + 1 < s.Length && char.IsLowSurrogate(s[i + 1]))
                {
                    list.Add(char.ConvertToUtf32(c, s[i + 1]));
                    i++;
                }
                else list.Add(c);
            }
            return list.ToArray();
        }

        /// <summary>コードポイントの数</summary>
        public static int Length(string s)
        {
            int n = 0;
            for (int i = 0; i < s.Length; i++)
            {
                if (char.IsHighSurrogate(s[i]) && i + 1 < s.Length && char.IsLowSurrogate(s[i + 1])) i++;
                n++;
            }
            return n;
        }

        /// <summary>コードポイント 1 つ → 文字列</summary>
        public static string ToStr(int cp)
        {
            if (cp < 0x10000) return ((char)cp).ToString();
            return char.ConvertFromUtf32(cp);
        }

        /// <summary>コードポイントの並び（の一部）→ 文字列</summary>
        public static string FromArray(int[] cps, int start, int count)
        {
            var sb = new StringBuilder();
            for (int i = start; i < start + count; i++) sb.Append(ToStr(cps[i]));
            return sb.ToString();
        }
    }
}
