using System.Globalization;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Time
{
    /// <summary>読み取りの関数が使う小さな部品（内部用）</summary>
    internal static class TimeText
    {
        /// <summary>人が書いた文字を読む前の整形: 全角英数を半角にして、前後の空白（半角空白・タブ・CR・LF）を取る</summary>
        public static string ReadText(string text)
        {
            string s = Tables.FullwidthAsciiToHalf(text);
            int a = 0, b = s.Length;
            while (a < b && IsWs(s[a])) a++;
            while (b > a && IsWs(s[b - 1])) b--;
            return s.Substring(a, b - a);
        }

        private static bool IsWs(char c)
        {
            return c == ' ' || c == '\t' || c == '\r' || c == '\n';
        }

        /// <summary>ASCII の 0〜9 だけか（空は偽）</summary>
        public static bool Digits(string s)
        {
            return Num.IsAsciiDigits(s);
        }

        /// <summary>ASCII の数字だけの文字列（18 桁以内）の値</summary>
        public static long Val(string s)
        {
            long v = 0;
            for (int i = 0; i < s.Length; i++) v = v * 10 + (s[i] - '0');
            return v;
        }

        /// <summary>整数を 0 埋めの文字にする</summary>
        public static string Pad(long v, int width)
        {
            return v.ToString("D" + width.ToString(CultureInfo.InvariantCulture), CultureInfo.InvariantCulture);
        }

        /// <summary>整数を文字にする</summary>
        public static string S(long v)
        {
            return v.ToString(CultureInfo.InvariantCulture);
        }

        /// <summary>最初の区切りで 2 つに分ける（区切りが無ければ false）</summary>
        public static bool Partition(string s, string sep, out string head, out string tail)
        {
            int i = s.IndexOf(sep, System.StringComparison.Ordinal);
            if (i < 0)
            {
                head = s;
                tail = "";
                return false;
            }
            head = s.Substring(0, i);
            tail = s.Substring(i + sep.Length);
            return true;
        }
    }
}
