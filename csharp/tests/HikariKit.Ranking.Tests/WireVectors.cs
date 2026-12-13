using System;
using System.Collections.Generic;
using System.IO;
using System.Text;

namespace HikariKitRunner.Tests
{
    /// <summary>
    /// 拡充の新しいモジュールの正解表（見出し fn・a〜h・expected。値は実行役の書き方のまま）を、実行役の 1 行の処理（Program.Handle）に流して全件照合する。
    /// 手本は python/tests/vectors.py の check_wire。
    /// </summary>
    internal static class WireVectors
    {
        internal sealed class Row
        {
            public string Fn;
            public string[] Args;
            public string Expected;
        }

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

        /// <summary>正解表の行を fn・引数（a〜h の文字列。空の列も含む）・expected にする</summary>
        internal static List<Row> Rows(string table)
        {
            var rows = new List<Row>();
            string[] header = null;
            string text = File.ReadAllText(Path.Combine(Dir(), table), new UTF8Encoding(false));
            foreach (string raw in text.Split('\n'))
            {
                string line = raw.TrimEnd('\r');
                if (line.StartsWith("#", StringComparison.Ordinal) || (line.Length == 0 && header != null)) continue;
                string[] cols = line.Split('\t');
                if (header == null)
                {
                    header = cols;
                    continue;
                }
                var d = new Dictionary<string, string>();
                for (int i = 0; i < header.Length; i++) d[header[i]] = i < cols.Length ? cols[i] : "";
                var args = new List<string>();
                foreach (char c in "abcdefgh")
                    if (d.ContainsKey(c.ToString())) args.Add(d[c.ToString()]);
                rows.Add(new Row { Fn = d["fn"], Args = args.ToArray(), Expected = d["expected"] });
            }
            return rows;
        }

        /// <summary>
        /// 正解表 tables の全行を、funcs の関数に流して照合する。どの関数にも 1 行以上あること、正解表に funcs に無い関数の行が無いこと、
        /// 不一致が無いことを確かめる。照合した行の数を返す。
        /// </summary>
        internal static int Check(string[] tables, Dictionary<string, Fn> funcs, ICollection<string> only = null)
        {
            var byFn = new Dictionary<string, List<Row>>();
            foreach (string t in tables)
                foreach (Row r in Rows(t))
                {
                    if (!byFn.ContainsKey(r.Fn)) byFn[r.Fn] = new List<Row>();
                    byFn[r.Fn].Add(r);
                }
            var extra = new List<string>();
            foreach (string f in byFn.Keys) if (!funcs.ContainsKey(f)) extra.Add(f);
            extra.Sort(StringComparer.Ordinal);
            if (extra.Count > 0) throw new Exception("正解表にあるのに照合していない関数: " + string.Join(", ", extra));
            var ids = new List<string>(funcs.Keys);
            ids.Sort(StringComparer.Ordinal);
            int count = 0;
            var ng = new List<string>();
            foreach (string id in ids)
            {
                if (only != null && !only.Contains(id)) continue;
                List<Row> rs;
                if (!byFn.TryGetValue(id, out rs) || rs.Count == 0) throw new Exception("正解表に行がありません: " + id);
                int nargs = funcs[id].Types.Length;
                foreach (Row r in rs)
                {
                    var parts = new List<string> { id };
                    for (int i = 0; i < nargs; i++) parts.Add(i < r.Args.Length ? r.Args[i] : "");
                    string got = Program.Handle(string.Join("\t", parts), funcs);
                    string want = r.Expected.StartsWith("!", StringComparison.Ordinal) && r.Expected != "!NULL" ? "ERR\t" + r.Expected : "OK\t" + r.Expected;
                    string head = got;
                    if (got.StartsWith("ERR\t", StringComparison.Ordinal))
                    {
                        string[] g = got.Split('\t');
                        head = "ERR\t" + g[1];
                    }
                    if (head != want) ng.Add(id + " [" + string.Join(" | ", r.Args) + "]\n  期待=[" + r.Expected + "]\n  結果=[" + got + "]");
                    count++;
                }
            }
            if (ng.Count > 0)
                throw new Exception(ng.Count + " 件の不一致（" + count + " 件中）:\n" + string.Join("\n", ng.GetRange(0, Math.Min(10, ng.Count))));
            return count;
        }
    }
}
