using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;

namespace MileageTechno.HikariKit.Number
{
    /// <summary>
    /// 電話番号・郵便番号の整形。
    /// <para>電話番号の固定電話の区切り（市外局番の長さ）は、総務省「電気通信番号指定状況」の
    /// 固定電話（0AB～J 番号）のデータによる。元データで市外局番が決まらない番号
    /// （まだ使われていない番号の範囲など）はエラーにする。</para>
    /// </summary>
    public static class PhoneNumbers
    {
        private static readonly Dictionary<string, int> Rules = BuildRules();

        private static Dictionary<string, int> BuildRules()
        {
            var map = new Dictionary<string, int>(StringComparer.Ordinal);
            foreach (string r in PhoneAreaTable.Rules.Split(';'))
            {
                int eq = r.IndexOf('=');
                map[r.Substring(0, eq)] = int.Parse(r.Substring(eq + 1), CultureInfo.InvariantCulture);
            }
            return map;
        }

        /// <summary>
        /// 電話番号をハイフン区切りにする。
        /// <list type="bullet">
        /// <item><description>受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
        /// （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）</description></item>
        /// <item><description>固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）</description></item>
        /// <item><description>携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678</description></item>
        /// <item><description>0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567</description></item>
        /// </list>
        /// 上のどれにも当たらないものは <see cref="HikariKitNumberException"/>。
        /// </summary>
        public static string FormatPhone(string s)
        {
            try
            {
                string d = PhoneDigits(s);
                if (d == null || !d.StartsWith("0", StringComparison.Ordinal))
                {
                    throw Invalid(s, NumberErrorCodes.CannotFormatPhone);
                }
                int n = d.Length;
                if (n == 11 && d.StartsWith("0800", StringComparison.Ordinal))
                {
                    return d.Substring(0, 4) + "-" + d.Substring(4, 3) + "-" + d.Substring(7);
                }
                if (n == 11)
                {
                    string p3 = d.Substring(0, 3);
                    if (p3 == "070" || p3 == "080" || p3 == "090" || p3 == "060" || p3 == "050" || p3 == "020")
                    {
                        return p3 + "-" + d.Substring(3, 4) + "-" + d.Substring(7);
                    }
                }
                if (n == 10)
                {
                    string p4 = d.Substring(0, 4);
                    if (p4 == "0120" || p4 == "0570" || p4 == "0990" || p4 == "0180")
                    {
                        return p4 + "-" + d.Substring(4, 3) + "-" + d.Substring(7);
                    }
                    if (d[1] != '0')
                    {
                        for (int k = 6; k >= 2; k--)
                        {
                            int len;
                            if (Rules.TryGetValue(d.Substring(0, k), out len))
                            {
                                return d.Substring(0, len) + "-" + d.Substring(len, 6 - len) + "-" + d.Substring(6);
                            }
                        }
                    }
                }
                throw Invalid(s, NumberErrorCodes.CannotFormatPhone);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumberErrorCodes.LookPhoneNumbersFormatPhone, new object[] { s }))
            {
                throw;
            }
        }

        /// <summary>電話番号として整形できれば true</summary>
        public static bool IsValidPhone(string s)
        {
            try
            {
                FormatPhone(s);
                return true;
            }
            catch (HikariKitNumberException)
            {
                return false;
            }
        }

        /// <summary>数字だけにする（+81 は 0 に）。使えない文字があれば null</summary>
        private static string PhoneDigits(string s)
        {
            if (s == null)
            {
                return null;
            }
            var sb = new StringBuilder();
            foreach (char ch in s)
            {
                char c = ch;
                if (c >= '０' && c <= '９')
                {
                    c = (char)(c - 0xFEE0);
                }
                else if (c == '＋')
                {
                    c = '+';
                }
                if ((c >= '0' && c <= '9') || c == '+')
                {
                    sb.Append(c);
                }
                else if (" 　-‐−ー－―()（）.".IndexOf(c) < 0)
                {
                    return null;
                }
            }
            string d = sb.ToString();
            if (d.StartsWith("+81", StringComparison.Ordinal))
            {
                d = "0" + d.Substring(3);
            }
            return d.IndexOf('+') >= 0 ? null : d;
        }

        /// <summary>
        /// 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
        /// 7 桁でなければ <see cref="HikariKitNumberException"/>（実在するかは確かめない）。
        /// </summary>
        public static string FormatPostalCode(string s)
        {
            try
            {
                if (s == null)
                {
                    throw Invalid(null, NumberErrorCodes.CannotFormatPostal);
                }
                string t = s;
                int a = 0;
                int b = t.Length;
                while (a < b && (t[a] == ' ' || t[a] == '　'))
                {
                    a++;
                }
                while (b > a && (t[b - 1] == ' ' || t[b - 1] == '　'))
                {
                    b--;
                }
                t = t.Substring(a, b - a);
                if (t.StartsWith("〒", StringComparison.Ordinal))
                {
                    t = t.Substring(1);
                }
                t = CheckDigits.Normalize(t);
                if (t.Length != 7)
                {
                    throw Invalid(s, NumberErrorCodes.CannotFormatPostal);
                }
                for (int i = 0; i < 7; i++)
                {
                    if (t[i] < '0' || t[i] > '9')
                    {
                        throw Invalid(s, NumberErrorCodes.CannotFormatPostal);
                    }
                }
                return t.Substring(0, 3) + "-" + t.Substring(3);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumberErrorCodes.LookPhoneNumbersFormatPostalCode, new object[] { s }))
            {
                throw;
            }
        }

        private static HikariKitNumberException Invalid(string s, string errorCode = null)
        {
            return new HikariKitNumberException("整形できない番号です", errorCode);
        }
    }
}
