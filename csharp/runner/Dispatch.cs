// 1 行の処理（関数の呼び出し・引数の読み取り・エラーの表記）。Program.cs の Load（関数の登録）と Main から分けた。
// テストも、この Dispatch.cs と Values.cs と各モジュールの Funcs を取り込んで正解表を照合する。
using System;
using System.Collections.Generic;
using System.Linq;

namespace HikariKitRunner
{
    public static partial class Program
    {
        private const string Version = "1.0.0";

        /// <summary>拡充の新しいモジュール（docs/porting-guide-4.md）の関数 id の頭。long の引数の −2^63 を !INVALID にする（docs/boundary-rules.md §3.1）</summary>
        private static readonly string[] ExpansionPrefixes =
        {
            "time.", "dates.terms.", "kintai.", "encoding.", "text_check.", "fixed.", "csv.", "numtext.", "allocate.", "kinshu.",
            "decimal_format.", "units.", "migrate.", "codemap.", "reconcile_totals.", "delta.", "validate.", "stats.", "ranking.",
            "aggregate.", "ratio.", "tree.", "bom.", "hiercode.", "report.", "chihouzei.", "kokuho.", "fukushi.", "gyousei.",
            "shuunou.", "koumuin_kyuyo.", "koumuin_teate.", "kimatsu_kinben.", "kyousai.", "taishoku_teate.", "tokubetsushoku.",
            "shaho.", "zaiko.", "kessai.", "tsuhan.", "yoyaku.", "compound.",
        };

        /// <summary>list:string の引数 → List&lt;string&gt;</summary>
        public static List<string> Strs(object o)
        {
            var r = new List<string>();
            foreach (object x in (List<object>)o) r.Add((string)x);
            return r;
        }

        /// <summary>list:long・list:int の引数 → List&lt;long&gt;</summary>
        public static List<long> Longs(object o)
        {
            var r = new List<long>();
            foreach (object x in (List<object>)o) r.Add(Convert.ToInt64(x, System.Globalization.CultureInfo.InvariantCulture));
            return r;
        }

        /// <summary>table の引数 → List&lt;string[]&gt;</summary>
        public static List<string[]> Tbl(object o)
        {
            return (List<string[]>)o;
        }

        /// <summary>table の戻り値を作る（行を string[] にする）</summary>
        public static List<string[]> Rows(IEnumerable<IEnumerable<string>> rows)
        {
            var r = new List<string[]>();
            foreach (IEnumerable<string> x in rows) r.Add(x.ToArray());
            return r;
        }

        private static bool IsExpansion(string id)
        {
            foreach (string p in ExpansionPrefixes) if (id.StartsWith(p, StringComparison.Ordinal)) return true;
            return false;
        }

        public static void Add(Dictionary<string, Fn> t, string id, string types, string ret, Func<object[], object> call)
        {
            t[id] = new Fn { Types = types.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries), Ret = ret, Call = call };
        }

        private static string OneLine(string s)
        {
            return (s ?? "").Replace("\t", " ").Replace("\r", " ").Replace("\n", " ");
        }

        private static string ErrorCode(Exception e)
        {
            var err = e as Err;
            if (err != null) return err.Code;
            string name = e.GetType().Name;
            var whereProp = e.GetType().GetProperty("Where");
            if (whereProp != null && e.GetType().GetProperty("Kind") != null)
            {
                // 会社のカレンダーの定義の誤り: !INVALID@yearly:2（場所が無ければ !INVALID）
                object k = e.GetType().GetProperty("Kind").GetValue(e, null);
                object where = whereProp.GetValue(e, null);
                return "!" + k.ToString().ToUpperInvariant() + (where != null ? "@" + where : "");
            }
            if (name == "HikariKitDateException")
            {
                object kind = e.GetType().GetProperty("Kind").GetValue(e, null);
                return "!" + kind.ToString().ToUpperInvariant();     // !RANGE !INVALID !PARSE
            }
            if (name == "HikariKitFileException")
            {
                var ty = e.GetType();
                return "!INVALID@" + ty.GetProperty("Record").GetValue(e, null) + ":" + ty.GetProperty("Field").GetValue(e, null);
            }
            if (name == "HikariKitTextException")
                return "!INVALID@" + e.GetType().GetProperty("Index").GetValue(e, null);
            return "!INVALID";
        }

        private static bool IsHikariKitError(Exception e)
        {
            return e is Err || e.GetType().Name.StartsWith("HikariKit", StringComparison.Ordinal) || e is ArgumentException;
        }

        public static string Handle(string line, Dictionary<string, Fn> funcs)
        {
            if (line == "!quit") return null;
            if (line == "!hello") return "OK\thikarikit-runner\tcsharp\t" + Version + "\t" + funcs.Count;
            if (line == "!list") return "OK\t" + string.Join("|", funcs.Keys.OrderBy(k => k, StringComparer.Ordinal));
            string[] fields = line.Split('\t');
            Fn fn;
            if (!funcs.TryGetValue(fields[0], out fn))
                return "ERR\t!PROTOCOL\t" + OneLine("この実行役にない関数です: " + fields[0]);
            int given = fields.Length - 1;
            int required = 0;
            for (int i = 0; i < fn.Types.Length; i++) if (!fn.Types[i].EndsWith("?", StringComparison.Ordinal)) required = i + 1;
            if (given < required || given > fn.Types.Length)
                return "ERR\t!PROTOCOL\t" + OneLine(string.Format("引数の数が違います（{0}〜{1} 個。受け取ったのは {2} 個）", required, fn.Types.Length, given));
            var args = new object[fn.Types.Length];
            try
            {
                for (int i = 0; i < fn.Types.Length; i++)
                {
                    string t = fn.Types[i];
                    bool optional = t.EndsWith("?", StringComparison.Ordinal);
                    t = t.TrimEnd('?');
                    if (i >= given || fields[i + 1] == Values.Null)
                    {
                        if (!optional) throw new ProtocolException((i + 1) + " 番目の引数は省略できません");
                        args[i] = null;
                    }
                    else args[i] = Values.Parse(t, fields[i + 1]);
                }
            }
            catch (ProtocolException e) { return "ERR\t!PROTOCOL\t" + OneLine(e.Message); }
            catch (Err e) { return "ERR\t" + OneLine(e.Code) + "\t" + OneLine(e.Message); }
            if (IsExpansion(fields[0]))
            {
                for (int i = 0; i < fn.Types.Length; i++)
                    if (fn.Types[i].TrimEnd('?') == "long" && args[i] is long && (long)args[i] == long.MinValue)
                        return "ERR\t!INVALID\t[HK-COM-0005] 64 ビットの最小値は受けません";
            }
            try
            {
                return "OK\t" + Values.Format(fn.Ret, fn.Call(args));
            }
            catch (ProtocolException e) { return "ERR\t!PROTOCOL\t" + OneLine(e.Message); }
            catch (Exception e)
            {
                if (e is OverflowException) return "ERR\t!RANGE\t" + OneLine(e.Message);
                if (IsHikariKitError(e)) return "ERR\t" + OneLine(ErrorCode(e)) + "\t" + OneLine(e.Message);
                return "ERR\t!INTERNAL\t" + OneLine(e.GetType().Name + ": " + e.Message);
            }
        }
    }
}
