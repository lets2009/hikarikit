// 値の読み書き（docs/runner-protocol.md「値の書き方」）
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;

namespace HikariKitRunner
{
    /// <summary>引数の形・型の誤り（!PROTOCOL）</summary>
    public sealed class ProtocolException : Exception
    {
        public ProtocolException(string message) : base(message) { }
    }

    /// <summary>実行役が自分で返すエラー（表記 Code は !INVALID など）</summary>
    public sealed class Err : Exception
    {
        public string Code { get; private set; }
        public Err(string code, string message) : base(message) { Code = code; }
    }

    /// <summary>関数 1 つ分: 引数の型の並び（末尾 ? は省略可）・戻り値の型・呼び出し</summary>
    public sealed class Fn
    {
        public string[] Types;
        public string Ret;
        public Func<object[], object> Call;
    }

    public static class Values
    {
        public const string Null = "!NULL";
        private static readonly Regex DateRe = new Regex(@"^[0-9]{4}-[0-9]{2}-[0-9]{2}\z");
        private static readonly Regex IntRe = new Regex(@"^-?[0-9]+\z");

        public static string Unescape(string s)
        {
            if (s.IndexOf('\\') < 0) return s;
            var sb = new StringBuilder();
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i];
                if (c == '\\' && i + 1 < s.Length && (s[i + 1] == 't' || s[i + 1] == 'n' || s[i + 1] == 'r' || s[i + 1] == '\\'))
                {
                    char n = s[i + 1];
                    sb.Append(n == 't' ? '\t' : n == 'n' ? '\n' : n == 'r' ? '\r' : '\\');
                    i++;
                }
                else sb.Append(c);
            }
            return sb.ToString();
        }

        public static string Escape(string s)
        {
            return s.Replace("\\", "\\\\").Replace("\t", "\\t").Replace("\n", "\\n").Replace("\r", "\\r");
        }

        /// <summary>表・リスト用: 「\」で始まる 2 文字を 1 つとして区切る（要素の「\」はまだ外さない）</summary>
        private static List<string> SplitUnescaped(string s, char sep)
        {
            var parts = new List<string>();
            var cur = new StringBuilder();
            int i = 0;
            while (i < s.Length)
            {
                char c = s[i];
                if (c == '\\' && i + 1 < s.Length)
                {
                    cur.Append(s, i, 2);
                    i += 2;
                }
                else if (c == sep)
                {
                    parts.Add(cur.ToString());
                    cur.Length = 0;
                    i++;
                }
                else
                {
                    cur.Append(c);
                    i++;
                }
            }
            parts.Add(cur.ToString());
            return parts;
        }

        private static string CellUnescape(string s)
        {
            var sb = new StringBuilder();
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i];
                if (c == '\\' && i + 1 < s.Length && ";|\\tnr".IndexOf(s[i + 1]) >= 0)
                {
                    char n = s[i + 1];
                    sb.Append(n == 't' ? '\t' : n == 'n' ? '\n' : n == 'r' ? '\r' : n);
                    i++;
                }
                else sb.Append(c);
            }
            return sb.ToString();
        }

        private static string CellEscape(string s)
        {
            return s.Replace("\\", "\\\\").Replace(";", "\\;").Replace("|", "\\|").Replace("\t", "\\t").Replace("\n", "\\n").Replace("\r", "\\r");
        }

        public static List<string[]> ParseTable(string s)
        {
            var rows = new List<string[]>();
            if (s.Length == 0) return rows;
            foreach (string r in SplitUnescaped(s, ';'))
            {
                var cells = new List<string>();
                foreach (string c in SplitUnescaped(r, '|')) cells.Add(CellUnescape(c));
                rows.Add(cells.ToArray());
            }
            return rows;
        }

        public static string FormatTable(IEnumerable<string[]> rows)
        {
            var rs = new List<string>();
            foreach (string[] r in rows)
            {
                var cs = new List<string>();
                foreach (string c in r) cs.Add(CellEscape(c));
                rs.Add(string.Join("|", cs));
            }
            return string.Join(";", rs);
        }

        public static object Parse(string t, string s)
        {
            if (t.StartsWith("list:", StringComparison.Ordinal))
            {
                string item = t.Substring(5);
                var list = new List<object>();
                if (s.Length > 0)
                    foreach (string x in SplitUnescaped(s, '|')) list.Add(Parse(item, CellUnescape(x)));
                return list;
            }
            switch (t)
            {
                case "int":
                case "long":
                case "enum":
                    if (!IntRe.IsMatch(s)) throw new ProtocolException("整数ではありません: " + s);
                    long v;
                    // int・enum は 32 ビット、long は 64 ビットに入る値だけ（外は !PROTOCOL。docs/boundary-rules.md の 2.3）
                    if (!long.TryParse(s, NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture, out v))
                        throw new ProtocolException("整数の範囲を超えています: " + s);
                    if (t != "long" && (v > int.MaxValue || v < int.MinValue))
                        throw new ProtocolException("整数の範囲を超えています: " + s);
                    return t == "long" ? (object)v : (object)(int)v;
                case "string":
                    return Unescape(s);
                case "bool":
                    if (s != "true" && s != "false") throw new ProtocolException("true / false ではありません: " + s);
                    return s == "true";
                case "date":
                    if (!DateRe.IsMatch(s)) throw new ProtocolException("日付（YYYY-MM-DD）ではありません: " + s);
                    DateTime d;
                    if (!DateTime.TryParseExact(s, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out d))
                        throw new Err("!INVALID", "[HK-COM-0002] 存在しない日付です: " + s);      // 形は合うが存在しない日（2100-02-29・0000-01-01）
                    return d;
                case "bytes":
                    if (s.Length % 2 != 0) throw new ProtocolException("16 進ではありません");
                    var b = new byte[s.Length / 2];
                    for (int i = 0; i < b.Length; i++)
                    {
                        int hi = Hex(s[2 * i]), lo = Hex(s[2 * i + 1]);
                        if (hi < 0 || lo < 0) throw new ProtocolException("16 進ではありません");
                        b[i] = (byte)(hi * 16 + lo);
                    }
                    return b;
                case "table":
                    return ParseTable(s);
            }
            throw new ProtocolException("知らない型: " + t);
        }

        private static int Hex(char c)
        {
            if (c >= '0' && c <= '9') return c - '0';
            if (c >= 'a' && c <= 'f') return c - 'a' + 10;
            return -1;
        }

        public static string Format(string t, object v)
        {
            if (v == null) return Null;
            if (t.StartsWith("list:", StringComparison.Ordinal))
            {
                var parts = new List<string>();
                foreach (object x in (System.Collections.IEnumerable)v) parts.Add(Format(t.Substring(5), x));
                return string.Join("|", parts.ToArray());
            }
            switch (t)
            {
                case "int":
                case "long":
                case "enum":
                    return Convert.ToInt64(v, CultureInfo.InvariantCulture).ToString(CultureInfo.InvariantCulture);
                case "string":
                    return Escape((string)v);
                case "bool":
                    return (bool)v ? "true" : "false";
                case "date":
                    return ((DateTime)v).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
                case "bytes":
                    var sb = new StringBuilder();
                    foreach (byte x in (byte[])v) sb.Append(x.ToString("x2", CultureInfo.InvariantCulture));
                    return sb.ToString();
                case "table":
                    return FormatTable((IEnumerable<string[]>)v);
            }
            throw new ProtocolException("知らない型: " + t);
        }

        /// <summary>list:date の引数を DateTime のリストにする</summary>
        public static List<DateTime> Dates(object o)
        {
            var r = new List<DateTime>();
            foreach (object x in (List<object>)o) r.Add((DateTime)x);
            return r;
        }

        /// <summary>表の欄の整数: 引数の int・long と同じ書き方（ASCII の -?[0-9]+・64 ビット）。読めなければ製品の引数の誤り !INVALID</summary>
        public static long Cell(string s, string what)
        {
            long v;
            if (!IntRe.IsMatch(s) || !long.TryParse(s, NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture, out v))
                throw new Err("!INVALID", "[HK-MONEY-0006] " + what + "が整数ではありません: " + (s.Length > 40 ? s.Substring(0, 40) : s));
            return v;
        }

        public static string[] Row(params object[] cells)
        {
            var r = new string[cells.Length];
            for (int i = 0; i < cells.Length; i++)
                r[i] = Convert.ToString(cells[i], CultureInfo.InvariantCulture);
            return r;
        }

        /// <summary>列挙の番号が lo〜hi の外なら !INVALID</summary>
        public static int Enum(object code, params int[] allowed)
        {
            int c = (int)code;
            foreach (int a in allowed) if (a == c) return c;
            throw new Err("!INVALID", "[HK-COM-0001] 列挙の番号が不正です: " + c);
        }
    }
}
