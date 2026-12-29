using System;
using System.Collections.Generic;
using System.Globalization;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Migrate;

namespace MileageTechno.HikariKit.Codemap
{
    /// <summary>
    /// コード変換表（旧コード→新コード）の適用・検査・組み替え（関数 id <c>codemap.map.*</c>）。
    /// 表は「旧|新」の 2 列の行（足りない行は !INVALID@map:行）。適用（ゆれの吸収・見つからないとき・1 対多の扱い）、
    /// 検査（空・重複・1 対多・循環・連鎖）、ひっくり返す・つなぐ。
    /// </summary>
    public static class CodeMap
    {
        private static readonly string[] AllOpts = { "missing", "default", "dup", "fold", "header", "blank" };
        private static readonly string[] CheckOpts = { "fold", "header" };

        private static string Reason(int c)
        {
            switch (c)
            {
                case 1: return "旧コードが空です";
                case 2: return "新コードが空です";
                case 3: return "同じ行が重複しています";
                case 4: return "同じ旧コードに別の新コードがあります（1対多）";
                case 5: return "旧コードと新コードが同じです";
                case 6: return "循環しています";
                default: return "連鎖しています（新コードがさらに別のコードに変わります）";
            }
        }

        private sealed class MapOpts
        {
            public int Missing, Dup, Fold, Header, Blank, Unmatched;
            public string Default;
        }

        private sealed class Entry
        {
            public int I;
            public string Old, New;
        }

        private sealed class Edge
        {
            public int I;
            public string A, B;
        }

        private static string S(int n)
        {
            return n.ToString(CultureInfo.InvariantCulture);
        }

        private static MapOpts ReadOpts(string options, string[] allowed)
        {
            Spec o = MigrateCore.ParseOpts(options, allowed);
            var r = new MapOpts
            {
                Missing = (int)MigrateCore.OptInt(o, "missing", 0, 3, 0),
                Dup = (int)MigrateCore.OptInt(o, "dup", 0, 2, 0),
                Fold = (int)MigrateCore.OptInt(o, "fold", 0, 7, 0),
                Header = (int)MigrateCore.OptInt(o, "header", 0, 1, 0),
                Blank = (int)MigrateCore.OptInt(o, "blank", 0, 1, 0),
                Unmatched = (int)MigrateCore.OptInt(o, "unmatched", 0, 2, 0),
                Default = o.Get("default"),
            };
            if (r.Missing == 3 && r.Default == null) throw Fail.Invalid("default", "不正な値です", CodemapErrorCodes.MissingDefault);
            return r;
        }

        private static List<Entry> LoadMap(IList<string[]> table, int header, string label)
        {
            MigrateCore.CheckTable(table);
            var output = new List<Entry>();
            for (int i = 1; i <= table.Count; i++)
            {
                string[] r = table[i - 1];
                if (header != 0 && i == 1) continue;
                if (r.Length < 2) throw Fail.Invalid(label + ":" + S(i), "不正な値です", CodemapErrorCodes.ShortMapRow);
                output.Add(new Entry { I = i, Old = r[0], New = r[1] });
            }
            return output;
        }

        private static Dictionary<string, List<string>> Index(List<Entry> entries, int fold)
        {
            var idx = new Dictionary<string, List<string>>(StringComparer.Ordinal);
            foreach (Entry e in entries)
            {
                string k = MigrateCore.FoldKey(e.Old, fold);
                List<string> l;
                if (!idx.TryGetValue(k, out l)) idx[k] = l = new List<string>();
                l.Add(e.New);
            }
            return idx;
        }

        private static bool HasDistinct(List<string> news)
        {
            for (int i = 1; i < news.Count; i++) if (news[i] != news[0]) return true;
            return false;
        }

        private static string Lookup(string code, Dictionary<string, List<string>> idx, MapOpts o)
        {
            if (o.Blank != 0 && MigrateCore.Strip(code).Length == 0) return code;
            string key = MigrateCore.FoldKey(code, o.Fold);
            List<string> news;
            if (!idx.TryGetValue(key, out news))
            {
                if (o.Missing == 0) throw Fail.Invalid(null, "不正な値です", CodemapErrorCodes.CodeNotFound);
                if (o.Missing == 1) return code;
                if (o.Missing == 2) return "";
                return o.Default;
            }
            if (HasDistinct(news))
            {
                if (o.Dup == 0) throw Fail.Invalid(null, "不正な値です", CodemapErrorCodes.ConflictingMapping);
                return o.Dup == 1 ? news[0] : news[news.Count - 1];
            }
            return news[0];
        }

        /// <summary>辺 旧→新（空・自分自身は除く）</summary>
        private static List<Edge> Graph(List<Entry> entries, int fold)
        {
            var output = new List<Edge>();
            foreach (Entry e in entries)
            {
                string a = MigrateCore.FoldKey(e.Old, fold), b = MigrateCore.FoldKey(e.New, fold);
                if (MigrateCore.Strip(e.Old).Length != 0 && MigrateCore.Strip(e.New).Length != 0 && a != b)
                    output.Add(new Edge { I = e.I, A = a, B = b });
            }
            return output;
        }

        /// <summary>強連結成分（Tarjan・再帰なし）。ノード → 成分番号 と 成分ごとの要素数</summary>
        private static void Scc(List<Edge> edges, out Dictionary<string, int> comp, out Dictionary<int, int> sizes)
        {
            var id = new Dictionary<string, int>(StringComparer.Ordinal);
            var names = new List<string>();
            var adj = new List<List<int>>();
            Func<string, int> node = s =>
            {
                int n;
                if (!id.TryGetValue(s, out n))
                {
                    n = names.Count;
                    id[s] = n;
                    names.Add(s);
                    adj.Add(new List<int>());
                }
                return n;
            };
            foreach (Edge e in edges)
            {
                int a = node(e.A);
                int b = node(e.B);
                adj[a].Add(b);
            }
            int count = names.Count;
            var index = new int[count];
            var low = new int[count];
            var seen = new bool[count];
            var onst = new bool[count];
            var compOf = new int[count];
            var stack = new List<int>();
            int counter = 0, ncomp = 0;
            sizes = new Dictionary<int, int>();
            var roots = new List<int>();
            for (int i = 0; i < count; i++) roots.Add(i);
            roots.Sort((x, y) => MigrateCore.CompareCp(names[x], names[y]));
            foreach (int root in roots)
            {
                if (seen[root]) continue;
                var work = new List<int[]>();       // (ノード, 次に見る辺の位置)
                work.Add(new[] { root, 0 });
                seen[root] = true;
                index[root] = low[root] = counter++;
                stack.Add(root);
                onst[root] = true;
                while (work.Count > 0)
                {
                    int[] top = work[work.Count - 1];
                    int v = top[0], pi = top[1];
                    if (pi < adj[v].Count)
                    {
                        top[1] = pi + 1;
                        int w = adj[v][pi];
                        if (!seen[w])
                        {
                            seen[w] = true;
                            index[w] = low[w] = counter++;
                            stack.Add(w);
                            onst[w] = true;
                            work.Add(new[] { w, 0 });
                        }
                        else if (onst[w]) low[v] = Math.Min(low[v], index[w]);
                    }
                    else
                    {
                        work.RemoveAt(work.Count - 1);
                        if (work.Count > 0)
                        {
                            int u = work[work.Count - 1][0];
                            low[u] = Math.Min(low[u], low[v]);
                        }
                        if (low[v] == index[v])
                        {
                            int n = 0;
                            while (true)
                            {
                                int w = stack[stack.Count - 1];
                                stack.RemoveAt(stack.Count - 1);
                                onst[w] = false;
                                compOf[w] = ncomp;
                                n++;
                                if (w == v) break;
                            }
                            sizes[ncomp] = n;
                            ncomp++;
                        }
                    }
                }
            }
            comp = new Dictionary<string, int>(StringComparer.Ordinal);
            for (int i = 0; i < count; i++) comp[names[i]] = compOf[i];
        }

        /// <summary>変換表のキーのゆれをそろえる（fold 0〜7）</summary>
        public static string NormalizeKey(string code, int fold)
        {
            try
            {
                if (fold < 0 || fold > 7) throw Fail.Invalid(null, "不正な値です", ComErrorCodes.BadEnum);
                return MigrateCore.FoldKey(code, fold);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapNormalizeKey, new object[] { code, fold }))
            {
                throw;
            }
        }

        /// <summary>旧コードを新コードに変える（見つからないときの扱いを選ぶ）</summary>
        public static string Apply(string code, IList<string[]> mp, string options)
        {
            try
            {
                MapOpts o = ReadOpts(options, AllOpts);
                return Lookup(code, Index(LoadMap(mp, o.Header, "map"), o.Fold), o);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapApply, new object[] { code, mp, options }))
            {
                throw;
            }
        }

        /// <summary>コードの一覧をまとめて変える</summary>
        public static List<string> ApplyAll(IList<string> codes, IList<string[]> mp, string options)
        {
            try
            {
                MapOpts o = ReadOpts(options, AllOpts);
                if (codes.Count > MigrateCore.MaxList) throw Fail.Range("範囲の外です", CodemapErrorCodes.ListTooLong);
                Dictionary<string, List<string>> idx = Index(LoadMap(mp, o.Header, "map"), o.Fold);
                var output = new List<string>();
                for (int i = 1; i <= codes.Count; i++)
                {
                    try
                    {
                        output.Add(Lookup(codes[i - 1], idx, o));
                    }
                    catch (Exception e) when (MigrateCore.IsCaught(e))
                    {
                        throw MigrateCore.At(e, S(i));
                    }
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapApplyAll, new object[] { codes, mp, options }))
            {
                throw;
            }
        }

        /// <summary>表の 1 列のコードを変える</summary>
        public static List<string[]> ApplyColumn(IList<string[]> table, int col, IList<string[]> mp, string options)
        {
            try
            {
                MapOpts o = ReadOpts(options, AllOpts);
                MigrateCore.NeedCol(col);
                // 変換表には header を付けない（header オプションはデータ表の見出し行）
                Dictionary<string, List<string>> idx = Index(LoadMap(mp, 0, "map"), o.Fold);
                MigrateCore.CheckTable(table);
                var output = new List<string[]>();
                for (int ri = 1; ri <= table.Count; ri++)
                {
                    var row = new List<string>(table[ri - 1]);
                    if (!(o.Header != 0 && ri == 1))
                    {
                        string v;
                        try
                        {
                            v = Lookup(MigrateCore.Cell(table[ri - 1], col), idx, o);
                        }
                        catch (Exception e) when (MigrateCore.IsCaught(e))
                        {
                            throw MigrateCore.At(e, S(ri) + ":" + S(col));
                        }
                        while (row.Count < col) row.Add("");
                        row[col - 1] = v;
                    }
                    output.Add(row.ToArray());
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapApplyColumn, new object[] { table, col, mp, options }))
            {
                throw;
            }
        }

        private sealed class Problem
        {
            public int I, C;
            public string Old, New;
        }

        /// <summary>変換表の誤りを調べる（空・重複・1 対多・旧=新・循環・連鎖）。行|旧|新|番号|理由</summary>
        public static List<string[]> Check(IList<string[]> mp, string options)
        {
            try
            {
                MapOpts o = ReadOpts(options, CheckOpts);
                List<Entry> ent = LoadMap(mp, o.Header, "map");
                int fold = o.Fold;
                var problems = new List<Problem>();
                var seen = new HashSet<string>(StringComparer.Ordinal);
                var newsOf = new Dictionary<string, HashSet<string>>(StringComparer.Ordinal);
                foreach (Entry e in ent)
                {
                    string k = MigrateCore.FoldKey(e.Old, fold);
                    HashSet<string> hs;
                    if (!newsOf.TryGetValue(k, out hs)) newsOf[k] = hs = new HashSet<string>(StringComparer.Ordinal);
                    hs.Add(MigrateCore.FoldKey(e.New, fold));
                }
                List<Edge> edges = Graph(ent, fold);
                Dictionary<string, int> comp;
                Dictionary<int, int> sizes;
                Scc(edges, out comp, out sizes);
                var outgoing = new HashSet<string>(StringComparer.Ordinal);
                foreach (Edge e in edges) outgoing.Add(e.A);
                foreach (Entry e in ent)
                {
                    string ko = MigrateCore.FoldKey(e.Old, fold), kn = MigrateCore.FoldKey(e.New, fold);
                    bool blankO = MigrateCore.Strip(e.Old).Length == 0, blankN = MigrateCore.Strip(e.New).Length == 0;
                    if (blankO) problems.Add(new Problem { I = e.I, C = 1, Old = e.Old, New = e.New });
                    if (blankN) problems.Add(new Problem { I = e.I, C = 2, Old = e.Old, New = e.New });
                    if (!blankO)
                    {
                        string pair = MigrateCore.JoinKey(new[] { ko, kn });
                        if (seen.Contains(pair)) problems.Add(new Problem { I = e.I, C = 3, Old = e.Old, New = e.New });
                        seen.Add(pair);
                        if (newsOf[ko].Count > 1) problems.Add(new Problem { I = e.I, C = 4, Old = e.Old, New = e.New });
                    }
                    if (!blankO && !blankN && ko == kn) problems.Add(new Problem { I = e.I, C = 5, Old = e.Old, New = e.New });
                    if (!blankO && !blankN && ko != kn)
                    {
                        if (sizes[comp[ko]] >= 2 && comp[ko] == comp[kn]) problems.Add(new Problem { I = e.I, C = 6, Old = e.Old, New = e.New });
                        else if (outgoing.Contains(kn)) problems.Add(new Problem { I = e.I, C = 7, Old = e.Old, New = e.New });
                    }
                }
                List<Problem> sorted = MigrateCore.StableSort(problems, (p, q) => p.I != q.I ? p.I.CompareTo(q.I) : p.C.CompareTo(q.C));
                var output = new List<string[]>();
                foreach (Problem p in sorted) output.Add(new[] { S(p.I), p.Old, p.New, S(p.C), Reason(p.C) });
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapCheck, new object[] { mp, options }))
            {
                throw;
            }
        }

        /// <summary>変換表の循環を見つける（番号|コード）</summary>
        public static List<string[]> FindCycles(IList<string[]> mp, string options)
        {
            try
            {
                MapOpts o = ReadOpts(options, CheckOpts);
                List<Edge> edges = Graph(LoadMap(mp, o.Header, "map"), o.Fold);
                Dictionary<string, int> comp;
                Dictionary<int, int> sizes;
                Scc(edges, out comp, out sizes);
                var groups = new Dictionary<int, List<string>>();
                foreach (KeyValuePair<string, int> kv in comp)
                {
                    if (sizes[kv.Value] >= 2)
                    {
                        List<string> l;
                        if (!groups.TryGetValue(kv.Value, out l)) groups[kv.Value] = l = new List<string>();
                        l.Add(kv.Key);
                    }
                }
                var ordered = new List<List<string>>();
                foreach (List<string> g in groups.Values) ordered.Add(MigrateCore.SortedCp(g));
                ordered.Sort((x, y) => MigrateCore.CompareCp(x[0], y[0]));
                var output = new List<string[]>();
                int n = 0;
                foreach (List<string> g in ordered)
                {
                    n++;
                    foreach (string m in g) output.Add(new[] { S(n), m });
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapFindCycles, new object[] { mp, options }))
            {
                throw;
            }
        }

        /// <summary>多対 1（別の旧コードが同じ新コードになる）を見つける（新|旧）</summary>
        public static List<string[]> ManyToOne(IList<string[]> mp, string options)
        {
            try
            {
                MapOpts o = ReadOpts(options, CheckOpts);
                var byNew = new Dictionary<string, HashSet<string>>(StringComparer.Ordinal);
                foreach (Entry e in LoadMap(mp, o.Header, "map"))
                {
                    HashSet<string> hs;
                    if (!byNew.TryGetValue(e.New, out hs)) byNew[e.New] = hs = new HashSet<string>(StringComparer.Ordinal);
                    hs.Add(MigrateCore.FoldKey(e.Old, o.Fold));
                }
                var output = new List<string[]>();
                foreach (string n in MigrateCore.SortedCp(byNew.Keys))
                {
                    if (byNew[n].Count < 2) continue;
                    foreach (string old in MigrateCore.SortedCp(byNew[n])) output.Add(new[] { n, old });
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapManyToOne, new object[] { mp, options }))
            {
                throw;
            }
        }

        /// <summary>1 対多（同じ旧コードに別の新コードがある）を見つける（旧|新）</summary>
        public static List<string[]> OneToMany(IList<string[]> mp, string options)
        {
            try
            {
                MapOpts o = ReadOpts(options, CheckOpts);
                var byOld = new Dictionary<string, HashSet<string>>(StringComparer.Ordinal);
                foreach (Entry e in LoadMap(mp, o.Header, "map"))
                {
                    string k = MigrateCore.FoldKey(e.Old, o.Fold);
                    HashSet<string> hs;
                    if (!byOld.TryGetValue(k, out hs)) byOld[k] = hs = new HashSet<string>(StringComparer.Ordinal);
                    hs.Add(e.New);
                }
                var output = new List<string[]>();
                foreach (string k in MigrateCore.SortedCp(byOld.Keys))
                {
                    if (byOld[k].Count < 2) continue;
                    foreach (string n in MigrateCore.SortedCp(byOld[k])) output.Add(new[] { k, n });
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapOneToMany, new object[] { mp, options }))
            {
                throw;
            }
        }

        /// <summary>新から旧への表にひっくり返す</summary>
        public static List<string[]> Invert(IList<string[]> mp, string options)
        {
            try
            {
                Spec sp = MigrateCore.ParseOpts(options, new[] { "dup", "header" });
                int dup = (int)MigrateCore.OptInt(sp, "dup", 0, 2, 0);
                int header = (int)MigrateCore.OptInt(sp, "header", 0, 1, 0);
                var order = new List<string>();
                var olds = new Dictionary<string, List<string>>(StringComparer.Ordinal);
                foreach (Entry e in LoadMap(mp, header, "map"))
                {
                    if (MigrateCore.Strip(e.Old).Length == 0 || MigrateCore.Strip(e.New).Length == 0) throw Fail.Invalid("map:" + S(e.I), "不正な値です", CodemapErrorCodes.BlankCodeInMap);
                    List<string> l;
                    if (!olds.TryGetValue(e.New, out l))
                    {
                        olds[e.New] = l = new List<string>();
                        order.Add(e.New);
                    }
                    if (!l.Contains(e.Old))
                    {
                        l.Add(e.Old);
                        if (l.Count > 1 && dup == 0) throw Fail.Invalid("map:" + S(e.I), "不正な値です", CodemapErrorCodes.ConflictingMapping);
                    }
                }
                var output = new List<string[]>();
                foreach (string n in order) output.Add(new[] { n, dup != 2 ? olds[n][0] : olds[n][olds[n].Count - 1] });
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapInvert, new object[] { mp, options }))
            {
                throw;
            }
        }

        /// <summary>変換表に無いコード（抜け）を探す</summary>
        public static List<string> Unmapped(IList<string> codes, IList<string[]> mp, string options)
        {
            try
            {
                MapOpts o = ReadOpts(options, CheckOpts);
                if (codes.Count > MigrateCore.MaxList) throw Fail.Range("範囲の外です", CodemapErrorCodes.ListTooLong);
                var keys = new HashSet<string>(StringComparer.Ordinal);
                foreach (Entry e in LoadMap(mp, o.Header, "map")) keys.Add(MigrateCore.FoldKey(e.Old, o.Fold));
                var output = new List<string>();
                var seen = new HashSet<string>(StringComparer.Ordinal);
                foreach (string c in codes)
                {
                    string k = MigrateCore.FoldKey(c, o.Fold);
                    if (!keys.Contains(k) && !seen.Contains(k))
                    {
                        seen.Add(k);
                        output.Add(k);
                    }
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapUnmapped, new object[] { codes, mp, options }))
            {
                throw;
            }
        }

        /// <summary>使われていない旧コードを探す</summary>
        public static List<string> Unused(IList<string> codes, IList<string[]> mp, string options)
        {
            try
            {
                MapOpts o = ReadOpts(options, CheckOpts);
                if (codes.Count > MigrateCore.MaxList) throw Fail.Range("範囲の外です", CodemapErrorCodes.ListTooLong);
                var used = new HashSet<string>(StringComparer.Ordinal);
                foreach (string c in codes) used.Add(MigrateCore.FoldKey(c, o.Fold));
                var output = new List<string>();
                var seen = new HashSet<string>(StringComparer.Ordinal);
                foreach (Entry e in LoadMap(mp, o.Header, "map"))
                {
                    string k = MigrateCore.FoldKey(e.Old, o.Fold);
                    if (!used.Contains(k) && !seen.Contains(k))
                    {
                        seen.Add(k);
                        output.Add(k);
                    }
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapUnused, new object[] { codes, mp, options }))
            {
                throw;
            }
        }

        /// <summary>2 つの変換表をつなぐ（旧→中間→新）</summary>
        public static List<string[]> Compose(IList<string[]> a, IList<string[]> b, string options)
        {
            try
            {
                MapOpts o = ReadOpts(options, new[] { "unmatched", "dup", "fold" });
                Dictionary<string, List<string>> idx = Index(LoadMap(b, 0, "b"), o.Fold);
                var output = new List<string[]>();
                foreach (Entry e in LoadMap(a, 0, "a"))
                {
                    List<string> news;
                    if (!idx.TryGetValue(MigrateCore.FoldKey(e.New, o.Fold), out news))
                    {
                        if (o.Unmatched == 0) continue;
                        if (o.Unmatched == 1)
                        {
                            output.Add(new[] { e.Old, e.New });
                            continue;
                        }
                        throw Fail.Invalid("a:" + S(e.I), "不正な値です", CodemapErrorCodes.UnmatchedMiddle);
                    }
                    if (HasDistinct(news))
                    {
                        if (o.Dup == 0) throw Fail.Invalid("a:" + S(e.I), "不正な値です", CodemapErrorCodes.ConflictingMapping);
                        output.Add(new[] { e.Old, o.Dup == 1 ? news[0] : news[news.Count - 1] });
                    }
                    else output.Add(new[] { e.Old, news[0] });
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapCompose, new object[] { a, b, options }))
            {
                throw;
            }
        }
    }
}
