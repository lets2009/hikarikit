package com.mileagetechno.hikarikit.doitsu;

import com.mileagetechno.hikarikit.ComErrorDetail;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** 1 つの表の中の「同じ」を束ねる。仕様は 説明書_同一判定モジュール.md。浮動小数点は使わない。 */
public final class Cluster {
    private Cluster() {
    }

    /** しきい値以上の組。 */
    private static final class Edge {
        final int i;
        final int j;
        final int score;
        final int[] per;

        Edge(int i, int j, int score, int[] per) {
            this.i = i;
            this.j = j;
            this.score = score;
            this.per = per;
        }
    }

    private static final class Prepared {
        Score.Spec spec;
        List<Score.NormRow> norms = new ArrayList<Score.NormRow>();
        List<Edge> edges = new ArrayList<Edge>();
    }

    private static String blockKey(String kind, String v, int n) {
        String nv = Score.normalize(kind, v);
        if (nv.isEmpty()) {
            return null;
        }
        if (kind.equals("phone")) {
            return nv.length() > n ? nv.substring(nv.length() - n) : nv;
        }
        int cps = nv.codePointCount(0, nv.length());
        return cps > n ? nv.substring(0, nv.offsetByCodePoints(0, n)) : nv;
    }

    /** 比べる組（i &lt; j、0 始まり）を (i, j) の昇順の long（i を上位 32 ビット）で返す。 */
    private static long[] candidates(List<List<String>> rows, Score.Spec sp) {
        int n = rows.size();
        if (sp.block.isEmpty()) {
            long total = (long) n * (n - 1) / 2;
            if (total > sp.maxPairs) {
                throw Score.bad(DoitsuErrorCodes.TOO_MANY_PAIRS, "比べる組の数が max_pairs を超えています");
            }
            long[] out = new long[(int) total];
            int k = 0;
            for (int i = 0; i < n; i++) {
                for (int j = i + 1; j < n; j++) {
                    out[k++] = ((long) i << 32) | j;
                }
            }
            return out;
        }
        Set<Long> pairs = new HashSet<Long>();
        for (Score.Fld b : sp.block) {
            Map<String, List<Integer>> buckets = new HashMap<String, List<Integer>>();
            for (int i = 0; i < n; i++) {
                String k = blockKey(b.kind, Score.cell(rows.get(i), b.col), b.num);
                if (k != null) {
                    List<Integer> l = buckets.get(k);
                    if (l == null) {
                        l = new ArrayList<Integer>();
                        buckets.put(k, l);
                    }
                    l.add(i);
                }
            }
            for (List<Integer> idx : buckets.values()) {
                for (int x = 0; x < idx.size(); x++) {
                    for (int y = x + 1; y < idx.size(); y++) {
                        pairs.add(((long) idx.get(x) << 32) | idx.get(y));
                        if (pairs.size() > sp.maxPairs) {
                            throw Score.bad(DoitsuErrorCodes.TOO_MANY_PAIRS, "比べる組の数が max_pairs を超えています");
                        }
                    }
                }
            }
        }
        long[] out = new long[pairs.size()];
        int k = 0;
        for (Long p : pairs) {
            out[k++] = p;
        }
        Arrays.sort(out);
        return out;
    }

    private static Prepared prepare(List<List<String>> rows, String spec) {
        Prepared p = new Prepared();
        p.spec = Score.parseSpec(spec, "fields", "threshold", "block", "max_pairs");
        if (!rows.isEmpty()) {
            int w = 0;
            for (List<String> r : rows) {
                w = Math.max(w, r.size());
            }
            for (Score.Fld f : p.spec.fields) {
                if (f.col > w) {
                    throw Score.bad(DoitsuErrorCodes.COLUMN_BEYOND_WIDTH, "列の番号が表の幅を超えています");
                }
            }
            for (Score.Fld f : p.spec.block) {
                if (f.col > w) {
                    throw Score.bad(DoitsuErrorCodes.COLUMN_BEYOND_WIDTH, "列の番号が表の幅を超えています");
                }
            }
        }
        for (List<String> r : rows) {
            p.norms.add(new Score.NormRow(r, p.spec.fields));
        }
        for (long c : candidates(rows, p.spec)) {
            int i = (int) (c >>> 32);
            int j = (int) (c & 0xFFFFFFFFL);
            int[] per = new int[p.spec.fields.size()];
            int s = Score.score(p.norms.get(i), p.norms.get(j), p.spec.fields, per);
            if (s >= p.spec.threshold) {
                p.edges.add(new Edge(i, j, s, per));
            }
        }
        return p;
    }

    private static int find(int[] parent, int x) {
        while (parent[x] != x) {
            parent[x] = parent[parent[x]];
            x = parent[x];
        }
        return x;
    }

    /** 表 {@code rows} の各件をまとまりに束ね、件番号の順に {@link GroupRow} を返す。 */
    public static List<GroupRow> group(List<List<String>> rows, String spec) {
        try {
            return implGroup(rows, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DoitsuErrorCodes.LOOK_CLUSTER_GROUP, new Object[] {rows, spec});
        }
    }

    private static List<GroupRow> implGroup(List<List<String>> rows, String spec) {
        Prepared p = prepare(rows, spec);
        int n = rows.size();
        int[] parent = new int[n];
        for (int i = 0; i < n; i++) {
            parent[i] = i;
        }
        int[] bestScore = new int[n];
        int[] bestWith = new int[n];
        Arrays.fill(bestWith, -1);
        for (Edge e : p.edges) {
            int ri = find(parent, e.i);
            int rj = find(parent, e.j);
            if (ri != rj) {
                if (ri < rj) {
                    parent[rj] = ri;
                } else {
                    parent[ri] = rj;
                }
            }
            for (int k = 0; k < 2; k++) {
                int a = k == 0 ? e.i : e.j;
                int b = k == 0 ? e.j : e.i;
                if (bestWith[a] < 0 || e.score > bestScore[a]) { // 辺は (i, j) の昇順なので、同点なら先に見た相手（番号が小さい方）を残す
                    bestScore[a] = e.score;
                    bestWith[a] = b;
                }
            }
        }
        List<GroupRow> out = new ArrayList<GroupRow>();
        int[] per = new int[p.spec.fields.size()];
        for (int i = 0; i < n; i++) {
            int rep = find(parent, i);
            int rs = rep == i ? 100 : Score.score(p.norms.get(i), p.norms.get(rep), p.spec.fields, per);
            if (bestWith[i] < 0) {
                out.add(new GroupRow(i + 1, rep + 1, rep + 1, rs, 0, 0));
            } else {
                out.add(new GroupRow(i + 1, rep + 1, rep + 1, rs, bestWith[i] + 1, bestScore[i]));
            }
        }
        return out;
    }

    /** 比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に {@link PairRow} で返す。 */
    public static List<PairRow> pairs(List<List<String>> rows, String spec) {
        try {
            return implPairs(rows, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DoitsuErrorCodes.LOOK_CLUSTER_PAIRS, new Object[] {rows, spec});
        }
    }

    private static List<PairRow> implPairs(List<List<String>> rows, String spec) {
        Prepared p = prepare(rows, spec);
        List<PairRow> out = new ArrayList<PairRow>();
        for (Edge e : p.edges) {
            out.add(new PairRow(e.i + 1, e.j + 1, e.score, Score.detail(p.spec.fields, e.per)));
        }
        return out;
    }
}
