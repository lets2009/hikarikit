using System;
using System.Text;

namespace MileageTechno.HikariKit.Text
{
    /// <summary>
    /// CP932（Windows の Shift_JIS）で表せない文字の検出。
    /// 「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
    /// 〜（波ダッシュ U+301C）や −（マイナス U+2212）は Shift_JIS に変換できるように見えて、
    /// Windows で読み戻すと ～ や － に化ける。これらも「表せない」として扱い、
    /// <see cref="ToCp932Safe"/> で化けない字に置き換えられる。
    /// </summary>
    public static class Cp932
    {
        private static readonly byte[] Bits = Convert.FromBase64String(Cp932Table.BitsBase64);

        // 化けやすい 7 文字と、その置き換え先
        private const string Unsafe = "〜−‖¢£¬—";
        private const string Safe = "～－∥￠￡￢―";

        /// <summary>そのコードポイントを CP932 で表せるか</summary>
        public static bool IsCp932Char(int codePoint)
        {
            if (codePoint < 0 || codePoint > 0xFFFF)
            {
                return false;
            }
            return (Bits[codePoint >> 3] & (1 << (codePoint & 7))) != 0;
        }

        /// <summary>全部 CP932 で表せるなら true</summary>
        public static bool IsCp932(string s)
        {
            return FindNonCp932(s) < 0;
        }

        /// <summary>CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1</summary>
        public static int FindNonCp932(string s)
        {
            if (s == null) throw new ArgumentNullException(nameof(s));
            int idx = 0;
            for (int i = 0; i < s.Length; idx++)
            {
                int c = CodePoints.At(s, i);
                if (!IsCp932Char(c))
                {
                    return idx;
                }
                i += CodePoints.Length(c);
            }
            return -1;
        }

        /// <summary>化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える</summary>
        public static string ToCp932Safe(string s)
        {
            if (s == null) throw new ArgumentNullException(nameof(s));
            var sb = new StringBuilder(s.Length);
            foreach (char c in s)
            {
                int k = Unsafe.IndexOf(c);
                sb.Append(k >= 0 ? Safe[k] : c);
            }
            return sb.ToString();
        }
    }
}
