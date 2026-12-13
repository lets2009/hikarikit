using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Text;
using MileageTechno.HikariKit.Dates;
using MileageTechno.HikariKit.DatesCalc;

namespace MileageTechno.HikariKit.DatesCalendar.Tests
{
    /// <summary>引数が YYYY-MM-DD の形だが存在しない日（実行役の取り決めでは !INVALID）</summary>
    internal sealed class ArgInvalid : Exception
    {
    }

    /// <summary>全言語共通の正解表（tests/vectors の dates_ext_*.tsv・koyomi_*.tsv）を、関数 id ごとに引いて全件照合する</summary>
    internal static class Vectors
    {
        internal static string Dir()
        {
            string env = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS");
            if (!string.IsNullOrEmpty(env)) return env;
            var dir = new DirectoryInfo(AppContext.BaseDirectory);
            while (dir != null)
            {
                string p = Path.Combine(dir.FullName, "tests", "vectors");
                if (Directory.Exists(p)) return p;
                dir = dir.Parent;
            }
            throw new DirectoryNotFoundException("tests/vectors が見つかりません。環境変数 HIKARIKIT_VECTORS で指定してください");
        }

        /// <summary>関数 fn の行 {a, b, c, d, e, expected}（見出しとコメントを除く）</summary>
        internal static List<string[]> FnRows(string table, string fn)
        {
            var rows = new List<string[]>();
            bool header = true;
            foreach (string line in File.ReadAllLines(Path.Combine(Dir(), table), Encoding.UTF8))
            {
                if (line.StartsWith("#", StringComparison.Ordinal)) continue;
                if (header)
                {
                    header = false;
                    continue;
                }
                string[] c = line.Split('\t');
                if (c.Length == 0 || c[0] != fn) continue;
                var r = new string[6];
                for (int i = 0; i < 6; i++) r[i] = i + 1 < c.Length ? c[i + 1] : "";
                rows.Add(r);
            }
            return rows;
        }

        /// <summary>日付の引数。存在しない日（2100-02-29・0000-01-01）は ArgInvalid</summary>
        internal static DateTime D(string s)
        {
            int y, m, d;
            if (s.Length != 10 || s[4] != '-' || s[7] != '-' || !int.TryParse(s.Substring(0, 4), NumberStyles.None, CultureInfo.InvariantCulture, out y)
                || !int.TryParse(s.Substring(5, 2), NumberStyles.None, CultureInfo.InvariantCulture, out m)
                || !int.TryParse(s.Substring(8, 2), NumberStyles.None, CultureInfo.InvariantCulture, out d))
                throw new ArgumentException("日付の形ではありません: " + s);
            if (y < 1 || m < 1 || m > 12 || d < 1 || d > DateTime.DaysInMonth(y, m)) throw new ArgInvalid();
            return new DateTime(y, m, d);
        }

        internal static int I(string s)
        {
            return int.Parse(s, CultureInfo.InvariantCulture);
        }

        private static string CellEscape(string s)
        {
            return s.Replace("\\", "\\\\").Replace(";", "\\;").Replace("|", "\\|").Replace("\t", "\\t").Replace("\n", "\\n");
        }

        /// <summary>戻り値を実行役の取り決めと同じ書き方の文字列にする</summary>
        internal static string Wire(object v)
        {
            if (v == null) return "!NULL";
            if (v is bool) return (bool)v ? "true" : "false";
            if (v is DateTime) return ((DateTime)v).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
            if (v is string) return (string)v;
            var table = v as List<string[]>;
            if (table != null)
            {
                var rows = new List<string>();
                foreach (string[] r in table)
                {
                    var cells = new List<string>();
                    foreach (string c in r) cells.Add(CellEscape(c));
                    rows.Add(string.Join("|", cells.ToArray()));
                }
                return string.Join(";", rows.ToArray());
            }
            var parts = new List<string>();
            var en = v as System.Collections.IEnumerable;
            if (en != null)
            {
                foreach (object x in en) parts.Add(Wire(x));
                return string.Join("|", parts.ToArray());
            }
            return Convert.ToString(v, CultureInfo.InvariantCulture);
        }

        /// <summary>f() の結果を Wire の書き方で返す。日付モジュールの例外は !RANGE・!INVALID・!PARSE（場所つきは !INVALID@場所）</summary>
        internal static string Outcome(Func<object> f)
        {
            try
            {
                return Wire(f());
            }
            catch (ArgInvalid)
            {
                return "!INVALID";
            }
            catch (HikariKitDateException e)
            {
                string code = "!" + e.Kind.ToString().ToUpperInvariant();
                var located = e as HikariKitLocatedDateException;
                if (located != null && located.Where != null) code += "@" + located.Where;
                return code;
            }
        }

        /// <summary>
        /// fns（関数 id → 引数の文字列 a〜e を受ける関数）を、正解表 tables の行で全件照合する。どの関数にも 1 行以上あること、
        /// 不一致が無いことを確かめる。照合した行数を返す。
        /// </summary>
        internal static int Check(string[] tables, SortedDictionary<string, Func<string[], object>> fns)
        {
            int count = 0;
            foreach (var kv in fns)
            {
                var rows = new List<string[]>();
                foreach (string t in tables) rows.AddRange(FnRows(t, kv.Key));
                Xunit.Assert.True(rows.Count > 0, "正解表に行がありません: " + kv.Key);
                var ng = new List<string>();
                foreach (string[] r in rows)
                {
                    string[] args = r;
                    string got = Outcome(() => kv.Value(args));
                    if (got != r[5]) ng.Add(kv.Key + " [" + string.Join(", ", r, 0, 5) + "]\n  期待=[" + r[5] + "]\n  結果=[" + got + "]");
                }
                Xunit.Assert.True(ng.Count == 0, kv.Key + ": " + ng.Count + " 件の不一致（" + rows.Count + " 件中）\n"
                    + string.Join("\n", ng.GetRange(0, Math.Min(10, ng.Count)).ToArray()));
                count += rows.Count;
            }
            return count;
        }
    }
}
