package com.mileagetechno.hikarikit.codemap;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_LIST;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.cell;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.foldKey;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.strip;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.migrate.MigrateCore;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;
import java.util.TreeSet;

/**
 * コード変換表（旧コード→新コード）の適用・検査・組み替え（関数 id {@code codemap.map.*}）。
 * 表は「旧|新」の 2 列の行（足りない行は INVALID@map:行）。
 */
public final class CodeMap {
    private CodeMap() {
    }

    private static final String[] REASONS_MAP = {"", "旧コードが空です", "新コードが空です", "同じ行が重複しています",
        "同じ旧コードに別の新コードがあります（1対多）", "旧コードと新コードが同じです", "循環しています",
        "連鎖しています（新コードがさらに別のコードに変わります）"};

    private static final class Opts {
        int missing;
        int dup;
        int fold;
        int header;
        int blank;
        int unmatched;
        String dflt;
    }

    private static Opts mapOpts(String options, String... allowed) {
        Map<String, String> o = MigrateCore.parseOpts(options, allowed);
        Opts r = new Opts();
        r.missing = MigrateCore.optInt(o, "missing", 0, 3, 0);
        r.dup = MigrateCore.optInt(o, "dup", 0, 2, 0);
        r.fold = MigrateCore.optInt(o, "fold", 0, 7, 0);
        r.header = MigrateCore.optInt(o, "header", 0, 1, 0);
        r.blank = MigrateCore.optInt(o, "blank", 0, 1, 0);
        r.unmatched = MigrateCore.optInt(o, "unmatched", 0, 2, 0);
        r.dflt = o.get("default");
        if (r.missing == 3 && r.dflt == null) {
            throw HikariKitError.invalid("default", "不正な値です", CodemapErrorCodes.MISSING_DEFAULT);
        }
        return r;
    }

    private static final String[] APPLY_OPTS = {"missing", "default", "dup", "fold", "header", "blank"};

    private static final class Ent {
        final int i;
        final String oldc;
        final String newc;

        Ent(int i, String oldc, String newc) {
            this.i = i;
            this.oldc = oldc;
            this.newc = newc;
        }
    }

    private static List<Ent> loadMap(List<List<String>> table, int header, String label) {
        MigrateCore.checkTable(table);
        List<Ent> out = new ArrayList<Ent>();
        for (int i = 1; i <= table.size(); i++) {
            if (header == 1 && i == 1) {
                continue;
            }
            List<String> r = table.get(i - 1);
            if (r.size() < 2) {
                throw HikariKitError.invalid(label + ":" + i, "不正な値です", CodemapErrorCodes.SHORT_MAP_ROW);
            }
            out.add(new Ent(i, r.get(0), r.get(1)));
        }
        return out;
    }

    private static Map<String, List<String>> index(List<Ent> entries, int fold) {
        Map<String, List<String>> idx = new HashMap<String, List<String>>();
        for (Ent e : entries) {
            String k = foldKey(e.oldc, fold);
            List<String> l = idx.get(k);
            if (l == null) {
                l = new ArrayList<String>();
                idx.put(k, l);
            }
            l.add(e.newc);
        }
        return idx;
    }

    private static int distinct(List<String> l) {
        return new HashSet<String>(l).size();
    }

    private static String lookup(String code, Map<String, List<String>> idx, Opts o) {
        if (o.blank == 1 && strip(code).isEmpty()) {
            return code;
        }
        String key = foldKey(code, o.fold);
        List<String> news = idx.get(key);
        if (news == null) {
            int m = o.missing;
            if (m == 0) {
                throw HikariKitError.invalid(null, "不正な値です", CodemapErrorCodes.CODE_NOT_FOUND);
            }
            if (m == 1) {
                return code;
            }
            if (m == 2) {
                return "";
            }
            return o.dflt;
        }
        if (distinct(news) > 1) {
            if (o.dup == 0) {
                throw HikariKitError.invalid(null, "不正な値です", CodemapErrorCodes.CONFLICTING_MAPPING);
            }
            return o.dup == 1 ? news.get(0) : news.get(news.size() - 1);
        }
        return news.get(0);
    }

    private static final class Edge {
        final int i;
        final String a;
        final String b;

        Edge(int i, String a, String b) {
            this.i = i;
            this.a = a;
            this.b = b;
        }
    }

    /** 辺 旧→新（空・自分自身は除く）。 */
    private static List<Edge> graph(List<Ent> entries, int fold) {
        List<Edge> out = new ArrayList<Edge>();
        for (Ent e : entries) {
            String a = foldKey(e.oldc, fold);
            String b = foldKey(e.newc, fold);
            if (!strip(e.oldc).isEmpty() && !strip(e.newc).isEmpty() && !a.equals(b)) {
                out.add(new Edge(e.i, a, b));
            }
        }
        return out;
    }

    private static final class Scc {
        final Map<String, Integer> comp = new HashMap<String, Integer>();
        final Map<Integer, Integer> sizes = new HashMap<Integer, Integer>();
    }

    /** 強連結成分（Tarjan・再帰なし）。 */
    private static Scc scc(List<Edge> edges) {
        Map<String, List<String>> adj = new HashMap<String, List<String>>();
        for (Edge e : edges) {
            List<String> l = adj.get(e.a);
            if (l == null) {
                l = new ArrayList<String>();
                adj.put(e.a, l);
            }
            l.add(e.b);
            if (!adj.containsKey(e.b)) {
                adj.put(e.b, new ArrayList<String>());
            }
        }
        Map<String, Integer> index = new HashMap<String, Integer>();
        Map<String, Integer> low = new HashMap<String, Integer>();
        Set<String> onst = new HashSet<String>();
        Scc res = new Scc();
        List<String> stack = new ArrayList<String>();
        int counter = 0;
        int ncomp = 0;
        List<String> roots = new ArrayList<String>(adj.keySet());
        Collections.sort(roots, MigrateCore.CP_ORDER);
        for (String root : roots) {
            if (index.containsKey(root)) {
                continue;
            }
            List<String> wv = new ArrayList<String>();
            List<Integer> wp = new ArrayList<Integer>();
            wv.add(root);
            wp.add(Integer.valueOf(0));
            index.put(root, Integer.valueOf(counter));
            low.put(root, Integer.valueOf(counter));
            counter++;
            stack.add(root);
            onst.add(root);
            while (!wv.isEmpty()) {
                int top = wv.size() - 1;
                String v = wv.get(top);
                int pi = wp.get(top).intValue();
                List<String> av = adj.get(v);
                if (pi < av.size()) {
                    wp.set(top, Integer.valueOf(pi + 1));
                    String w = av.get(pi);
                    if (!index.containsKey(w)) {
                        index.put(w, Integer.valueOf(counter));
                        low.put(w, Integer.valueOf(counter));
                        counter++;
                        stack.add(w);
                        onst.add(w);
                        wv.add(w);
                        wp.add(Integer.valueOf(0));
                    } else if (onst.contains(w)) {
                        low.put(v, Integer.valueOf(Math.min(low.get(v).intValue(), index.get(w).intValue())));
                    }
                } else {
                    wv.remove(top);
                    wp.remove(top);
                    if (!wv.isEmpty()) {
                        String u = wv.get(wv.size() - 1);
                        low.put(u, Integer.valueOf(Math.min(low.get(u).intValue(), low.get(v).intValue())));
                    }
                    if (low.get(v).intValue() == index.get(v).intValue()) {
                        int n = 0;
                        while (true) {
                            String w = stack.remove(stack.size() - 1);
                            onst.remove(w);
                            res.comp.put(w, Integer.valueOf(ncomp));
                            n++;
                            if (w.equals(v)) {
                                break;
                            }
                        }
                        res.sizes.put(Integer.valueOf(ncomp), Integer.valueOf(n));
                        ncomp++;
                    }
                }
            }
        }
        return res;
    }

    private static List<String> row(String... cells) {
        return new ArrayList<String>(Arrays.asList(cells));
    }

    /** 変換表のキーのゆれをそろえる。 */
    public static String normalizeKey(String code, int fold) {
        try {
            return implNormalizeKey(code, fold);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_NORMALIZE_KEY, new Object[] {code, fold});
        }
    }

    private static String implNormalizeKey(String code, int fold) {
        if (fold < 0 || fold > 7) {
            throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM);
        }
        return foldKey(code, fold);
    }

    /** 旧コードを新コードに変える（見つからないときの扱いを選ぶ）。 */
    public static String apply(String code, List<List<String>> mp, String options) {
        try {
            return implApply(code, mp, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_APPLY, new Object[] {code, mp, options});
        }
    }

    private static String implApply(String code, List<List<String>> mp, String options) {
        Opts o = mapOpts(options, APPLY_OPTS);
        return lookup(code, index(loadMap(mp, o.header, "map"), o.fold), o);
    }

    /** コードの一覧をまとめて変える。 */
    public static List<String> applyAll(List<String> codes, List<List<String>> mp, String options) {
        try {
            return implApplyAll(codes, mp, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_APPLY_ALL, new Object[] {codes, mp, options});
        }
    }

    private static List<String> implApplyAll(List<String> codes, List<List<String>> mp, String options) {
        Opts o = mapOpts(options, APPLY_OPTS);
        if (codes.size() > MAX_LIST) {
            throw HikariKitError.range("範囲の外です", CodemapErrorCodes.LIST_TOO_LONG);
        }
        Map<String, List<String>> idx = index(loadMap(mp, o.header, "map"), o.fold);
        List<String> out = new ArrayList<String>();
        int i = 0;
        for (String c : codes) {
            i++;
            try {
                out.add(lookup(c, idx, o));
            } catch (IllegalArgumentException e) {
                throw MigrateCore.at(e, String.valueOf(i));
            }
        }
        return out;
    }

    /** 表の 1 列のコードを変える。 */
    public static List<List<String>> applyColumn(List<List<String>> table, int col, List<List<String>> mp, String options) {
        try {
            return implApplyColumn(table, col, mp, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_APPLY_COLUMN, new Object[] {table, col, mp, options});
        }
    }

    private static List<List<String>> implApplyColumn(List<List<String>> table, int col, List<List<String>> mp, String options) {
        Opts o = mapOpts(options, APPLY_OPTS);
        MigrateCore.needCol(col);
        // 変換表には header を付けない（header オプションはデータ表の見出し行）
        Map<String, List<String>> idx = index(loadMap(mp, 0, "map"), o.fold);
        MigrateCore.checkTable(table);
        List<List<String>> out = new ArrayList<List<String>>();
        for (int ri = 1; ri <= table.size(); ri++) {
            List<String> r = new ArrayList<String>(table.get(ri - 1));
            if (!(o.header == 1 && ri == 1)) {
                String v;
                try {
                    v = lookup(cell(r, col), idx, o);
                } catch (IllegalArgumentException e) {
                    throw MigrateCore.at(e, ri + ":" + col);
                }
                while (r.size() < col) {
                    r.add("");
                }
                r.set(col - 1, v);
            }
            out.add(r);
        }
        return out;
    }

    private static final class Problem {
        final int i;
        final int c;
        final String oldc;
        final String newc;

        Problem(int i, int c, String oldc, String newc) {
            this.i = i;
            this.c = c;
            this.oldc = oldc;
            this.newc = newc;
        }
    }

    /** 変換表の誤りを調べる（空・重複・1 対多・旧=新・循環・連鎖）。 */
    public static List<List<String>> check(List<List<String>> mp, String options) {
        try {
            return implCheck(mp, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_CHECK, new Object[] {mp, options});
        }
    }

    private static List<List<String>> implCheck(List<List<String>> mp, String options) {
        Opts o = mapOpts(options, "fold", "header");
        List<Ent> ent = loadMap(mp, o.header, "map");
        int fold = o.fold;
        List<Problem> problems = new ArrayList<Problem>();
        Set<List<String>> seen = new HashSet<List<String>>();
        Map<String, Set<String>> newsOf = new HashMap<String, Set<String>>();
        for (Ent e : ent) {
            String k = foldKey(e.oldc, fold);
            Set<String> s = newsOf.get(k);
            if (s == null) {
                s = new HashSet<String>();
                newsOf.put(k, s);
            }
            s.add(foldKey(e.newc, fold));
        }
        List<Edge> edges = graph(ent, fold);
        Scc sc = scc(edges);
        Set<String> outgoing = new HashSet<String>();
        for (Edge e : edges) {
            outgoing.add(e.a);
        }
        for (Ent e : ent) {
            String ko = foldKey(e.oldc, fold);
            String kn = foldKey(e.newc, fold);
            boolean blankO = strip(e.oldc).isEmpty();
            boolean blankN = strip(e.newc).isEmpty();
            if (blankO) {
                problems.add(new Problem(e.i, 1, e.oldc, e.newc));
            }
            if (blankN) {
                problems.add(new Problem(e.i, 2, e.oldc, e.newc));
            }
            if (!blankO) {
                if (seen.contains(Arrays.asList(ko, kn))) {
                    problems.add(new Problem(e.i, 3, e.oldc, e.newc));
                }
                seen.add(Arrays.asList(ko, kn));
                if (newsOf.get(ko).size() > 1) {
                    problems.add(new Problem(e.i, 4, e.oldc, e.newc));
                }
            }
            if (!blankO && !blankN && ko.equals(kn)) {
                problems.add(new Problem(e.i, 5, e.oldc, e.newc));
            }
            if (!blankO && !blankN && !ko.equals(kn)) {
                Integer cko = sc.comp.get(ko);
                if (sc.sizes.get(cko).intValue() >= 2 && cko.equals(sc.comp.get(kn))) {
                    problems.add(new Problem(e.i, 6, e.oldc, e.newc));
                } else if (outgoing.contains(kn)) {
                    problems.add(new Problem(e.i, 7, e.oldc, e.newc));
                }
            }
        }
        Collections.sort(problems, new Comparator<Problem>() {
            @Override
            public int compare(Problem a, Problem b) {
                return a.i != b.i ? Integer.compare(a.i, b.i) : Integer.compare(a.c, b.c);
            }
        });
        List<List<String>> out = new ArrayList<List<String>>();
        for (Problem p : problems) {
            out.add(row(String.valueOf(p.i), p.oldc, p.newc, String.valueOf(p.c), REASONS_MAP[p.c]));
        }
        return out;
    }

    /** 変換表の循環を見つける（番号|コード）。 */
    public static List<List<String>> findCycles(List<List<String>> mp, String options) {
        try {
            return implFindCycles(mp, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_FIND_CYCLES, new Object[] {mp, options});
        }
    }

    private static List<List<String>> implFindCycles(List<List<String>> mp, String options) {
        Opts o = mapOpts(options, "fold", "header");
        List<Edge> edges = graph(loadMap(mp, o.header, "map"), o.fold);
        Scc sc = scc(edges);
        Map<Integer, List<String>> groups = new LinkedHashMap<Integer, List<String>>();
        for (Map.Entry<String, Integer> e : sc.comp.entrySet()) {
            if (sc.sizes.get(e.getValue()).intValue() >= 2) {
                List<String> l = groups.get(e.getValue());
                if (l == null) {
                    l = new ArrayList<String>();
                    groups.put(e.getValue(), l);
                }
                l.add(e.getKey());
            }
        }
        List<List<String>> ordered = new ArrayList<List<String>>(groups.values());
        for (List<String> l : ordered) {
            Collections.sort(l, MigrateCore.CP_ORDER);
        }
        Collections.sort(ordered, new Comparator<List<String>>() {
            @Override
            public int compare(List<String> a, List<String> b) {
                return MigrateCore.cmp(a.get(0), b.get(0));
            }
        });
        List<List<String>> out = new ArrayList<List<String>>();
        int n = 0;
        for (List<String> mem : ordered) {
            n++;
            for (String m : mem) {
                out.add(row(String.valueOf(n), m));
            }
        }
        return out;
    }

    /** 多対 1（別の旧コードが同じ新コードになる）を見つける（新|旧）。 */
    public static List<List<String>> manyToOne(List<List<String>> mp, String options) {
        try {
            return implManyToOne(mp, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_MANY_TO_ONE, new Object[] {mp, options});
        }
    }

    private static List<List<String>> implManyToOne(List<List<String>> mp, String options) {
        Opts o = mapOpts(options, "fold", "header");
        Map<String, TreeSet<String>> byNew = new TreeMap<String, TreeSet<String>>(MigrateCore.CP_ORDER);
        for (Ent e : loadMap(mp, o.header, "map")) {
            TreeSet<String> s = byNew.get(e.newc);
            if (s == null) {
                s = new TreeSet<String>(MigrateCore.CP_ORDER);
                byNew.put(e.newc, s);
            }
            s.add(foldKey(e.oldc, o.fold));
        }
        List<List<String>> out = new ArrayList<List<String>>();
        for (Map.Entry<String, TreeSet<String>> e : byNew.entrySet()) {
            if (e.getValue().size() >= 2) {
                for (String old : e.getValue()) {
                    out.add(row(e.getKey(), old));
                }
            }
        }
        return out;
    }

    /** 1 対多（同じ旧コードに別の新コードがある）を見つける（旧|新）。 */
    public static List<List<String>> oneToMany(List<List<String>> mp, String options) {
        try {
            return implOneToMany(mp, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_ONE_TO_MANY, new Object[] {mp, options});
        }
    }

    private static List<List<String>> implOneToMany(List<List<String>> mp, String options) {
        Opts o = mapOpts(options, "fold", "header");
        Map<String, TreeSet<String>> byOld = new TreeMap<String, TreeSet<String>>(MigrateCore.CP_ORDER);
        for (Ent e : loadMap(mp, o.header, "map")) {
            String k = foldKey(e.oldc, o.fold);
            TreeSet<String> s = byOld.get(k);
            if (s == null) {
                s = new TreeSet<String>(MigrateCore.CP_ORDER);
                byOld.put(k, s);
            }
            s.add(e.newc);
        }
        List<List<String>> out = new ArrayList<List<String>>();
        for (Map.Entry<String, TreeSet<String>> e : byOld.entrySet()) {
            if (e.getValue().size() >= 2) {
                for (String n : e.getValue()) {
                    out.add(row(e.getKey(), n));
                }
            }
        }
        return out;
    }

    /** 新から旧への表にひっくり返す。 */
    public static List<List<String>> invert(List<List<String>> mp, String options) {
        try {
            return implInvert(mp, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_INVERT, new Object[] {mp, options});
        }
    }

    private static List<List<String>> implInvert(List<List<String>> mp, String options) {
        Opts o = mapOpts(options, "dup", "header");
        List<String> order = new ArrayList<String>();
        Map<String, List<String>> olds = new HashMap<String, List<String>>();
        for (Ent e : loadMap(mp, o.header, "map")) {
            if (strip(e.oldc).isEmpty() || strip(e.newc).isEmpty()) {
                throw HikariKitError.invalid("map:" + e.i, "不正な値です", CodemapErrorCodes.BLANK_CODE_IN_MAP);
            }
            List<String> l = olds.get(e.newc);
            if (l == null) {
                l = new ArrayList<String>();
                olds.put(e.newc, l);
                order.add(e.newc);
            }
            if (!l.contains(e.oldc)) {
                l.add(e.oldc);
                if (l.size() > 1 && o.dup == 0) {
                    throw HikariKitError.invalid("map:" + e.i, "不正な値です", CodemapErrorCodes.CONFLICTING_MAPPING);
                }
            }
        }
        List<List<String>> out = new ArrayList<List<String>>();
        for (String n : order) {
            List<String> l = olds.get(n);
            out.add(row(n, o.dup != 2 ? l.get(0) : l.get(l.size() - 1)));
        }
        return out;
    }

    /** 変換表に無いコード（抜け）を探す。 */
    public static List<String> unmapped(List<String> codes, List<List<String>> mp, String options) {
        try {
            return implUnmapped(codes, mp, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_UNMAPPED, new Object[] {codes, mp, options});
        }
    }

    private static List<String> implUnmapped(List<String> codes, List<List<String>> mp, String options) {
        Opts o = mapOpts(options, "fold", "header");
        if (codes.size() > MAX_LIST) {
            throw HikariKitError.range("範囲の外です", CodemapErrorCodes.LIST_TOO_LONG);
        }
        Set<String> keys = new HashSet<String>();
        for (Ent e : loadMap(mp, o.header, "map")) {
            keys.add(foldKey(e.oldc, o.fold));
        }
        List<String> out = new ArrayList<String>();
        Set<String> seen = new HashSet<String>();
        for (String c : codes) {
            String k = foldKey(c, o.fold);
            if (!keys.contains(k) && !seen.contains(k)) {
                seen.add(k);
                out.add(k);
            }
        }
        return out;
    }

    /** 使われていない旧コードを探す。 */
    public static List<String> unused(List<String> codes, List<List<String>> mp, String options) {
        try {
            return implUnused(codes, mp, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_UNUSED, new Object[] {codes, mp, options});
        }
    }

    private static List<String> implUnused(List<String> codes, List<List<String>> mp, String options) {
        Opts o = mapOpts(options, "fold", "header");
        if (codes.size() > MAX_LIST) {
            throw HikariKitError.range("範囲の外です", CodemapErrorCodes.LIST_TOO_LONG);
        }
        Set<String> used = new HashSet<String>();
        for (String c : codes) {
            used.add(foldKey(c, o.fold));
        }
        List<String> out = new ArrayList<String>();
        Set<String> seen = new HashSet<String>();
        for (Ent e : loadMap(mp, o.header, "map")) {
            String k = foldKey(e.oldc, o.fold);
            if (!used.contains(k) && !seen.contains(k)) {
                seen.add(k);
                out.add(k);
            }
        }
        return out;
    }

    /** 2 つの変換表をつなぐ（旧→中間→新）。 */
    public static List<List<String>> compose(List<List<String>> a, List<List<String>> b, String options) {
        try {
            return implCompose(a, b, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CodemapErrorCodes.LOOK_MAP_COMPOSE, new Object[] {a, b, options});
        }
    }

    private static List<List<String>> implCompose(List<List<String>> a, List<List<String>> b, String options) {
        Opts o = mapOpts(options, "unmatched", "dup", "fold");
        Map<String, List<String>> idx = index(loadMap(b, 0, "b"), o.fold);
        List<List<String>> out = new ArrayList<List<String>>();
        for (Ent e : loadMap(a, 0, "a")) {
            List<String> news = idx.get(foldKey(e.newc, o.fold));
            if (news == null) {
                if (o.unmatched == 0) {
                    continue;
                }
                if (o.unmatched == 1) {
                    out.add(row(e.oldc, e.newc));
                    continue;
                }
                throw HikariKitError.invalid("a:" + e.i, "不正な値です", CodemapErrorCodes.UNMATCHED_MIDDLE);
            }
            if (distinct(news) > 1) {
                if (o.dup == 0) {
                    throw HikariKitError.invalid("a:" + e.i, "不正な値です", CodemapErrorCodes.CONFLICTING_MAPPING);
                }
                out.add(row(e.oldc, o.dup == 1 ? news.get(0) : news.get(news.size() - 1)));
            } else {
                out.add(row(e.oldc, news.get(0)));
            }
        }
        return out;
    }
}
