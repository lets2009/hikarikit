using System;
using System.Collections.Generic;

namespace MileageTechno.HikariKit.Doitsu
{
    /// <summary>1 つの表の中の「同じ」を束ねる。仕様は 説明書_同一判定モジュール.md。浮動小数点は使わない。</summary>
    public static class Cluster
    {
        /// <summary>しきい値以上の組</summary>
        private sealed class Edge
        {
            public int I;
            public int J;
            public int Score;
            public int[] Per;
        }

        private sealed class Prepared
        {
            public Score.Spec Spec;
            public readonly List<Score.NormRow> Norms = new List<Score.NormRow>();
            public readonly List<Edge> Edges = new List<Edge>();
        }

        private static string BlockKey(string kind, string v, int n)
        {
            string nv = Score.Normalize(kind, v);
            if (nv.Length == 0) return null;
            if (kind == "phone") return nv.Length > n ? nv.Substring(nv.Length - n) : nv;
            int[] cps = Score.CodePoints(nv);
            if (cps.Length <= n) return nv;
            // 頭の n コードポイントぶんの文字数
            int chars = 0;
            for (int k = 0; k < n; k++) chars += cps[k] > 0xFFFF ? 2 : 1;
            return nv.Substring(0, chars);
        }

        /// <summary>比べる組（i &lt; j、0 始まり）を (i, j) の昇順の long（i を上位 32 ビット）で返す</summary>
        private static long[] Candidates(IReadOnlyList<IReadOnlyList<string>> rows, Score.Spec sp)
        {
            int n = rows.Count;
            if (sp.Block.Count == 0)
            {
                long total = (long)n * (n - 1) / 2;
                if (total > sp.MaxPairs) throw Score.Bad("比べる組の数が max_pairs を超えています", DoitsuErrorCodes.TooManyPairs);
                var all = new long[(int)total];
                int k = 0;
                for (int i = 0; i < n; i++)
                {
                    for (int j = i + 1; j < n; j++) all[k++] = ((long)i << 32) | (uint)j;
                }
                return all;
            }
            var pairs = new HashSet<long>();
            foreach (Score.Fld b in sp.Block)
            {
                var buckets = new Dictionary<string, List<int>>(StringComparer.Ordinal);
                for (int i = 0; i < n; i++)
                {
                    string key = BlockKey(b.Kind, Score.Cell(rows[i], b.Col), b.Num);
                    if (key == null) continue;
                    List<int> l;
                    if (!buckets.TryGetValue(key, out l))
                    {
                        l = new List<int>();
                        buckets[key] = l;
                    }
                    l.Add(i);
                }
                foreach (List<int> idx in buckets.Values)
                {
                    for (int x = 0; x < idx.Count; x++)
                    {
                        for (int y = x + 1; y < idx.Count; y++)
                        {
                            pairs.Add(((long)idx[x] << 32) | (uint)idx[y]);
                            if (pairs.Count > sp.MaxPairs) throw Score.Bad("比べる組の数が max_pairs を超えています", DoitsuErrorCodes.TooManyPairs);
                        }
                    }
                }
            }
            var arr = new long[pairs.Count];
            pairs.CopyTo(arr);
            Array.Sort(arr);
            return arr;
        }

        private static Prepared Prepare(IReadOnlyList<IReadOnlyList<string>> rows, string spec)
        {
            if (rows == null) throw new ArgumentNullException(nameof(rows));
            var p = new Prepared();
            p.Spec = Score.ParseSpec(spec, "fields", "threshold", "block", "max_pairs");
            if (rows.Count > 0)
            {
                int w = 0;
                foreach (IReadOnlyList<string> r in rows) w = Math.Max(w, r.Count);
                foreach (Score.Fld f in p.Spec.Fields)
                {
                    if (f.Col > w) throw Score.Bad("列の番号が表の幅を超えています", DoitsuErrorCodes.ColumnBeyondWidth);
                }
                foreach (Score.Fld f in p.Spec.Block)
                {
                    if (f.Col > w) throw Score.Bad("列の番号が表の幅を超えています", DoitsuErrorCodes.ColumnBeyondWidth);
                }
            }
            foreach (IReadOnlyList<string> r in rows) p.Norms.Add(new Score.NormRow(r, p.Spec.Fields));
            foreach (long c in Candidates(rows, p.Spec))
            {
                int i = (int)(c >> 32);
                int j = (int)(c & 0xFFFFFFFFL);
                int[] per = new int[p.Spec.Fields.Count];
                int s = Score.ScoreOf(p.Norms[i], p.Norms[j], p.Spec.Fields, per);
                if (s >= p.Spec.Threshold) p.Edges.Add(new Edge { I = i, J = j, Score = s, Per = per });
            }
            return p;
        }

        private static int Find(int[] parent, int x)
        {
            while (parent[x] != x)
            {
                parent[x] = parent[parent[x]];
                x = parent[x];
            }
            return x;
        }

        /// <summary>表 <paramref name="rows" /> の各件をまとまりに束ね、件番号の順に <see cref="GroupRow" /> を返す。spec が不正なら <see cref="HikariKitDoitsuException" />。</summary>
        public static IReadOnlyList<GroupRow> Group(IReadOnlyList<IReadOnlyList<string>> rows, string spec)
        {
            try
            {
                Prepared p = Prepare(rows, spec);
                int n = rows.Count;
                int[] parent = new int[n];
                for (int i = 0; i < n; i++) parent[i] = i;
                int[] bestScore = new int[n];
                int[] bestWith = new int[n];
                for (int i = 0; i < n; i++) bestWith[i] = -1;
                foreach (Edge e in p.Edges)
                {
                    int ri = Find(parent, e.I);
                    int rj = Find(parent, e.J);
                    if (ri != rj)
                    {
                        if (ri < rj) parent[rj] = ri;
                        else parent[ri] = rj;
                    }
                    for (int k = 0; k < 2; k++)
                    {
                        int a = k == 0 ? e.I : e.J;
                        int b = k == 0 ? e.J : e.I;
                        if (bestWith[a] < 0 || e.Score > bestScore[a] || (e.Score == bestScore[a] && b < bestWith[a]))
                        {
                            bestScore[a] = e.Score;
                            bestWith[a] = b;
                        }
                    }
                }
                var result = new List<GroupRow>();
                int[] per = new int[p.Spec.Fields.Count];
                for (int i = 0; i < n; i++)
                {
                    int rep = Find(parent, i);
                    int rs = rep == i ? 100 : Score.ScoreOf(p.Norms[i], p.Norms[rep], p.Spec.Fields, per);
                    if (bestWith[i] < 0) result.Add(new GroupRow(i + 1, rep + 1, rep + 1, rs, 0, 0));
                    else result.Add(new GroupRow(i + 1, rep + 1, rep + 1, rs, bestWith[i] + 1, bestScore[i]));
                }
                return result;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DoitsuErrorCodes.LookClusterGroup, new object[] { rows, spec }))
            {
                throw;
            }
        }

        /// <summary>比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に <see cref="PairRow" /> で返す。spec が不正なら <see cref="HikariKitDoitsuException" />。</summary>
        public static IReadOnlyList<PairRow> Pairs(IReadOnlyList<IReadOnlyList<string>> rows, string spec)
        {
            try
            {
                Prepared p = Prepare(rows, spec);
                var result = new List<PairRow>();
                foreach (Edge e in p.Edges) result.Add(new PairRow(e.I + 1, e.J + 1, e.Score, Score.Detail(p.Spec.Fields, e.Per)));
                return result;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DoitsuErrorCodes.LookClusterPairs, new object[] { rows, spec }))
            {
                throw;
            }
        }
    }
}
