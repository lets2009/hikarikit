package com.mileagetechno.hikarikit.doitsu;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.nayose.Nayose;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** 2 件の似ている度合いの点数。仕様は 説明書_同一判定モジュール.md。浮動小数点は使わない。 */
public final class Score {
    private Score() {
    }

    static final List<String> KINDS = Arrays.asList("exact", "company", "person", "kana", "address", "phone", "postal",
            "similar");
    private static final String COL = "[1-9][0-9]{0,8}";
    private static final Pattern FIELD = Pattern.compile("(" + COL + "):([a-z]+):([1-9][0-9]{0,3})");
    private static final Pattern BLOCK = Pattern.compile("(" + COL + "):([a-z]+):([1-9][0-9]?)");
    private static final Pattern THRESHOLD = Pattern.compile("[1-9][0-9]{0,2}");
    private static final Pattern MAX_PAIRS = Pattern.compile("[1-9][0-9]{0,7}");

    static final int MAX_FIELDS = 100;
    static final int MAX_BLOCKS = 10;
    static final int MAX_WEIGHT = 1000;
    static final int MAX_BLOCK_LEN = 20;
    static final int MAX_PAIRS_LIMIT = 10000000;
    static final int DEFAULT_THRESHOLD = 80;
    static final int DEFAULT_MAX_PAIRS = 1000000;

    static HikariKitDoitsuException bad(String code, String msg) {
        return new HikariKitDoitsuException(code, msg);
    }

    /** fields・block の 1 項目。 */
    static final class Fld {
        final int col;
        final String kind;
        final int num;

        Fld(int col, String kind, int num) {
            this.col = col;
            this.kind = kind;
            this.num = num;
        }
    }

    static final class Spec {
        final List<Fld> fields = new ArrayList<Fld>();
        final List<Fld> block = new ArrayList<Fld>();
        int threshold = DEFAULT_THRESHOLD;
        int maxPairs = DEFAULT_MAX_PAIRS;
    }

    static Spec parseSpec(String spec, String... allowed) {
        List<String> ok = Arrays.asList(allowed);
        Map<String, String> seen = new HashMap<String, String>();
        for (String part : spec.split(";", -1)) {
            int i = part.indexOf('=');
            if (i < 0) {
                throw bad(DoitsuErrorCodes.SPEC_SYNTAX, "spec は 名前=値 を ; でつなぐ");
            }
            String name = part.substring(0, i);
            if (!ok.contains(name) || seen.containsKey(name)) {
                throw bad(DoitsuErrorCodes.BAD_SPEC_NAME, "spec の名前が不正です: " + name);
            }
            seen.put(name, part.substring(i + 1));
        }
        if (!seen.containsKey("fields")) {
            throw bad(DoitsuErrorCodes.MISSING_FIELDS, "spec に fields がありません");
        }
        Spec s = new Spec();
        for (String x : seen.get("fields").split(",", -1)) {
            Matcher m = FIELD.matcher(x);
            if (!m.matches() || !KINDS.contains(m.group(2)) || Integer.parseInt(m.group(3)) > MAX_WEIGHT) {
                throw bad(DoitsuErrorCodes.BAD_FIELDS, "fields は 列:種類:重み を , でつなぐ");
            }
            s.fields.add(new Fld(Integer.parseInt(m.group(1)), m.group(2), Integer.parseInt(m.group(3))));
        }
        if (s.fields.size() > MAX_FIELDS) {
            throw bad(DoitsuErrorCodes.TOO_MANY_FIELDS, "fields が多すぎます");
        }
        if (seen.containsKey("threshold")) {
            String v = seen.get("threshold");
            if (!THRESHOLD.matcher(v).matches() || Integer.parseInt(v) > 100) {
                throw bad(DoitsuErrorCodes.BAD_THRESHOLD, "threshold は 1〜100");
            }
            s.threshold = Integer.parseInt(v);
        }
        if (seen.containsKey("block")) {
            for (String x : seen.get("block").split(",", -1)) {
                Matcher m = BLOCK.matcher(x);
                if (!m.matches() || !KINDS.contains(m.group(2)) || Integer.parseInt(m.group(3)) > MAX_BLOCK_LEN) {
                    throw bad(DoitsuErrorCodes.BAD_BLOCK, "block は 列:種類:長さ を , でつなぐ");
                }
                s.block.add(new Fld(Integer.parseInt(m.group(1)), m.group(2), Integer.parseInt(m.group(3))));
            }
            if (s.block.size() > MAX_BLOCKS) {
                throw bad(DoitsuErrorCodes.TOO_MANY_BLOCKS, "block が多すぎます");
            }
        }
        if (seen.containsKey("max_pairs")) {
            String v = seen.get("max_pairs");
            if (!MAX_PAIRS.matcher(v).matches() || Integer.parseInt(v) > MAX_PAIRS_LIMIT) {
                throw bad(DoitsuErrorCodes.BAD_MAX_PAIRS, "max_pairs は 1〜10000000");
            }
            s.maxPairs = Integer.parseInt(v);
        }
        return s;
    }

    static String cell(List<String> row, int col) {
        return col <= row.size() ? row.get(col - 1) : "";
    }

    private static String digits(String s) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c >= '０' && c <= '９') {
                c = (char) (c - 0xFEE0);
            }
            if (c >= '0' && c <= '9') {
                sb.append(c);
            }
        }
        return sb.toString();
    }

    /** 種類に応じた正規化。空の文字列は「比べない」。 */
    static String normalize(String kind, String v) {
        if (kind.equals("exact")) {
            return v;
        }
        if (kind.equals("company")) {
            return Nayose.normalizeCompany(v, Nayose.STANDARD, Nayose.CORP_REMOVE);
        }
        if (kind.equals("person")) {
            return Nayose.normalizePerson(v, Nayose.STANDARD);
        }
        if (kind.equals("kana")) {
            return Nayose.normalizeKana(v, Nayose.LOOSE);
        }
        if (kind.equals("address")) {
            return Nayose.normalizeAddress(v, Nayose.STANDARD);
        }
        if (kind.equals("similar")) {
            return Nayose.normalizeText(v, Nayose.STANDARD);
        }
        String d = digits(v);
        if (kind.equals("phone")) {
            int k = 0;
            while (k < v.length() && (v.charAt(k) == ' ' || v.charAt(k) == '　')) {
                k++;
            }
            if (k < v.length() && (v.charAt(k) == '+' || v.charAt(k) == '＋') && d.startsWith("81")) {
                d = "0" + d.substring(2);
            }
            return d;
        }
        return d.length() == 7 ? d : "";
    }

    /** レーベンシュタイン距離（コードポイント単位・O(n·m) の時間・O(min(n, m)) の領域）。 */
    static int lev(int[] a, int[] b) {
        if (a.length < b.length) {
            int[] t = a;
            a = b;
            b = t;
        }
        int[] prev = new int[b.length + 1];
        int[] cur = new int[b.length + 1];
        for (int j = 0; j <= b.length; j++) {
            prev[j] = j;
        }
        for (int i = 1; i <= a.length; i++) {
            cur[0] = i;
            for (int j = 1; j <= b.length; j++) {
                int cost = a[i - 1] == b[j - 1] ? 0 : 1;
                int v = prev[j] + 1;
                if (cur[j - 1] + 1 < v) {
                    v = cur[j - 1] + 1;
                }
                if (prev[j - 1] + cost < v) {
                    v = prev[j - 1] + cost;
                }
                cur[j] = v;
            }
            int[] t = prev;
            prev = cur;
            cur = t;
        }
        return prev[b.length];
    }

    private static int similar(int[] a, int[] b) {
        int n = Math.max(a.length, b.length);
        return 100 * (n - lev(a, b)) / n;
    }

    private static int firstDigit(int[] s) {
        for (int i = 0; i < s.length; i++) {
            if (s[i] >= '0' && s[i] <= '9') {
                return i;
            }
        }
        return s.length;
    }

    /** 正規化ずみの空でない 2 つの値の点（0〜100）。 */
    static int points(String kind, String sa, String sb, int[] a, int[] b) {
        if (kind.equals("exact")) {
            return sa.equals(sb) ? 100 : 0;
        }
        if (kind.equals("phone")) {
            if (sa.equals(sb)) {
                return 100;
            }
            return sa.length() >= 4 && sb.length() >= 4
                    && sa.substring(sa.length() - 4).equals(sb.substring(sb.length() - 4)) ? 30 : 0;
        }
        if (kind.equals("postal")) {
            if (sa.equals(sb)) {
                return 100;
            }
            return sa.substring(0, 3).equals(sb.substring(0, 3)) ? 30 : 0;
        }
        if (kind.equals("address")) {
            if (sa.equals(sb)) {
                return 100;
            }
            int da = firstDigit(a);
            int db = firstDigit(b);
            boolean noA = da == a.length;
            boolean noB = db == b.length;
            int[] ta = Arrays.copyOfRange(a, da, a.length);
            int[] tb = Arrays.copyOfRange(b, db, b.length);
            if ((noA && noB) || Arrays.equals(ta, tb)) {
                return similar(a, b);
            }
            return Arrays.equals(Arrays.copyOfRange(a, 0, da), Arrays.copyOfRange(b, 0, db)) ? 50 : 0;
        }
        return similar(a, b);
    }

    /** 1 件ぶんの正規化ずみの値（fields の順）。 */
    static final class NormRow {
        final String[] s;
        final int[][] cp;

        NormRow(List<String> row, List<Fld> fields) {
            s = new String[fields.size()];
            cp = new int[fields.size()][];
            for (int i = 0; i < s.length; i++) {
                Fld f = fields.get(i);
                s[i] = normalize(f.kind, cell(row, f.col));
                cp[i] = s[i].codePoints().toArray();
            }
        }
    }

    /** 点数（int[0]）と項目ごとの点（比べなかった項目は -1）を返す。 */
    static int score(NormRow a, NormRow b, List<Fld> fields, int[] per) {
        long total = 0;
        long wsum = 0;
        for (int i = 0; i < per.length; i++) {
            if (a.s[i].isEmpty() || b.s[i].isEmpty()) {
                per[i] = -1;
                continue;
            }
            Fld f = fields.get(i);
            int p = points(f.kind, a.s[i], b.s[i], a.cp[i], b.cp[i]);
            per[i] = p;
            total += (long) p * f.num;
            wsum += f.num;
        }
        return wsum == 0 ? 0 : (int) (total / wsum);
    }

    static String detail(List<Integer> columns, List<Integer> points) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < columns.size(); i++) {
            if (i > 0) {
                sb.append(',');
            }
            sb.append(columns.get(i)).append(':').append(points.get(i) == null ? "-" : String.valueOf(points.get(i)));
        }
        return sb.toString();
    }

    static String detail(List<Fld> fields, int[] per) {
        List<Integer> cols = new ArrayList<Integer>();
        List<Integer> pts = new ArrayList<Integer>();
        for (int i = 0; i < per.length; i++) {
            cols.add(fields.get(i).col);
            pts.add(per[i] < 0 ? null : Integer.valueOf(per[i]));
        }
        return detail(cols, pts);
    }

    /** 1 件 {@code a}・{@code b}（文字列の並び）を spec（{@code fields=列:種類:重み,…}）で比べる。spec が不正なら例外。 */
    public static PairScore pair(List<String> a, List<String> b, String spec) {
        try {
            return implPair(a, b, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DoitsuErrorCodes.LOOK_SCORE_PAIR, new Object[] {a, b, spec});
        }
    }

    private static PairScore implPair(List<String> a, List<String> b, String spec) {
        Spec sp = parseSpec(spec, "fields");
        int[] per = new int[sp.fields.size()];
        int s = score(new NormRow(a, sp.fields), new NormRow(b, sp.fields), sp.fields, per);
        List<Integer> cols = new ArrayList<Integer>();
        List<Integer> pts = new ArrayList<Integer>();
        for (int i = 0; i < per.length; i++) {
            cols.add(sp.fields.get(i).col);
            pts.add(per[i] < 0 ? null : Integer.valueOf(per[i]));
        }
        return new PairScore(s, cols, pts);
    }
}
