package com.mileagetechno.hikarikit.tree;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.bizcore.Scaled.ck;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.needRows;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.rescale;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 親子の表（診断・循環・根・子・子孫・祖先・パス・深さ・葉・最小共通祖先・深さ優先の番号づけ・下から積み上げ）。
 * 表は {@code 子|親|…}（親が空なら根。3 列目は path なら表示名・rollup なら値）。
 * 仕様は docs/hierarchy.md・docs/hierarchy-design.md。再帰は使わない（深い階層でも落ちない）。
 */
public final class Tree {
    private Tree() {
    }

    /** dfs_order の番号の長さの合計の上限（深い木で番号が 2 乗に増えるのを防ぐ）。 */
    private static final int OUTLINE_CHARS = 10000000;

    /** 文字列をコードポイント順に比べる（Python の str の比べと同じ）。 */
    private static final Comparator<String> CP = new Comparator<String>() {
        @Override
        public int compare(String a, String b) {
            int i = 0;
            int j = 0;
            while (i < a.length() && j < b.length()) {
                int x = a.codePointAt(i);
                int y = b.codePointAt(j);
                if (x != y) {
                    return x < y ? -1 : 1;
                }
                i += Character.charCount(x);
                j += Character.charCount(y);
            }
            if (i < a.length()) {
                return 1;
            }
            return j < b.length() ? -1 : 0;
        }
    };

    /** 深さ優先の 1 件（id・深さ（根が 1）・番号 '1.2.3' か null）。 */
    private static final class Node {
        final String id;
        final int dep;
        final String num;

        Node(String id, int dep, String num) {
            this.id = id;
            this.dep = dep;
            this.num = num;
        }
    }

    /** 深さ優先（先に親）で返す。nums=false なら番号は作らない。 */
    private static List<Node> preorder(Load t, int sort, boolean nums) {
        List<String> roots = t.roots;
        Map<String, List<String>> kids = t.kids;
        if (sort != 0) {
            roots = new ArrayList<String>(t.roots);
            Collections.sort(roots, CP);
            kids = new HashMap<String, List<String>>();
            for (Map.Entry<String, List<String>> e : t.kids.entrySet()) {
                List<String> v = new ArrayList<String>(e.getValue());
                Collections.sort(v, CP);
                kids.put(e.getKey(), v);
            }
        }
        List<Node> out = new ArrayList<Node>();
        List<Node> stack = new ArrayList<Node>();
        long used = 0;
        for (int i = roots.size() - 1; i >= 0; i--) {
            stack.add(new Node(roots.get(i), 1, nums ? String.valueOf(i + 1) : null));
        }
        while (!stack.isEmpty()) {
            Node n = stack.remove(stack.size() - 1);
            out.add(n);
            List<String> ch = kids.get(n.id);
            for (int i = ch.size() - 1; i >= 0; i--) {
                String nn = null;
                if (nums) {
                    nn = n.num + "." + (i + 1);
                    used += nn.length();
                    if (used > OUTLINE_CHARS) {
                        throw HikariKitError.range("番号が長すぎます", TreeErrorCodes.OUTLINE_TOO_LONG);
                    }
                }
                stack.add(new Node(ch.get(i), n.dep + 1, nn));
            }
        }
        return out;
    }

    private static void need(Load t, String k) {
        if (!t.row.containsKey(k)) {
            throw HikariKitError.invalidMsg("表に無い id です", TreeErrorCodes.UNKNOWN_ID);
        }
    }

    private static Load tree(List<List<String>> table) {
        return Load.load(needRows(table));
    }

    /** k の子孫（k を含まない）を深さ優先で。 */
    private static List<String> descend(Load t, String k) {
        List<String> out = new ArrayList<String>();
        List<String> stack = new ArrayList<String>();
        List<String> first = t.kids.get(k);
        for (int i = first.size() - 1; i >= 0; i--) {
            stack.add(first.get(i));
        }
        while (!stack.isEmpty()) {
            String u = stack.remove(stack.size() - 1);
            out.add(u);
            List<String> ch = t.kids.get(u);
            for (int i = ch.size() - 1; i >= 0; i--) {
                stack.add(ch.get(i));
            }
        }
        return out;
    }

    /** 親・祖父…の順の祖先。 */
    private static List<String> up(Load t, String k) {
        List<String> out = new ArrayList<String>();
        String p = t.par.get(k);
        while (p != null) {
            out.add(p);
            p = t.par.get(p);
        }
        return out;
    }

    private static int need01(int v) {
        if (v < 0 || v > 1) {
            throw HikariKitError.invalidMsg("0 か 1 です", ComErrorCodes.BAD_ENUM);
        }
        return v;
    }

    /** 診断。重複（DUPLICATE）・親が表に無い行（ORPHAN）・循環（CYCLE）を {@code [種類, id, 補足]} の表で返す。 */
    public static List<List<String>> check(List<List<String>> table) {
        try {
            return implCheck(table);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_CHECK, new Object[] {table});
        }
    }

    private static List<List<String>> implCheck(List<List<String>> table) {
        Load t = Load.load(needRows(table), true);
        List<List<String>> out = new ArrayList<List<String>>();
        for (String k : t.ids) {
            if (t.dups.containsKey(k)) {
                out.add(row3("DUPLICATE", k, String.valueOf(t.dups.get(k))));
            }
        }
        for (String k : t.orphans) {
            out.add(row3("ORPHAN", k, t.rawpar.get(k)));
        }
        for (String k : t.ids) {
            if (t.cyc.contains(k)) {
                out.add(row3("CYCLE", k, ""));
            }
        }
        return out;
    }

    private static List<String> row3(String a, String b, String c) {
        List<String> r = new ArrayList<String>();
        r.add(a);
        r.add(b);
        r.add(c);
        return r;
    }

    /** 循環があるか。 */
    public static boolean hasCycle(List<List<String>> table) {
        try {
            return implHasCycle(table);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_HAS_CYCLE, new Object[] {table});
        }
    }

    private static boolean implHasCycle(List<List<String>> table) {
        return !Load.load(needRows(table), true).cyc.isEmpty();
    }

    /** 循環に含まれる id（表の順）。 */
    public static List<String> cycleMembers(List<List<String>> table) {
        try {
            return implCycleMembers(table);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_CYCLE_MEMBERS, new Object[] {table});
        }
    }

    private static List<String> implCycleMembers(List<List<String>> table) {
        Load t = Load.load(needRows(table), true);
        List<String> out = new ArrayList<String>();
        for (String k : t.ids) {
            if (t.cyc.contains(k)) {
                out.add(k);
            }
        }
        return out;
    }

    /** 根（表の順）。 */
    public static List<String> roots(List<List<String>> table) {
        try {
            return implRoots(table);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_ROOTS, new Object[] {table});
        }
    }

    private static List<String> implRoots(List<List<String>> table) {
        return new ArrayList<String>(tree(table).roots);
    }

    /** 親が表に無い行（表の順）。 */
    public static List<String> orphans(List<List<String>> table) {
        try {
            return implOrphans(table);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_ORPHANS, new Object[] {table});
        }
    }

    private static List<String> implOrphans(List<List<String>> table) {
        return new ArrayList<String>(tree(table).orphans);
    }

    /** 子（表の順）。 */
    public static List<String> children(List<List<String>> table, String id) {
        try {
            return implChildren(table, id);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_CHILDREN, new Object[] {table, id});
        }
    }

    private static List<String> implChildren(List<List<String>> table, String id) {
        Load t = tree(table);
        need(t, id);
        return new ArrayList<String>(t.kids.get(id));
    }

    /** 子孫（深さ優先）。includeSelf なら先頭に自分を含める。 */
    public static List<String> descendants(List<List<String>> table, String id, boolean includeSelf) {
        try {
            return implDescendants(table, id, includeSelf);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_DESCENDANTS, new Object[] {table, id, includeSelf});
        }
    }

    private static List<String> implDescendants(List<List<String>> table, String id, boolean includeSelf) {
        Load t = tree(table);
        need(t, id);
        List<String> out = new ArrayList<String>();
        if (includeSelf) {
            out.add(id);
        }
        out.addAll(descend(t, id));
        return out;
    }

    /** 祖先（親から根の順）。 */
    public static List<String> ancestors(List<List<String>> table, String id) {
        try {
            return implAncestors(table, id);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_ANCESTORS, new Object[] {table, id});
        }
    }

    private static List<String> implAncestors(List<List<String>> table, String id) {
        Load t = tree(table);
        need(t, id);
        return up(t, id);
    }

    /** 根から id までの表示名（3 列目。空なら id）を sep でつないだ文字列。 */
    public static String path(List<List<String>> table, String id, String sep) {
        try {
            return implPath(table, id, sep);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_PATH, new Object[] {table, id, sep});
        }
    }

    private static String implPath(List<List<String>> table, String id, String sep) {
        Load t = tree(table);
        need(t, id);
        List<String> chain = new ArrayList<String>();
        chain.add(id);
        chain.addAll(up(t, id));
        Collections.reverse(chain);
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < chain.size(); i++) {
            if (i > 0) {
                sb.append(sep);
            }
            List<String> r = t.row.get(chain.get(i));
            sb.append(r.size() >= 3 && !r.get(2).isEmpty() ? r.get(2) : chain.get(i));
        }
        return sb.toString();
    }

    /** 深さ（根が base。base は 0 か 1）。 */
    public static int depth(List<List<String>> table, String id, int base) {
        try {
            return implDepth(table, id, base);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_DEPTH, new Object[] {table, id, base});
        }
    }

    private static int implDepth(List<List<String>> table, String id, int base) {
        Load t = tree(table);
        int b = need01(base);
        need(t, id);
        return up(t, id).size() + b;
    }

    /** 葉か。 */
    public static boolean isLeaf(List<List<String>> table, String id) {
        try {
            return implIsLeaf(table, id);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_IS_LEAF, new Object[] {table, id});
        }
    }

    private static boolean implIsLeaf(List<List<String>> table, String id) {
        Load t = tree(table);
        need(t, id);
        return t.kids.get(id).isEmpty();
    }

    /** 葉（深さ優先の順）。 */
    public static List<String> leaves(List<List<String>> table) {
        try {
            return implLeaves(table);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_LEAVES, new Object[] {table});
        }
    }

    private static List<String> implLeaves(List<List<String>> table) {
        Load t = tree(table);
        List<String> out = new ArrayList<String>();
        for (Node n : preorder(t, 0, false)) {
            if (t.kids.get(n.id).isEmpty()) {
                out.add(n.id);
            }
        }
        return out;
    }

    /** 部分木の大きさ（自分を含む）。 */
    public static int subtreeSize(List<List<String>> table, String id) {
        try {
            return implSubtreeSize(table, id);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_SUBTREE_SIZE, new Object[] {table, id});
        }
    }

    private static int implSubtreeSize(List<List<String>> table, String id) {
        Load t = tree(table);
        need(t, id);
        return 1 + descend(t, id).size();
    }

    /** id が ancestor の子孫か（自分自身は false）。 */
    public static boolean isDescendant(List<List<String>> table, String id, String ancestor) {
        try {
            return implIsDescendant(table, id, ancestor);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_IS_DESCENDANT, new Object[] {table, id, ancestor});
        }
    }

    private static boolean implIsDescendant(List<List<String>> table, String id, String ancestor) {
        Load t = tree(table);
        need(t, id);
        need(t, ancestor);
        return up(t, id).contains(ancestor);
    }

    /** 最小共通祖先（自分自身も含む）。無ければ null。 */
    public static String lowestCommonAncestor(List<List<String>> table, String a, String b) {
        try {
            return implLowestCommonAncestor(table, a, b);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_LOWEST_COMMON_ANCESTOR, new Object[] {table, a, b});
        }
    }

    private static String implLowestCommonAncestor(List<List<String>> table, String a, String b) {
        Load t = tree(table);
        need(t, a);
        need(t, b);
        Set<String> sa = new HashSet<String>();
        sa.add(a);
        sa.addAll(up(t, a));
        List<String> chain = new ArrayList<String>();
        chain.add(b);
        chain.addAll(up(t, b));
        for (String k : chain) {
            if (sa.contains(k)) {
                return k;
            }
        }
        return null;
    }

    /** id の親を newParent に付け替えると循環になるか（newParent が空なら根にするので false）。 */
    public static boolean wouldCycle(List<List<String>> table, String id, String newParent) {
        try {
            return implWouldCycle(table, id, newParent);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_WOULD_CYCLE, new Object[] {table, id, newParent});
        }
    }

    private static boolean implWouldCycle(List<List<String>> table, String id, String newParent) {
        Load t = tree(table);
        need(t, id);
        if (newParent.isEmpty()) {
            return false;
        }
        need(t, newParent);
        return newParent.equals(id) || up(t, newParent).contains(id);
    }

    /** 深さ優先の番号づけ {@code [番号, id, 深さ]}。sort が 1 なら兄弟を id のコードポイント順に並べる。 */
    public static List<List<String>> dfsOrder(List<List<String>> table, int sort) {
        try {
            return implDfsOrder(table, sort);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_DFS_ORDER, new Object[] {table, sort});
        }
    }

    private static List<List<String>> implDfsOrder(List<List<String>> table, int sort) {
        Load t = tree(table);
        int s = need01(sort);
        List<List<String>> out = new ArrayList<List<String>>();
        for (Node n : preorder(t, s, true)) {
            out.add(row3(n.num, n.id, String.valueOf(n.dep)));
        }
        return out;
    }

    /** 下から積み上げ。agg は 0 合計・1 件数・2 最大・3 最小。結果は {@code [id, 自分の値, 集計]}（深さ優先の順）。 */
    public static List<List<String>> rollup(List<List<String>> table, int agg) {
        try {
            return implRollup(table, agg);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_ROLLUP, new Object[] {table, agg});
        }
    }

    private static List<List<String>> implRollup(List<List<String>> table, int agg) {
        List<List<String>> rows = needRows(table);
        if (agg < 0 || agg > 3) {
            throw HikariKitError.invalidMsg("集計は 0〜3 です", ComErrorCodes.BAD_ENUM);
        }
        Load t = Load.load(rows);
        List<String> pk = new ArrayList<String>();
        List<Dec> pd = new ArrayList<Dec>();
        for (String k : t.ids) {
            List<String> r = t.row.get(k);
            if (r.size() >= 3 && !r.get(2).isEmpty()) {
                pk.add(k);
                pd.add(parseDec(r.get(2)));
            }
        }
        int s = 0;
        for (Dec d : pd) {
            s = Math.max(s, d.sc);
        }
        Map<String, BigInteger> vals = new HashMap<String, BigInteger>();
        for (int i = 0; i < pk.size(); i++) {
            vals.put(pk.get(i), rescale(pd.get(i).m, pd.get(i).sc, s));
        }
        List<Node> order = preorder(t, 0, false);
        Map<String, Integer> cnt = new HashMap<String, Integer>();
        Map<String, BigInteger> tot = new HashMap<String, BigInteger>();
        Map<String, BigInteger> mx = new HashMap<String, BigInteger>();
        Map<String, BigInteger> mn = new HashMap<String, BigInteger>();
        for (String k : t.ids) {
            BigInteger v = vals.get(k);
            cnt.put(k, v != null ? 1 : 0);
            tot.put(k, v != null ? v : BigInteger.ZERO);
            mx.put(k, v);
            mn.put(k, v);
        }
        for (int i = order.size() - 1; i >= 0; i--) {
            String k = order.get(i).id;
            String p = t.par.get(k);
            if (p == null) {
                continue;
            }
            cnt.put(p, cnt.get(p) + cnt.get(k));
            tot.put(p, tot.get(p).add(tot.get(k)));
            BigInteger mxk = mx.get(k);
            if (mxk != null && (mx.get(p) == null || mxk.compareTo(mx.get(p)) > 0)) {
                mx.put(p, mxk);
            }
            BigInteger mnk = mn.get(k);
            if (mnk != null && (mn.get(p) == null || mnk.compareTo(mn.get(p)) < 0)) {
                mn.put(p, mnk);
            }
        }
        List<List<String>> out = new ArrayList<List<String>>();
        for (Node n : order) {
            String k = n.id;
            String own = vals.containsKey(k) ? fmtDec(vals.get(k), s) : "";
            String tv;
            if (agg == 0) {
                tv = fmtDec(ck(tot.get(k)), s);
            } else if (agg == 1) {
                tv = String.valueOf(cnt.get(k));
            } else if (agg == 2) {
                tv = mx.get(k) != null ? fmtDec(mx.get(k), s) : "";
            } else {
                tv = mn.get(k) != null ? fmtDec(mn.get(k), s) : "";
            }
            out.add(row3(k, own, tv));
        }
        return out;
    }
}
