package com.mileagetechno.hikarikit.tree;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 親子の表の読み込み（tree と hiercode が使う内部の部品）。再帰を使わない。
 * 表は {@code 子|親|…}（親が空なら根）。
 */
public final class Load {
    /** 出てきた順の id（重複は最初の行だけ）。 */
    public final List<String> ids = new ArrayList<String>();
    /** id → 最初の行。 */
    public final Map<String, List<String>> row = new HashMap<String, List<String>>();
    /** id → 出てきた回数（2 以上）。 */
    public final Map<String, Integer> dups = new HashMap<String, Integer>();
    /** id → 表に書かれた親（そのまま）。 */
    public final Map<String, String> rawpar = new HashMap<String, String>();
    /** id → 親（根・親が表に無い行は null）。 */
    public final Map<String, String> par = new HashMap<String, String>();
    /** 親が表に無い行（根として扱う）。 */
    public final List<String> orphans = new ArrayList<String>();
    /** 循環に含まれる id。 */
    public Set<String> cyc;
    /** id → 子（表の順）。 */
    public final Map<String, List<String>> kids = new HashMap<String, List<String>>();
    /** 根（表の順）。 */
    public final List<String> roots = new ArrayList<String>();

    private Load() {
    }

    /** tolerant でない読み込み（重複・循環があれば INVALID）。 */
    public static Load load(List<List<String>> rows) {
        return load(rows, false);
    }

    /**
     * 親子の表 {@code 子|親|…} を読む。tolerant なら重複・循環があっても読む（診断用）。
     * 重複した id は最初の行を採る。親が表に無い行（親なし扱い）は orphans に入れ、根として扱う。
     * tolerant でなくて重複・循環があれば INVALID。
     */
    public static Load load(List<List<String>> rows, boolean tolerant) {
        Load t = new Load();
        for (List<String> r : rows) {
            if (r.size() < 2 || r.get(0).isEmpty()) {
                throw HikariKitError.invalidMsg("行の形が不正です（子|親|…）", TreeErrorCodes.BAD_ROW);
            }
        }
        for (List<String> r : rows) {
            String k = r.get(0);
            if (t.row.containsKey(k)) {
                Integer c = t.dups.get(k);
                t.dups.put(k, (c == null ? 1 : c.intValue()) + 1);
                continue;
            }
            t.row.put(k, r);
            t.ids.add(k);
            t.rawpar.put(k, r.get(1));
        }
        for (String k : t.ids) {
            String p = t.rawpar.get(k);
            if (p.isEmpty()) {
                t.par.put(k, null);
            } else if (t.row.containsKey(p)) {
                t.par.put(k, p);
            } else {
                t.par.put(k, null);
                t.orphans.add(k);
            }
        }
        t.cyc = cycleSet(t.ids, t.par);
        if (!tolerant && (!t.dups.isEmpty() || !t.cyc.isEmpty())) {
            throw HikariKitError.invalidMsg("id の重複か循環があります", TreeErrorCodes.DUP_OR_CYCLE);
        }
        for (String k : t.ids) {
            t.kids.put(k, new ArrayList<String>());
        }
        for (String k : t.ids) {
            String p = t.par.get(k);
            if (p == null) {
                t.roots.add(k);
            } else {
                t.kids.get(p).add(k);
            }
        }
        return t;
    }

    /** 親をたどる辺でできる循環に含まれる id の集合。 */
    public static Set<String> cycleSet(List<String> ids, Map<String, String> par) {
        Map<String, Integer> state = new HashMap<String, Integer>();
        Set<String> cyc = new HashSet<String>();
        for (String s : ids) {
            if (state.containsKey(s)) {
                continue;
            }
            List<String> path = new ArrayList<String>();
            String u = s;
            while (u != null && !state.containsKey(u)) {
                state.put(u, 1);
                path.add(u);
                u = par.get(u);
            }
            if (u != null && state.get(u).intValue() == 1) {
                int j = path.indexOf(u);
                cyc.addAll(path.subList(j, path.size()));
            }
            for (String v : path) {
                state.put(v, 2);
            }
        }
        return cyc;
    }
}
