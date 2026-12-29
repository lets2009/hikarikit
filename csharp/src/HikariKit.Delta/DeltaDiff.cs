using System;
using System.Collections.Generic;
using System.Globalization;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Migrate;

namespace MileageTechno.HikariKit.Delta
{
    /// <summary>前後の 2 つの表をキーで突き合わせた差分（追加・削除・変更した列・件数）の抽出（関数 id <c>delta.diff.*</c>）。Python の <c>Diff</c> クラス。C# ではクラスと同名のメソッド <c>diff</c> を作れないのでクラス名を <c>DeltaDiff</c> にした</summary>
    public static class DeltaDiff
    {
        private sealed class DeltaSpec
        {
            public List<int> Key;
            public List<int> Cols;      // null は「キー以外の全列」
            public bool Header;
            public int DupKey;
            public bool Trim;
            public List<int> Num;
        }

        private sealed class Keyed
        {
            public string[] K;
            public int I;
            public string[] Row;
        }

        private sealed class Ev
        {
            public char Kind;       // A 追加・D 削除・C 変更・U 変更なし
            public string[] Ra, Rb;
            public List<int> Ch;
        }

        private static DeltaSpec ReadSpec(string spec)
        {
            Spec o = MigrateCore.ParseOpts(spec, new[] { "key", "cols", "header", "dupkey", "trim", "num" }, new[] { "key" });
            var r = new DeltaSpec();
            r.Key = MigrateCore.ParseCols(o.Get("key"), "key", 20);
            r.Cols = MigrateCore.OptCols(o, "cols", MigrateCore.MaxCols);
            if (r.Cols != null)
            {
                foreach (int c in r.Cols) if (r.Key.Contains(c)) throw Fail.Invalid("cols", "不正な値です", DeltaErrorCodes.ColsOverlapKey);
            }
            r.Num = MigrateCore.OptCols(o, "num", MigrateCore.MaxCols) ?? new List<int>();
            r.Header = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
            r.DupKey = (int)MigrateCore.OptInt(o, "dupkey", 0, 2, 0);
            r.Trim = MigrateCore.OptInt(o, "trim", 0, 1, 0) != 0;
            return r;
        }

        private static int CompareKeys(string[] a, string[] b)
        {
            for (int i = 0; i < a.Length; i++)
            {
                int c = MigrateCore.CompareCp(a[i], b[i]);
                if (c != 0) return c;
            }
            return 0;
        }

        /// <summary>キーの順に並べた行。同じキーは dupkey: 0 !INVALID@label:行・1 最初の行・2 最後の行。並べ替えは安定</summary>
        private static List<Keyed> LoadKeyed(IList<string[]> table, DeltaSpec sp, string label)
        {
            MigrateCore.CheckTable(table);
            var items = new List<Keyed>();
            for (int i = 1; i <= table.Count; i++)
            {
                if (sp.Header && i == 1) continue;
                string[] r = table[i - 1];
                var k = new string[sp.Key.Count];
                for (int x = 0; x < k.Length; x++)
                {
                    string v = MigrateCore.Cell(r, sp.Key[x]);
                    k[x] = sp.Trim ? MigrateCore.Strip(v) : v;
                }
                items.Add(new Keyed { K = k, I = i, Row = r });
            }
            List<Keyed> sorted = MigrateCore.StableSort(items, (p, q) => CompareKeys(p.K, q.K));
            var output = new List<Keyed>();
            int minDup = -1;
            foreach (Keyed it in sorted)
            {
                if (output.Count > 0 && CompareKeys(output[output.Count - 1].K, it.K) == 0)
                {
                    if (minDup < 0 || it.I < minDup) minDup = it.I;
                    if (sp.DupKey == 2) output[output.Count - 1] = it;
                    continue;
                }
                output.Add(it);
            }
            if (minDup >= 0 && sp.DupKey == 0) throw Fail.Invalid(label + ":" + minDup.ToString(CultureInfo.InvariantCulture), "不正な値です", DeltaErrorCodes.DuplicateKey);      // 2 回目以降の行のうち、いちばん若い行
            return output;
        }

        private static bool CellsEqual(string a, string b, bool trim, bool numeric)
        {
            if (trim)
            {
                a = MigrateCore.Strip(a);
                b = MigrateCore.Strip(b);
            }
            if (numeric)
            {
                if (a.Length == 0 && b.Length == 0) return true;
                try
                {
                    DecNum x = MigrateCore.ReadNumber(a, 0);
                    DecNum y = MigrateCore.ReadNumber(b, 0);
                    return MigrateCore.DecCmp(x, y) == 0;
                }
                catch (Exception e) when (MigrateCore.IsCaught(e))
                {
                    return a == b;
                }
            }
            return a == b;
        }

        private static List<Ev> Compute(IList<string[]> before, IList<string[]> after, string spec, out List<int> key)
        {
            DeltaSpec sp = ReadSpec(spec);
            key = sp.Key;
            List<Keyed> A = LoadKeyed(before, sp, "before");
            List<Keyed> B = LoadKeyed(after, sp, "after");
            int w = Math.Max(MigrateCore.Width(before), MigrateCore.Width(after));
            List<int> cmpCols;
            if (sp.Cols != null) cmpCols = sp.Cols;
            else
            {
                cmpCols = new List<int>();
                for (int c = 1; c <= w; c++) if (!sp.Key.Contains(c)) cmpCols.Add(c);
            }
            var events = new List<Ev>();
            int i = 0, j = 0;
            while (i < A.Count || j < B.Count)
            {
                if (j >= B.Count || (i < A.Count && CompareKeys(A[i].K, B[j].K) < 0))
                {
                    events.Add(new Ev { Kind = 'D', Ra = A[i].Row, Rb = null, Ch = new List<int>() });
                    i++;
                }
                else if (i >= A.Count || CompareKeys(B[j].K, A[i].K) < 0)
                {
                    events.Add(new Ev { Kind = 'A', Ra = null, Rb = B[j].Row, Ch = new List<int>() });
                    j++;
                }
                else
                {
                    string[] ra = A[i].Row, rb = B[j].Row;
                    var ch = new List<int>();
                    foreach (int c in cmpCols)
                    {
                        if (!CellsEqual(MigrateCore.Cell(ra, c), MigrateCore.Cell(rb, c), sp.Trim, sp.Num.Contains(c))) ch.Add(c);
                    }
                    events.Add(new Ev { Kind = ch.Count > 0 ? 'C' : 'U', Ra = ra, Rb = rb, Ch = ch });
                    i++;
                    j++;
                }
            }
            return events;
        }

        private static string S(int n)
        {
            return n.ToString(CultureInfo.InvariantCulture);
        }

        /// <summary>前後の表の差分（追加・変更の列・削除）。種別|列|前|後|キーの列…（種別は A 追加・C 変更・D 削除）</summary>
        public static List<string[]> Diff(IList<string[]> before, IList<string[]> after, string spec)
        {
            try
            {
                List<int> key;
                List<Ev> events = Compute(before, after, spec, out key);
                var output = new List<string[]>();
                foreach (Ev e in events)
                {
                    string[] src = e.Rb ?? e.Ra;
                    var keycells = new List<string>();
                    foreach (int c in key) keycells.Add(MigrateCore.Cell(src, c));
                    if (e.Kind == 'A' || e.Kind == 'D')
                    {
                        var row = new List<string> { e.Kind.ToString(), "0", "", "" };
                        row.AddRange(keycells);
                        output.Add(row.ToArray());
                    }
                    else if (e.Kind == 'C')
                    {
                        foreach (int c in e.Ch)
                        {
                            var row = new List<string> { "C", S(c), MigrateCore.Cell(e.Ra, c), MigrateCore.Cell(e.Rb, c) };
                            row.AddRange(keycells);
                            output.Add(row.ToArray());
                        }
                    }
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffDiff, new object[] { before, after, spec }))
            {
                throw;
            }
        }

        /// <summary>追加された行</summary>
        public static List<string[]> Added(IList<string[]> before, IList<string[]> after, string spec)
        {
            try
            {
                List<int> key;
                var output = new List<string[]>();
                foreach (Ev e in Compute(before, after, spec, out key)) if (e.Kind == 'A') output.Add((string[])e.Rb.Clone());
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffAdded, new object[] { before, after, spec }))
            {
                throw;
            }
        }

        /// <summary>削除された行</summary>
        public static List<string[]> Deleted(IList<string[]> before, IList<string[]> after, string spec)
        {
            try
            {
                List<int> key;
                var output = new List<string[]>();
                foreach (Ev e in Compute(before, after, spec, out key)) if (e.Kind == 'D') output.Add((string[])e.Ra.Clone());
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffDeleted, new object[] { before, after, spec }))
            {
                throw;
            }
        }

        /// <summary>変更された行（後の姿）</summary>
        public static List<string[]> ChangedRows(IList<string[]> before, IList<string[]> after, string spec)
        {
            try
            {
                List<int> key;
                var output = new List<string[]>();
                foreach (Ev e in Compute(before, after, spec, out key)) if (e.Kind == 'C') output.Add((string[])e.Rb.Clone());
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffChangedRows, new object[] { before, after, spec }))
            {
                throw;
            }
        }

        /// <summary>追加・変更・削除・変更なしの件数（この順）</summary>
        public static List<int> Summary(IList<string[]> before, IList<string[]> after, string spec)
        {
            try
            {
                List<int> key;
                int a = 0, c = 0, d = 0, u = 0;
                foreach (Ev e in Compute(before, after, spec, out key))
                {
                    if (e.Kind == 'A') a++;
                    else if (e.Kind == 'C') c++;
                    else if (e.Kind == 'D') d++;
                    else u++;
                }
                return new List<int> { a, c, d, u };
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffSummary, new object[] { before, after, spec }))
            {
                throw;
            }
        }

        /// <summary>列ごとの変更の件数（列|件数。列の番号順）</summary>
        public static List<string[]> ChangedColumns(IList<string[]> before, IList<string[]> after, string spec)
        {
            try
            {
                List<int> key;
                var cnt = new SortedDictionary<int, int>();
                foreach (Ev e in Compute(before, after, spec, out key))
                {
                    foreach (int c in e.Ch)
                    {
                        int n;
                        cnt.TryGetValue(c, out n);
                        cnt[c] = n + 1;
                    }
                }
                var output = new List<string[]>();
                foreach (KeyValuePair<int, int> kv in cnt) output.Add(new[] { S(kv.Key), S(kv.Value) });
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffChangedColumns, new object[] { before, after, spec }))
            {
                throw;
            }
        }

        /// <summary>前後で差分が無いか</summary>
        public static bool IsSame(IList<string[]> before, IList<string[]> after, string spec)
        {
            try
            {
                List<int> key;
                foreach (Ev e in Compute(before, after, spec, out key)) if (e.Kind != 'U') return false;
                return true;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffIsSame, new object[] { before, after, spec }))
            {
                throw;
            }
        }
    }
}
