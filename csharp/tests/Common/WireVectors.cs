// 全言語共通の正解表（tests/vectors）を、実行役と同じ読み方で全件照合する補助（拡充の新しいモジュール）。
// 正解表の見出しは fn・a〜h（引数の数だけ）・expected。値は実行役の書き方のまま。
// 実行役の 1 行の処理（HikariKitRunner.Program.Handle）に流すので、引数の読み取り・エラーの書き方まで実行役と同じになる。
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using HikariKitRunner;
using Xunit;

namespace HikariKitTests
{
    internal static class WireVectors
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

        internal sealed class Row
        {
            public string Fn;
            public string[] Args;       // a〜h（見出しにある列だけ。空の列も含む）
            public string Expected;
        }

        internal static List<Row> Rows(string table)
        {
            var rows = new List<Row>();
            string[] header = null;
            string text = File.ReadAllText(Path.Combine(Dir(), table), new UTF8Encoding(false));
            foreach (string raw in text.Split('\n'))
            {
                string line = raw.TrimEnd('\r');
                if (line.StartsWith("#", StringComparison.Ordinal)) continue;
                if (line.Length == 0 && header != null) continue;
                string[] c = line.Split('\t');
                if (header == null)
                {
                    header = c;
                    continue;
                }
                var args = new List<string>();
                string fn = "", expected = "";
                for (int i = 0; i < header.Length; i++)
                {
                    string v = i < c.Length ? c[i] : "";
                    if (header[i] == "fn") fn = v;
                    else if (header[i] == "expected") expected = v;
                    else if (header[i].Length == 1 && header[i][0] >= 'a' && header[i][0] <= 'h') args.Add(v);
                }
                rows.Add(new Row { Fn = fn, Args = args.ToArray(), Expected = expected });
            }
            return rows;
        }

        /// <summary>実行役の応答（OK&#9;値 / ERR&#9;!エラー&#9;メッセージ）を、正解表の期待値の書き方にする</summary>
        internal static string Answer(string resp)
        {
            string[] p = resp.Split('\t');
            if (p[0] == "OK") return p.Length > 1 ? resp.Substring(3) : "";
            return p.Length > 1 ? p[1] : resp;
        }

        /// <summary>
        /// funcs（関数 id → 表。モジュールの Register で作る）を、正解表 tables の行で全件照合する。
        /// どの関数にも minimum 行以上あること、正解表に funcs に無い関数の行が無いこと、不一致が無いことを確かめる。照合した行の数を返す。
        /// </summary>
        internal static int CheckAll(Dictionary<string, Fn> funcs, string[] tables, int minimum = 1)
        {
            var byFn = new Dictionary<string, List<Row>>();
            foreach (string t in tables)
            {
                foreach (Row r in Rows(t))
                {
                    List<Row> l;
                    if (!byFn.TryGetValue(r.Fn, out l)) byFn[r.Fn] = l = new List<Row>();
                    l.Add(r);
                }
            }
            var extra = new List<string>();
            foreach (string k in byFn.Keys) if (!funcs.ContainsKey(k)) extra.Add(k);
            extra.Sort(StringComparer.Ordinal);
            Assert.Equal(new string[0], extra.ToArray());
            int count = 0;
            var ids = new List<string>(funcs.Keys);
            ids.Sort(StringComparer.Ordinal);
            var missing = new List<string>();
            var ng = new List<string>();
            foreach (string id in ids)
            {
                List<Row> rs;
                if (!byFn.TryGetValue(id, out rs) || rs.Count < minimum)
                {
                    missing.Add(id);
                    continue;
                }
                int nargs = funcs[id].Types.Length;
                foreach (Row r in rs)
                {
                    var sb = new StringBuilder(id);
                    for (int i = 0; i < nargs; i++) sb.Append('\t').Append(i < r.Args.Length ? r.Args[i] : "");
                    string got = Answer(Program.Handle(sb.ToString(), funcs));
                    if (got != r.Expected)
                        ng.Add(id + " " + string.Join(" | ", r.Args) + "\n  期待=[" + r.Expected + "]\n  結果=[" + got + "]");
                    count++;
                }
            }
            Assert.Equal(new string[0], missing.ToArray());
            Assert.True(ng.Count == 0, ng.Count + " 件の不一致\n" + string.Join("\n", ng.GetRange(0, Math.Min(10, ng.Count))));
            return count;
        }
    }
}
