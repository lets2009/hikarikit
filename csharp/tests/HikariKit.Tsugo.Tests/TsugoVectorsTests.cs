using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using Xunit;

namespace MileageTechno.HikariKit.Tsugo.Tests
{
    /// <summary>全言語共通の正解表（tests/vectors/tsugo_*.tsv）で照合する</summary>
    public class TsugoVectorsTests
    {
        private static string Dir()
        {
            string env = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS");
            if (!string.IsNullOrEmpty(env)) return env;
            var dir = new DirectoryInfo(AppContext.BaseDirectory);
            while (dir != null)
            {
                string p = Path.Combine(dir.FullName, "tests", "vectors");
                if (File.Exists(Path.Combine(p, "tsugo_find.tsv"))) return p;
                dir = dir.Parent;
            }
            throw new DirectoryNotFoundException("tests/vectors が見つかりません。環境変数 HIKARIKIT_VECTORS で指定してください");
        }

        /// <summary>コメント（#）・空行・見出しを除いた行。タブで分け、末尾の空の列も残す</summary>
        private static List<string[]> Read(string name)
        {
            var rows = new List<string[]>();
            bool header = true;
            foreach (string line in File.ReadAllLines(Path.Combine(Dir(), name), Encoding.UTF8))
            {
                if (line.StartsWith("#", StringComparison.Ordinal) || line.Length == 0) continue;
                if (header) { header = false; continue; }
                rows.Add(line.Split('\t'));
            }
            return rows;
        }

        /// <summary>表の書き方（行 ; 列 |。セルの中の ; | \ は \ で逃がす）で区切る。「\」で始まる 2 文字は 1 つとして扱う。</summary>
        private static List<string> SplitEsc(string s, char sep)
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

        private static string Unesc(string s)
        {
            var o = new StringBuilder();
            int i = 0;
            while (i < s.Length)
            {
                if (s[i] == '\\' && i + 1 < s.Length)
                {
                    o.Append(s[i + 1]);
                    i += 2;
                }
                else
                {
                    o.Append(s[i]);
                    i++;
                }
            }
            return o.ToString();
        }

        private static List<IReadOnlyList<string>> ParseTable(string s)
        {
            var rows = new List<IReadOnlyList<string>>();
            if (s.Length == 0) return rows;
            foreach (string r in SplitEsc(s, ';'))
            {
                var cols = new List<string>();
                foreach (string c in SplitEsc(r, '|')) cols.Add(Unesc(c));
                rows.Add(cols);
            }
            return rows;
        }

        private static string Fmt(IReadOnlyList<MatchRow> result)
        {
            var rs = new List<string>();
            foreach (MatchRow r in result) rs.Add(string.Join("|", r.ToList()));
            return string.Join(";", rs);
        }

        /// <summary>成功なら結果、HikariKitTsugoException なら "!INVALID"</summary>
        private static string Run(Func<string> f)
        {
            try
            {
                return f();
            }
            catch (HikariKitTsugoException)
            {
                return "!INVALID";
            }
        }

        private static void Check(List<string> ng, string expect, string got, string label)
        {
            if (expect != got) ng.Add(label + "\n  期待=[" + expect + "]\n  結果=[" + got + "]");
        }

        private static void Done(List<string> ng, int count)
        {
            Assert.True(count > 0);
            Assert.True(ng.Count == 0, ng.Count + " 件の不一致\n" + string.Join("\n", ng.GetRange(0, Math.Min(ng.Count, 10))));
        }

        [Fact]
        public void 突合()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("tsugo_reconcile.tsv"))
            {
                n++;
                string[] c = r;
                Check(ng, c[3], Run(() => Fmt(Match.Reconcile(ParseTable(c[0]), ParseTable(c[1]), c[2]))), "reconcile spec=" + c[2]);
            }
            Done(ng, n);
        }

        [Fact]
        public void 件数()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("tsugo_summary.tsv"))
            {
                n++;
                string[] c = r;
                Check(ng, c[1], Run(() =>
                {
                    var rows = new List<MatchRow>();
                    foreach (var x in ParseTable(c[0])) rows.Add(new MatchRow(x[0], 0, 0, ""));
                    return Match.Summary(rows);
                }), "summary [" + c[0] + "]");
            }
            Done(ng, n);
        }

        [Fact]
        public void 合算()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("tsugo_find.tsv"))
            {
                n++;
                string[] c = r;
                Check(ng, c[3], Run(() =>
                {
                    var amounts = new List<long>();
                    if (c[0].Length > 0)
                        foreach (string x in c[0].Split('|')) amounts.Add(long.Parse(x));
                    return string.Join("|", Combination.Find(amounts, long.Parse(c[1]), c[2]));
                }), "find " + c[0] + " -> " + c[1] + " spec=" + c[2]);
            }
            Done(ng, n);
        }

        [Fact]
        public void 結果の行()
        {
            var l = new List<IReadOnlyList<string>> { new[] { "A", "1" } };
            var r = new List<IReadOnlyList<string>> { new[] { "A", "2" }, new[] { "B", "1" } };
            var res = Match.Reconcile(l, r, "key=1:1;cmp=2:2:amount:0");
            Assert.Equal(new[] { new MatchRow("DIFF", 1, 1, "1"), new MatchRow("RIGHT", 0, 2, "") }, res);
            Assert.Equal("DIFF", res[0].Status);
            Assert.Equal(new[] { "DIFF", "1", "1", "1" }, res[0].ToList());
            Assert.Throws<HikariKitTsugoException>(() => Match.Reconcile(l, r, "key=3:1"));
        }
    }
}
