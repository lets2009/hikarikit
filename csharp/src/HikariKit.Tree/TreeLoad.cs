using System.Collections.Generic;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Tree
{
    /// <summary>読み込んだ親子の表。Ids は出てきた順の id（重複は最初の行だけ）、Par は親（根なら null）、Kids は子（表の順）</summary>
    internal sealed class Loaded
    {
        public List<string> Ids = new List<string>();
        public Dictionary<string, string[]> Row = new Dictionary<string, string[]>();
        public Dictionary<string, int> Dups = new Dictionary<string, int>();
        public Dictionary<string, string> RawPar = new Dictionary<string, string>();
        public Dictionary<string, string> Par = new Dictionary<string, string>();
        public List<string> Orphans = new List<string>();
        public HashSet<string> Cyc;
        public Dictionary<string, List<string>> Kids = new Dictionary<string, List<string>>();
        public List<string> Roots = new List<string>();
    }

    /// <summary>親子の表の読み込み（tree と hiercode が使う内部の部品）。再帰を使わない</summary>
    internal static class TreeLoad
    {
        /// <summary>
        /// 親子の表 <c>子|親|…</c> を読む。tolerant なら重複・循環があっても読む（診断用）。
        /// 重複した id は最初の行を採る。親が表に無い行は orphans に入れ、根として扱う。tolerant でなくて重複・循環があれば !INVALID
        /// </summary>
        public static Loaded Load(IList<string[]> rows, bool tolerant = false)
        {
            var t = new Loaded();
            foreach (string[] r in rows)
                if (r.Length < 2 || r[0] == "") throw Fail.Invalid(null, "行の形が不正です（子|親|…）", TreeErrorCodes.BadRow);
            foreach (string[] r in rows)
            {
                string k = r[0];
                if (t.Row.ContainsKey(k))
                {
                    int c;
                    t.Dups.TryGetValue(k, out c);
                    t.Dups[k] = (c == 0 ? 1 : c) + 1;
                    continue;
                }
                t.Row[k] = r;
                t.Ids.Add(k);
                t.RawPar[k] = r[1];
            }
            foreach (string k in t.Ids)
            {
                string p = t.RawPar[k];
                if (p == "") t.Par[k] = null;
                else if (t.Row.ContainsKey(p)) t.Par[k] = p;
                else
                {
                    t.Par[k] = null;
                    t.Orphans.Add(k);
                }
            }
            t.Cyc = CycleSet(t.Ids, t.Par);
            if (!tolerant && (t.Dups.Count > 0 || t.Cyc.Count > 0)) throw Fail.Invalid(null, "id の重複か循環があります", TreeErrorCodes.DupOrCycle);
            foreach (string k in t.Ids) t.Kids[k] = new List<string>();
            foreach (string k in t.Ids)
            {
                string p = t.Par[k];
                if (p == null) t.Roots.Add(k);
                else t.Kids[p].Add(k);
            }
            return t;
        }

        /// <summary>親をたどる辺でできる循環に含まれる id の集合</summary>
        public static HashSet<string> CycleSet(IList<string> ids, Dictionary<string, string> par)
        {
            var state = new Dictionary<string, int>();
            var cyc = new HashSet<string>();
            foreach (string s in ids)
            {
                if (state.ContainsKey(s)) continue;
                var path = new List<string>();
                string u = s;
                while (u != null && !state.ContainsKey(u))
                {
                    state[u] = 1;
                    path.Add(u);
                    u = par[u];
                }
                int st;
                if (u != null && state.TryGetValue(u, out st) && st == 1)
                {
                    int j = path.IndexOf(u);
                    for (int i = j; i < path.Count; i++) cyc.Add(path[i]);
                }
                foreach (string v in path) state[v] = 2;
            }
            return cyc;
        }
    }
}
