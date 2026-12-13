using System.Collections.Generic;
using System.Text;

namespace MileageTechno.HikariKit.Text
{
    /// <summary>コードポイント単位で文字列を扱う補助（Java の codePointAt などに相当）。対になっていないサロゲートはそのまま 1 文字として返す。</summary>
    internal static class CodePoints
    {
        /// <summary>位置 i のコードポイント。長さ（UTF-16 の単位数）は <see cref="Length"/></summary>
        internal static int At(string s, int i)
        {
            char c = s[i];
            if (char.IsHighSurrogate(c) && i + 1 < s.Length && char.IsLowSurrogate(s[i + 1]))
            {
                return char.ConvertToUtf32(c, s[i + 1]);
            }
            return c;
        }

        /// <summary>コードポイントの UTF-16 での長さ（1 か 2）</summary>
        internal static int Length(int cp)
        {
            return cp >= 0x10000 ? 2 : 1;
        }

        /// <summary>コードポイントを末尾に足す（対になっていないサロゲートもそのまま）</summary>
        internal static void Append(StringBuilder sb, int cp)
        {
            if (cp >= 0x10000)
            {
                sb.Append(char.ConvertFromUtf32(cp));
            }
            else
            {
                sb.Append((char)cp);
            }
        }

        /// <summary>コードポイントの文字列</summary>
        internal static string ToStr(int cp)
        {
            var sb = new StringBuilder(2);
            Append(sb, cp);
            return sb.ToString();
        }

        /// <summary>文字列をコードポイントの配列にする</summary>
        internal static int[] ToArray(string s)
        {
            var list = new List<int>(s.Length);
            for (int i = 0; i < s.Length; i += Length(list[list.Count - 1]))
            {
                list.Add(At(s, i));
            }
            return list.ToArray();
        }

        /// <summary>配列の [from, to) を文字列にする</summary>
        internal static string FromArray(int[] cps, int from, int to)
        {
            var sb = new StringBuilder();
            for (int i = from; i < to; i++)
            {
                Append(sb, cps[i]);
            }
            return sb.ToString();
        }
    }
}
