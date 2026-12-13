using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using Xunit;

namespace MileageTechno.HikariKit.Doitsu.Tests
{
    /// <summary>全言語共通の正解表（tests/vectors/doitsu_*.tsv）で照合する</summary>
    public class DoitsuVectorsTests
    {
        private static string Dir()
        {
            string env = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS");
            if (!string.IsNullOrEmpty(env)) return env;
            var dir = new DirectoryInfo(AppContext.BaseDirectory);
            while (dir != null)
            {
                string p = Path.Combine(dir.FullName, "tests", "vectors");
                if (File.Exists(Path.Combine(p, "doitsu_score_pair.tsv"))) return p;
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

        private static string FmtList(IEnumerable<IReadOnlyList<string>> rows)
        {
            var rs = new List<string>();
            foreach (IReadOnlyList<string> r in rows) rs.Add(string.Join("|", r));
            return string.Join(";", rs);
        }

        /// <summary>成功なら結果、HikariKitDoitsuException なら "!INVALID"</summary>
        private static string Run(Func<string> f)
        {
            try
            {
                return f();
            }
            catch (HikariKitDoitsuException)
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

        /// <summary>list（| 区切り。\| \\ で逃がす）を 1 件にする</summary>
        private static IReadOnlyList<string> ParseList(string s)
        {
            var l = new List<string>();
            foreach (string c in SplitEsc(s, '|')) l.Add(Unesc(c));
            return l;
        }

        [Fact]
        public void 点数()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("doitsu_score_pair.tsv"))
            {
                n++;
                string[] c = r;
                Check(ng, c[3], Run(() => Score.Pair(ParseList(c[0]), ParseList(c[1]), c[2]).ToString()), "pair spec=" + c[2]);
            }
            Done(ng, n);
        }

        [Fact]
        public void 束ね()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("doitsu_cluster_group.tsv"))
            {
                n++;
                string[] c = r;
                Check(ng, c[2], Run(() =>
                {
                    var rows = new List<List<string>>();
                    foreach (var x in Cluster.Group(ParseTable(c[0]), c[1])) rows.Add(new List<string>(x.ToList()));
                    return FmtList(rows);
                }), "group spec=" + c[1]);
            }
            Done(ng, n);
        }

        [Fact]
        public void 組()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("doitsu_cluster_pairs.tsv"))
            {
                n++;
                string[] c = r;
                Check(ng, c[2], Run(() =>
                {
                    var rows = new List<List<string>>();
                    foreach (var x in Cluster.Pairs(ParseTable(c[0]), c[1])) rows.Add(new List<string>(x.ToList()));
                    return FmtList(rows);
                }), "pairs spec=" + c[1]);
            }
            Done(ng, n);
        }

        [Fact]
        public void 結果の行()
        {
            var a = new[] { "サンプル商事株式会社", "03-0000-1234" };
            var b = new[] { "株式会社サンプル商事", "0300001234" };
            PairScore s = Score.Pair(a, b, "fields=1:company:60,2:phone:40");
            Assert.Equal(100, s.Total);
            Assert.Equal(new[] { 1, 2 }, s.Columns);
            Assert.Equal("1:100,2:100", s.Detail());
            Assert.Equal("100|1:100,2:100", s.ToString());
            Assert.Null(Score.Pair(new[] { "x" }, new[] { "" }, "fields=1:exact:1").Points[0]);
            var rows = new List<IReadOnlyList<string>> { a, b };
            var g = Cluster.Group(rows, "fields=1:company:60,2:phone:40");
            Assert.Equal(new GroupRow(2, 1, 1, 100, 1, 100), g[1]);
            Assert.Equal(new[] { new PairRow(1, 2, 100, "1:100,2:100") }, Cluster.Pairs(rows, "fields=1:company:60,2:phone:40"));
            Assert.Empty(Cluster.Group(new List<IReadOnlyList<string>>(), "fields=5:exact:1"));
            Assert.Throws<HikariKitDoitsuException>(() => Cluster.Group(rows, "fields=3:exact:1"));
            Assert.Throws<HikariKitDoitsuException>(() => Score.Pair(a, b, "fields=1:exact:1;threshold=80"));
        }
    }
}
