package com.mileagetechno.hikarikit.tsugo;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.nayose.Nayose;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** 2 つの表の突合。仕様は 説明書_突合モジュール.md。浮動小数点は使わない。 */
public final class Match {
    private Match() {
    }

    private static final List<String> KINDS = Arrays.asList("text", "amount", "date", "number");
    private static final List<String> STATUSES = Arrays.asList("MATCH", "DIFF", "LEFT", "RIGHT", "BAD");
    private static final Pattern COLS = Pattern.compile("([1-9][0-9]{0,8}):([1-9][0-9]{0,8})");
    private static final Pattern TOL = Pattern.compile("0|[1-9][0-9]{0,17}");
    private static final Pattern NORM = Pattern.compile("0|[1-9][0-9]{0,2}");
    private static final Pattern INT = Pattern.compile("-?[0-9]{1,18}");
    private static final Pattern DATE = Pattern.compile("([0-9]{4})-([0-9]{2})-([0-9]{2})");

    private static HikariKitTsugoException bad(String code, String msg) {
        return new HikariKitTsugoException(code, msg);
    }

    private static final class Cmp {
        final int left;
        final int right;
        final String kind;
        final long tol;

        Cmp(int left, int right, String kind, long tol) {
            this.left = left;
            this.right = right;
            this.kind = kind;
            this.tol = tol;
        }
    }

    private static final class Spec {
        final List<int[]> keys = new ArrayList<int[]>();
        final List<Cmp> cmps = new ArrayList<Cmp>();
        int norm;
        boolean best;
    }

    private static Spec parseSpec(String spec) {
        Map<String, String> seen = new HashMap<String, String>();
        for (String part : spec.split(";", -1)) {
            int i = part.indexOf('=');
            if (i < 0) {
                throw bad(TsugoErrorCodes.SPEC_SYNTAX, "spec は 名前=値 を ; でつなぐ");
            }
            String name = part.substring(0, i);
            if (!(name.equals("key") || name.equals("cmp") || name.equals("norm") || name.equals("match"))
                    || seen.containsKey(name)) {
                throw bad(TsugoErrorCodes.BAD_SPEC_NAME, "spec の名前が不正です: " + name);
            }
            seen.put(name, part.substring(i + 1));
        }
        if (!seen.containsKey("key")) {
            throw bad(TsugoErrorCodes.MISSING_KEY, "spec に key がありません");
        }
        Spec s = new Spec();
        for (String x : seen.get("key").split(",", -1)) {
            Matcher m = COLS.matcher(x);
            if (!m.matches()) {
                throw bad(TsugoErrorCodes.BAD_KEY, "key の列の組が不正です");
            }
            s.keys.add(new int[] {Integer.parseInt(m.group(1)), Integer.parseInt(m.group(2))});
        }
        if (seen.containsKey("cmp")) {
            for (String x : seen.get("cmp").split(",", -1)) {
                String[] f = x.split(":", -1);
                if (f.length != 4 || !KINDS.contains(f[2]) || !TOL.matcher(f[3]).matches()) {
                    throw bad(TsugoErrorCodes.BAD_CMP, "cmp の項目が不正です");
                }
                Matcher m = COLS.matcher(f[0] + ":" + f[1]);
                if (!m.matches()) {
                    throw bad(TsugoErrorCodes.BAD_CMP, "cmp の列の組が不正です");
                }
                long tol = Long.parseLong(f[3]);
                if ((f[2].equals("text") || f[2].equals("number")) && tol != 0) {
                    throw bad(TsugoErrorCodes.BAD_CMP, "text・number の許容は 0");
                }
                s.cmps.add(new Cmp(Integer.parseInt(m.group(1)), Integer.parseInt(m.group(2)), f[2], tol));
            }
        }
        if (seen.containsKey("norm")) {
            String v = seen.get("norm");
            if (!NORM.matcher(v).matches() || Integer.parseInt(v) > 255) {
                throw bad(TsugoErrorCodes.BAD_NORM, "norm は 0〜255");
            }
            s.norm = Integer.parseInt(v);
        }
        String match = seen.containsKey("match") ? seen.get("match") : "order";
        if (!(match.equals("order") || match.equals("best"))) {
            throw bad(TsugoErrorCodes.BAD_MATCH_MODE, "match は order か best");
        }
        s.best = match.equals("best");
        return s;
    }

    /** 整数に読めればその値、読めなければ null。 */
    private static Long readInt(String s) {
        return INT.matcher(s).matches() ? Long.valueOf(Long.parseLong(s)) : null;
    }

    /** 暦の日付 → 通し日数（整数だけ。グレゴリオ暦）。 */
    private static long daysFromCivil(long y, int m, int d) {
        if (m <= 2) {
            y -= 1;
        }
        long era = Math.floorDiv(y, 400L);
        long yoe = y - era * 400;
        long doy = (153L * (m > 2 ? m - 3 : m + 9) + 2) / 5 + d - 1;
        long doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
        return era * 146097 + doe - 719468;
    }

    /** YYYY-MM-DD（暦として正しいもの。年は 0001〜9999）→ 通し日数。読めなければ null。 */
    private static Long readDate(String s) {
        Matcher m = DATE.matcher(s);
        if (!m.matches()) {
            return null;
        }
        int y = Integer.parseInt(m.group(1));
        int mo = Integer.parseInt(m.group(2));
        int d = Integer.parseInt(m.group(3));
        if (y < 1 || mo < 1 || mo > 12) {
            return null;
        }
        boolean leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
        int[] dim = {31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31};
        if (d < 1 || d > dim[mo - 1]) {
            return null;
        }
        return Long.valueOf(daysFromCivil(y, mo, d));
    }

    private static String cell(List<String> row, int c) {
        return c <= row.size() ? row.get(c - 1) : "";
    }

    private static String nz(String s, int norm) {
        return norm != 0 ? Nayose.normalizeText(s, norm) : s;
    }

    private static List<String> keyOf(List<String> row, Spec sp, int side) {
        List<String> v = new ArrayList<String>();
        for (int[] k : sp.keys) {
            String c = nz(cell(row, k[side]), sp.norm);
            if (c.isEmpty()) {
                return null;
            }
            v.add(c);
        }
        return v;
    }

    /** 組 1 つの評価結果。 */
    private static final class Eval {
        final String status;
        final List<Integer> cols;
        final int cost;
        final int left;
        final int right;

        Eval(String status, List<Integer> cols, int cost, int left, int right) {
            this.status = status;
            this.cols = cols;
            this.cost = cost;
            this.left = left;
            this.right = right;
        }
    }

    private static Eval evaluate(List<String> lrow, List<String> rrow, Spec sp, int li, int ri) {
        List<Integer> bad = new ArrayList<Integer>();
        List<Integer> diff = new ArrayList<Integer>();
        int n = 0;
        for (Cmp c : sp.cmps) {
            n++;
            String a = cell(lrow, c.left);
            String b = cell(rrow, c.right);
            if (c.kind.equals("text")) {
                if (!nz(a, sp.norm).equals(nz(b, sp.norm))) {
                    diff.add(n);
                }
                continue;
            }
            Long x;
            Long y;
            if (c.kind.equals("date")) {
                x = readDate(a);
                y = readDate(b);
            } else {
                x = readInt(a);
                y = readInt(b);
            }
            if (x == null || y == null) {
                bad.add(n);
            } else if (Math.abs(x.longValue() - y.longValue()) > c.tol) {
                diff.add(n);
            }
        }
        if (!bad.isEmpty()) {
            return new Eval("BAD", bad, bad.size() + diff.size(), li, ri);
        }
        if (!diff.isEmpty()) {
            return new Eval("DIFF", diff, diff.size(), li, ri);
        }
        return new Eval("MATCH", new ArrayList<Integer>(), 0, li, ri);
    }

    private static String join(List<Integer> cols) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < cols.size(); i++) {
            if (i > 0) {
                sb.append(',');
            }
            sb.append(cols.get(i));
        }
        return sb.toString();
    }

    /**
     * left・right（文字列の表）を spec に従って突き合わせる。
     *
     * @throws HikariKitTsugoException spec が不正、列の番号が表の幅を超えるとき
     */
    public static List<MatchRow> reconcile(List<List<String>> left, List<List<String>> right, String spec) {
        try {
            return implReconcile(left, right, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TsugoErrorCodes.LOOK_MATCH_RECONCILE, new Object[] {left, right, spec});
        }
    }

    private static List<MatchRow> implReconcile(List<List<String>> left, List<List<String>> right, String spec) {
        Spec sp = parseSpec(spec);
        List<List<List<String>>> tables = Arrays.asList(left, right);
        for (int side = 0; side < 2; side++) {
            List<List<String>> tbl = tables.get(side);
            if (tbl.isEmpty()) {
                continue;
            }
            int width = 0;
            for (List<String> r : tbl) {
                width = Math.max(width, r.size());
            }
            for (int[] k : sp.keys) {
                if (k[side] > width) {
                    throw bad(TsugoErrorCodes.COLUMN_BEYOND_WIDTH, "列の番号が表の幅を超えています");
                }
            }
            for (Cmp c : sp.cmps) {
                if ((side == 0 ? c.left : c.right) > width) {
                    throw bad(TsugoErrorCodes.COLUMN_BEYOND_WIDTH, "列の番号が表の幅を超えています");
                }
            }
        }
        List<List<String>> lkeys = new ArrayList<List<String>>();
        List<List<String>> rkeys = new ArrayList<List<String>>();
        Map<List<String>, List<Integer>> lby = new HashMap<List<String>, List<Integer>>();
        Map<List<String>, List<Integer>> rby = new HashMap<List<String>, List<Integer>>();
        for (int i = 0; i < left.size(); i++) {
            List<String> k = keyOf(left.get(i), sp, 0);
            lkeys.add(k);
            if (k != null) {
                if (!lby.containsKey(k)) {
                    lby.put(k, new ArrayList<Integer>());
                }
                lby.get(k).add(i + 1);
            }
        }
        for (int j = 0; j < right.size(); j++) {
            List<String> k = keyOf(right.get(j), sp, 1);
            rkeys.add(k);
            if (k != null) {
                if (!rby.containsKey(k)) {
                    rby.put(k, new ArrayList<Integer>());
                }
                rby.get(k).add(j + 1);
            }
        }
        Map<Integer, Eval> pairs = new HashMap<Integer, Eval>();
        Set<Integer> usedRight = new HashSet<Integer>();
        for (Map.Entry<List<String>, List<Integer>> e : lby.entrySet()) {
            List<Integer> ls = e.getValue();
            List<Integer> rs = rby.get(e.getKey());
            if (rs == null) {
                continue;
            }
            List<Eval> chosen = new ArrayList<Eval>();
            if (!sp.best) {
                for (int t = 0; t < Math.min(ls.size(), rs.size()); t++) {
                    int l = ls.get(t);
                    int r = rs.get(t);
                    chosen.add(evaluate(left.get(l - 1), right.get(r - 1), sp, l, r));
                }
            } else {
                List<Eval> all = new ArrayList<Eval>();
                for (int l : ls) {
                    for (int r : rs) {
                        all.add(evaluate(left.get(l - 1), right.get(r - 1), sp, l, r));
                    }
                }
                Collections.sort(all, new Comparator<Eval>() {
                    @Override
                    public int compare(Eval a, Eval b) {
                        if (a.cost != b.cost) {
                            return a.cost < b.cost ? -1 : 1;
                        }
                        if (a.left != b.left) {
                            return a.left < b.left ? -1 : 1;
                        }
                        return a.right < b.right ? -1 : (a.right > b.right ? 1 : 0);
                    }
                });
                Set<Integer> ul = new HashSet<Integer>();
                Set<Integer> ur = new HashSet<Integer>();
                for (Eval ev : all) {
                    if (!ul.contains(ev.left) && !ur.contains(ev.right)) {
                        ul.add(ev.left);
                        ur.add(ev.right);
                        chosen.add(ev);
                    }
                }
            }
            for (Eval ev : chosen) {
                pairs.put(ev.left, ev);
                usedRight.add(ev.right);
            }
        }
        List<MatchRow> out = new ArrayList<MatchRow>();
        for (int i = 1; i <= left.size(); i++) {
            if (lkeys.get(i - 1) == null) {
                out.add(new MatchRow("BAD", i, 0, ""));
            } else if (pairs.containsKey(i)) {
                Eval ev = pairs.get(i);
                out.add(new MatchRow(ev.status, i, ev.right, join(ev.cols)));
            } else {
                out.add(new MatchRow("LEFT", i, 0, ""));
            }
        }
        for (int j = 1; j <= right.size(); j++) {
            if (rkeys.get(j - 1) == null) {
                out.add(new MatchRow("BAD", 0, j, ""));
            } else if (!usedRight.contains(j)) {
                out.add(new MatchRow("RIGHT", 0, j, ""));
            }
        }
        return out;
    }

    /**
     * 結果を数えて {@code MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数} にする。
     *
     * @throws HikariKitTsugoException 知らない状態があるとき
     */
    public static String summary(List<MatchRow> result) {
        try {
            return implSummary(result);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TsugoErrorCodes.LOOK_MATCH_SUMMARY, new Object[] {result});
        }
    }

    private static String implSummary(List<MatchRow> result) {
        int[] counts = new int[STATUSES.size()];
        for (MatchRow r : result) {
            int i = STATUSES.indexOf(r.getStatus());
            if (i < 0) {
                throw bad(TsugoErrorCodes.BAD_STATUS, "状態が不正です");
            }
            counts[i]++;
        }
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < counts.length; i++) {
            if (i > 0) {
                sb.append('|');
            }
            sb.append(STATUSES.get(i)).append(' ').append(counts[i]);
        }
        return sb.toString();
    }
}
