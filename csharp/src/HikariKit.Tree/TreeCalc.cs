using System;
using System.Collections.Generic;
using System.Numerics;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Tree
{
    /// <summary>親子の表（tree.tree.*）。表は <c>子|親|…</c>（親が空なら根。3 列目は path なら表示名・rollup なら値）</summary>
    public static class TreeCalc
    {
        private const int OutlineChars = 10000000;

        private sealed class Pre
        {
            public string K;
            public int Dep;
            public string Num;
        }

        private static List<string> SortedCopy(List<string> v)
        {
            var c = new List<string>(v);
            c.Sort(CodePointOrder.Compare);
            return c;
        }

        /// <summary>[(id, 深さ（根が 1）, 番号 '1.2.3' か null)] を深さ優先（先に親）で返す</summary>
        private static List<Pre> Preorder(Loaded t, int sort = 0, bool nums = false)
        {
            List<string> roots = sort == 0 ? t.Roots : SortedCopy(t.Roots);
            Dictionary<string, List<string>> kids;
            if (sort == 0) kids = t.Kids;
            else
            {
                kids = new Dictionary<string, List<string>>();
                foreach (var kv in t.Kids) kids[kv.Key] = SortedCopy(kv.Value);
            }
            var outp = new List<Pre>();
            var stack = new Stack<Pre>();
            long used = 0;
            for (int i = roots.Count - 1; i >= 0; i--)
                stack.Push(new Pre { K = roots[i], Dep = 1, Num = nums ? (i + 1).ToString(System.Globalization.CultureInfo.InvariantCulture) : null });
            while (stack.Count > 0)
            {
                Pre p = stack.Pop();
                outp.Add(p);
                List<string> ch = kids[p.K];
                for (int i = ch.Count - 1; i >= 0; i--)
                {
                    string nn = null;
                    if (nums)
                    {
                        nn = p.Num + "." + (i + 1).ToString(System.Globalization.CultureInfo.InvariantCulture);
                        used += nn.Length;
                        if (used > OutlineChars) throw Fail.Range("番号が長すぎます", TreeErrorCodes.OutlineTooLong);
                    }
                    stack.Push(new Pre { K = ch[i], Dep = p.Dep + 1, Num = nn });
                }
            }
            return outp;
        }

        private static void Need(Loaded t, string k)
        {
            if (!t.Row.ContainsKey(k)) throw Fail.Invalid(null, "表に無い id です", TreeErrorCodes.UnknownId);
        }

        private static Loaded LoadTree(IList<string[]> table)
        {
            Scaled.NeedRows(table.Count);
            return TreeLoad.Load(table);
        }

        /// <summary>k の子孫（k を含まない）を深さ優先で</summary>
        private static List<string> Descend(Loaded t, string k)
        {
            var outp = new List<string>();
            var stack = new Stack<string>();
            List<string> ch = t.Kids[k];
            for (int i = ch.Count - 1; i >= 0; i--) stack.Push(ch[i]);
            while (stack.Count > 0)
            {
                string u = stack.Pop();
                outp.Add(u);
                List<string> c2 = t.Kids[u];
                for (int i = c2.Count - 1; i >= 0; i--) stack.Push(c2[i]);
            }
            return outp;
        }

        private static List<string> Up(Loaded t, string k)
        {
            var outp = new List<string>();
            string p = t.Par[k];
            while (p != null)
            {
                outp.Add(p);
                p = t.Par[p];
            }
            return outp;
        }

        private static int Need01(long v)
        {
            if (v < 0 || v > 1) throw Fail.Invalid(null, "0 か 1 です", ComErrorCodes.BadEnum);
            return (int)v;
        }

        /// <summary>診断（種類・id・詳細の行）。DUPLICATE（重複）・ORPHAN（親が表に無い）・CYCLE（循環）</summary>
        public static IList<string[]> Check(IList<string[]> table)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                Loaded t = TreeLoad.Load(table, true);
                var outp = new List<string[]>();
                foreach (string k in t.Ids)
                    if (t.Dups.ContainsKey(k)) outp.Add(new[] { "DUPLICATE", k, t.Dups[k].ToString(System.Globalization.CultureInfo.InvariantCulture) });
                foreach (string k in t.Orphans) outp.Add(new[] { "ORPHAN", k, t.RawPar[k] });
                foreach (string k in t.Ids)
                    if (t.Cyc.Contains(k)) outp.Add(new[] { "CYCLE", k, "" });
                return outp;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeCheck, new object[] { table }))
            {
                throw;
            }
        }

        /// <summary>循環があるか</summary>
        public static bool HasCycle(IList<string[]> table)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                return TreeLoad.Load(table, true).Cyc.Count > 0;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeHasCycle, new object[] { table }))
            {
                throw;
            }
        }

        /// <summary>循環に含まれる id（表の順）</summary>
        public static IList<string> CycleMembers(IList<string[]> table)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                Loaded t = TreeLoad.Load(table, true);
                var outp = new List<string>();
                foreach (string k in t.Ids) if (t.Cyc.Contains(k)) outp.Add(k);
                return outp;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeCycleMembers, new object[] { table }))
            {
                throw;
            }
        }

        /// <summary>根（表の順）</summary>
        public static IList<string> Roots(IList<string[]> table)
        {
            try
            {
                return new List<string>(LoadTree(table).Roots);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeRoots, new object[] { table }))
            {
                throw;
            }
        }

        /// <summary>親が表に無い id</summary>
        public static IList<string> Orphans(IList<string[]> table)
        {
            try
            {
                return new List<string>(LoadTree(table).Orphans);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeOrphans, new object[] { table }))
            {
                throw;
            }
        }

        /// <summary>子</summary>
        public static IList<string> Children(IList<string[]> table, string id)
        {
            try
            {
                Loaded t = LoadTree(table);
                Need(t, id);
                return new List<string>(t.Kids[id]);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeChildren, new object[] { table, id }))
            {
                throw;
            }
        }

        /// <summary>子孫（深さ優先。includeSelf なら自分を先頭に）</summary>
        public static IList<string> Descendants(IList<string[]> table, string id, bool includeSelf)
        {
            try
            {
                Loaded t = LoadTree(table);
                Need(t, id);
                var outp = new List<string>();
                if (includeSelf) outp.Add(id);
                outp.AddRange(Descend(t, id));
                return outp;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeDescendants, new object[] { table, id, includeSelf }))
            {
                throw;
            }
        }

        /// <summary>祖先（親から根の順）</summary>
        public static IList<string> Ancestors(IList<string[]> table, string id)
        {
            try
            {
                Loaded t = LoadTree(table);
                Need(t, id);
                return Up(t, id);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeAncestors, new object[] { table, id }))
            {
                throw;
            }
        }

        /// <summary>根から id までの経路（3 列目があれば表示名）を sep でつないだ文字列</summary>
        public static string Path(IList<string[]> table, string id, string sep)
        {
            try
            {
                Loaded t = LoadTree(table);
                Need(t, id);
                var chain = new List<string> { id };
                chain.AddRange(Up(t, id));
                chain.Reverse();
                var parts = new List<string>();
                foreach (string k in chain)
                {
                    string[] r = t.Row[k];
                    parts.Add(r.Length >= 3 && r[2] != "" ? r[2] : k);
                }
                return string.Join(sep, parts);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreePath, new object[] { table, id, sep }))
            {
                throw;
            }
        }

        /// <summary>深さ（根が base）</summary>
        public static int Depth(IList<string[]> table, string id, long baseNo)
        {
            try
            {
                Loaded t = LoadTree(table);
                int b = Need01(baseNo);
                Need(t, id);
                return Up(t, id).Count + b;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeDepth, new object[] { table, id, baseNo }))
            {
                throw;
            }
        }

        /// <summary>葉か</summary>
        public static bool IsLeaf(IList<string[]> table, string id)
        {
            try
            {
                Loaded t = LoadTree(table);
                Need(t, id);
                return t.Kids[id].Count == 0;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeIsLeaf, new object[] { table, id }))
            {
                throw;
            }
        }

        /// <summary>葉（深さ優先の順）</summary>
        public static IList<string> Leaves(IList<string[]> table)
        {
            try
            {
                Loaded t = LoadTree(table);
                var outp = new List<string>();
                foreach (Pre p in Preorder(t)) if (t.Kids[p.K].Count == 0) outp.Add(p.K);
                return outp;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeLeaves, new object[] { table }))
            {
                throw;
            }
        }

        /// <summary>部分木の大きさ（自分を含む）</summary>
        public static int SubtreeSize(IList<string[]> table, string id)
        {
            try
            {
                Loaded t = LoadTree(table);
                Need(t, id);
                return 1 + Descend(t, id).Count;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeSubtreeSize, new object[] { table, id }))
            {
                throw;
            }
        }

        /// <summary>id が ancestor の子孫か</summary>
        public static bool IsDescendant(IList<string[]> table, string id, string ancestor)
        {
            try
            {
                Loaded t = LoadTree(table);
                Need(t, id);
                Need(t, ancestor);
                return Up(t, id).Contains(ancestor);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeIsDescendant, new object[] { table, id, ancestor }))
            {
                throw;
            }
        }

        /// <summary>最も近い共通の祖先（自分自身を含む）。無ければ null</summary>
        public static string LowestCommonAncestor(IList<string[]> table, string a, string b)
        {
            try
            {
                Loaded t = LoadTree(table);
                Need(t, a);
                Need(t, b);
                var sa = new HashSet<string>(Up(t, a)) { a };
                var cand = new List<string> { b };
                cand.AddRange(Up(t, b));
                foreach (string k in cand) if (sa.Contains(k)) return k;
                return null;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeLowestCommonAncestor, new object[] { table, a, b }))
            {
                throw;
            }
        }

        /// <summary>id の親を newParent（空なら根）に付け替えると循環するか</summary>
        public static bool WouldCycle(IList<string[]> table, string id, string newParent)
        {
            try
            {
                Loaded t = LoadTree(table);
                Need(t, id);
                if (newParent == "") return false;
                Need(t, newParent);
                return newParent == id || Up(t, newParent).Contains(id);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeWouldCycle, new object[] { table, id, newParent }))
            {
                throw;
            }
        }

        /// <summary>深さ優先の並び（番号・id・深さ）。sort 0: 表の順・1: id の順</summary>
        public static IList<string[]> DfsOrder(IList<string[]> table, long sort)
        {
            try
            {
                Loaded t = LoadTree(table);
                int s = Need01(sort);
                var outp = new List<string[]>();
                foreach (Pre p in Preorder(t, s, true))
                    outp.Add(new[] { p.Num, p.K, p.Dep.ToString(System.Globalization.CultureInfo.InvariantCulture) });
                return outp;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeDfsOrder, new object[] { table, sort }))
            {
                throw;
            }
        }

        /// <summary>部分木ごとの集計（agg 0: 合計・1: 件数・2: 最大・3: 最小）。表は 子|親|値</summary>
        public static IList<string[]> Rollup(IList<string[]> table, long agg)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                if (agg < 0 || agg > 3) throw Fail.Invalid(null, "集計は 0〜3 です", ComErrorCodes.BadEnum);
                Loaded t = TreeLoad.Load(table);
                var vals = new Dictionary<string, BigInteger>();
                var ps = new List<KeyValuePair<string, Dec>>();
                foreach (string k in t.Ids)
                {
                    string[] r = t.Row[k];
                    if (r.Length >= 3 && r[2] != "") ps.Add(new KeyValuePair<string, Dec>(k, Scaled.ParseDec(r[2])));
                }
                int s = 0;
                foreach (var kv in ps) if (kv.Value.Sc > s) s = kv.Value.Sc;
                foreach (var kv in ps) vals[kv.Key] = Scaled.Rescale(kv.Value.M, kv.Value.Sc, s);
                List<Pre> order = Preorder(t);
                var cnt = new Dictionary<string, int>();
                var tot = new Dictionary<string, BigInteger>();
                var mx = new Dictionary<string, BigInteger?>();
                var mn = new Dictionary<string, BigInteger?>();
                foreach (string k in t.Ids)
                {
                    BigInteger v;
                    bool has = vals.TryGetValue(k, out v);
                    cnt[k] = has ? 1 : 0;
                    tot[k] = has ? v : BigInteger.Zero;
                    mx[k] = has ? (BigInteger?)v : null;
                    mn[k] = has ? (BigInteger?)v : null;
                }
                for (int i = order.Count - 1; i >= 0; i--)
                {
                    string k = order[i].K;
                    string p = t.Par[k];
                    if (p == null) continue;
                    cnt[p] += cnt[k];
                    tot[p] += tot[k];
                    if (mx[k].HasValue && (!mx[p].HasValue || mx[k].Value > mx[p].Value)) mx[p] = mx[k];
                    if (mn[k].HasValue && (!mn[p].HasValue || mn[k].Value < mn[p].Value)) mn[p] = mn[k];
                }
                var outp = new List<string[]>();
                foreach (Pre o in order)
                {
                    string k = o.K;
                    string own = vals.ContainsKey(k) ? Scaled.FmtDec(vals[k], s) : "";
                    string tv;
                    if (agg == 0) tv = Scaled.FmtDec(Scaled.Ck(tot[k]), s);
                    else if (agg == 1) tv = cnt[k].ToString(System.Globalization.CultureInfo.InvariantCulture);
                    else if (agg == 2) tv = mx[k].HasValue ? Scaled.FmtDec(mx[k].Value, s) : "";
                    else tv = mn[k].HasValue ? Scaled.FmtDec(mn[k].Value, s) : "";
                    outp.Add(new[] { k, own, tv });
                }
                return outp;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeRollup, new object[] { table, agg }))
            {
                throw;
            }
        }
    }
}
