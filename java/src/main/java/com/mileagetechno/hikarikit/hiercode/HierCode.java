package com.mileagetechno.hikarikit.hiercode;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.bizcore.Scaled.needList;
import static com.mileagetechno.hikarikit.bizcore.Scaled.needRows;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Spec;
import com.mileagetechno.hikarikit.tree.Load;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 階層コード（hiercode.code.*）。コードの定義は spec（widths・sep・pad・chars）。
 * widths は段ごとの桁数（{@code 2,2,3}。段は 8 まで・1 段 1〜6 桁・合計 24 まで）、sep は段の区切り（空・{@code - . / _ :}）、
 * pad が 1 なら全段を 0 で埋めた固定長、chars は digit か alnum（0-9 と大文字 A-Z）。段の番号は 1 以上（0 の段は無い）。
 * 木の読み込みには tree の部品を使う。再帰は使わない。
 */
public final class HierCode {
    private HierCode() {
    }

    private static final List<String> SEPS = Arrays.asList("", "-", ".", "/", "_", ":");
    private static final List<String> HC_KNOWN = Arrays.asList("widths", "sep", "pad", "chars");
    private static final List<String> HC_REQUIRED = Arrays.asList("widths");
    private static final int LEVEL_MAX = 8;
    private static final int WIDTH_MAX = 6;
    private static final int TOTAL_MAX = 24;
    private static final String ALNUM = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ";

    private static final class Cfg {
        int[] w;
        String sep;
        int pad;
        boolean alnum;
        int k;
    }

    /** Python の {@code str.split(sep)} と同じ（末尾の空も残す）。 */
    private static List<String> split(String s, String sep) {
        List<String> out = new ArrayList<String>();
        int st = 0;
        while (true) {
            int i = s.indexOf(sep, st);
            if (i < 0) {
                out.add(s.substring(st));
                return out;
            }
            out.add(s.substring(st, i));
            st = i + sep.length();
        }
    }

    private static Cfg cfg(String spec) {
        Map<String, String> sp = Spec.parse(spec, HC_KNOWN, HC_REQUIRED);
        Cfg c = new Cfg();
        List<String> ws = split(sp.get("widths"), ",");
        for (String w : ws) {
            if (!(w.length() == 1 && w.charAt(0) >= '0' && w.charAt(0) <= '9')) {
                throw HikariKitError.invalid("widths", "widths の書き方が不正です", HiercodeErrorCodes.BAD_WIDTHS);
            }
        }
        if (ws.size() > LEVEL_MAX) {
            throw HikariKitError.invalid("widths", "widths の書き方が不正です", HiercodeErrorCodes.BAD_WIDTHS);
        }
        c.w = new int[ws.size()];
        int sum = 0;
        int mn = Integer.MAX_VALUE;
        int mx = 0;
        for (int i = 0; i < c.w.length; i++) {
            c.w[i] = ws.get(i).charAt(0) - '0';
            sum += c.w[i];
            mn = Math.min(mn, c.w[i]);
            mx = Math.max(mx, c.w[i]);
        }
        if (mn < 1 || mx > WIDTH_MAX || sum > TOTAL_MAX) {
            throw HikariKitError.invalid("widths", "widths の範囲が不正です", HiercodeErrorCodes.BAD_WIDTHS);
        }
        c.sep = sp.containsKey("sep") ? sp.get("sep") : "";
        if (!SEPS.contains(c.sep)) {
            throw HikariKitError.invalid("sep", "sep が不正です", HiercodeErrorCodes.BAD_SEP);
        }
        c.pad = (int) Spec.specInt(sp, "pad", 0L, 1L, 0L);
        String ch = sp.containsKey("chars") ? sp.get("chars") : "digit";
        if (!ch.equals("digit") && !ch.equals("alnum")) {
            throw HikariKitError.invalid("chars", "chars は digit か alnum です", HiercodeErrorCodes.BAD_CHARS);
        }
        c.alnum = ch.equals("alnum");
        c.k = c.w.length;
        return c;
    }

    private static boolean okseg(String s, int w, Cfg c) {
        if (s.codePointCount(0, s.length()) != w) {
            return false;
        }
        for (int i = 0; i < s.length(); i++) {
            char ch = s.charAt(i);
            if (c.alnum) {
                if (ALNUM.indexOf(ch) < 0) {
                    return false;
                }
            } else if (!(ch >= '0' && ch <= '9')) {
                return false;
            }
        }
        return true;
    }

    private static HikariKitError bad(String msg, String code) {
        return HikariKitError.invalidMsg(msg, code);
    }

    private static String zeros(int n) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < n; i++) {
            sb.append('0');
        }
        return sb.toString();
    }

    /** コード → 段ごとの文字列のリスト。誤りは INVALID。 */
    private static List<String> parseCode(String code, Cfg c) {
        if (code.isEmpty()) {
            throw bad("コードが空です", HiercodeErrorCodes.CODE_EMPTY);
        }
        List<String> parts;
        if (!c.sep.isEmpty()) {
            parts = split(code, c.sep);
        } else {
            int[] cps = code.codePoints().toArray();
            int n = cps.length;
            int tot = 0;
            int[] cuts = new int[c.w.length];
            for (int i = 0; i < c.w.length; i++) {
                tot += c.w[i];
                cuts[i] = tot;
            }
            int len;
            if (c.pad == 1) {
                if (n != tot) {
                    throw bad("コードの長さが不正です", HiercodeErrorCodes.BAD_CODE_LENGTH);
                }
                len = c.k;
            } else {
                len = -1;
                for (int i = 0; i < cuts.length; i++) {
                    if (cuts[i] == n) {
                        len = i + 1;
                        break;
                    }
                }
                if (len < 0) {
                    throw bad("コードの長さが不正です", HiercodeErrorCodes.BAD_CODE_LENGTH);
                }
            }
            parts = new ArrayList<String>();
            int pos = 0;
            for (int i = 0; i < len; i++) {
                parts.add(new String(cps, pos, c.w[i]));
                pos += c.w[i];
            }
        }
        if (c.pad == 1) {
            if (parts.size() != c.k) {
                throw bad("段の数が不正です", HiercodeErrorCodes.BAD_LEVEL_COUNT);
            }
        } else if (parts.size() > c.k) {
            throw bad("段の数が不正です", HiercodeErrorCodes.BAD_LEVEL_COUNT);
        }
        for (int i = 0; i < parts.size(); i++) {
            if (!okseg(parts.get(i), c.w[i], c)) {
                throw bad("段の書き方が不正です", HiercodeErrorCodes.BAD_SEGMENT);
            }
        }
        List<String> segs = new ArrayList<String>(parts);
        if (c.pad == 1) {
            while (!segs.isEmpty() && segs.get(segs.size() - 1).equals(zeros(c.w[segs.size() - 1]))) {
                segs.remove(segs.size() - 1);
            }
        }
        if (segs.isEmpty()) {
            throw bad("コードが全部 0 です", HiercodeErrorCodes.ZERO_SEGMENT);
        }
        for (int i = 0; i < segs.size(); i++) {
            if (segs.get(i).equals(zeros(c.w[i]))) {
                throw bad("段が 0 です", HiercodeErrorCodes.ZERO_SEGMENT);
            }
        }
        return segs;
    }

    private static String fmtCode(List<String> segs, Cfg c) {
        List<String> parts = new ArrayList<String>(segs);
        if (c.pad == 1) {
            for (int i = parts.size(); i < c.k; i++) {
                parts.add(zeros(c.w[i]));
            }
        }
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < parts.size(); i++) {
            if (i > 0) {
                sb.append(c.sep);
            }
            sb.append(parts.get(i));
        }
        return sb.toString();
    }

    private static long segval(String s, Cfg c) {
        return Long.parseLong(s, c.alnum ? 36 : 10);
    }

    private static String segstr(long v, int w, Cfg c) {
        String s = Long.toString(v, c.alnum ? 36 : 10).toUpperCase(java.util.Locale.ROOT);
        if (s.length() > w) {
            throw HikariKitError.range("段の桁数に入りません", HiercodeErrorCodes.SEGMENT_OVERFLOW);
        }
        return zeros(w - s.length()) + s;
    }

    /** コードが定義に合うか。定義（spec）の誤りは例外、コードの誤りは false。 */
    public static boolean validate(String code, String spec) {
        try {
            return implValidate(code, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_VALIDATE, new Object[] {code, spec});
        }
    }

    private static boolean implValidate(String code, String spec) {
        Cfg c = cfg(spec);
        try {
            parseCode(code, c);
            return true;
        } catch (HikariKitError e) {
            return false; // parseCode が投げるのは bad()（場所なしの INVALID）だけ
        }
    }

    /** 段数。 */
    public static int level(String code, String spec) {
        try {
            return implLevel(code, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_LEVEL, new Object[] {code, spec});
        }
    }

    private static int implLevel(String code, String spec) {
        Cfg c = cfg(spec);
        return parseCode(code, c).size();
    }

    /** 段ごとの文字列。 */
    public static List<String> segments(String code, String spec) {
        try {
            return implSegments(code, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_SEGMENTS, new Object[] {code, spec});
        }
    }

    private static List<String> implSegments(String code, String spec) {
        Cfg c = cfg(spec);
        return parseCode(code, c);
    }

    /** 段ごとの文字列からコードを作る。 */
    public static String join(List<String> segments, String spec) {
        try {
            return implJoin(segments, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_JOIN, new Object[] {segments, spec});
        }
    }

    private static String implJoin(List<String> segments, String spec) {
        Cfg c = cfg(spec);
        List<String> segs = needList(segments);
        if (segs.isEmpty() || segs.size() > c.k) {
            throw bad("段の数が不正です", HiercodeErrorCodes.BAD_LEVEL_COUNT);
        }
        for (int i = 0; i < segs.size(); i++) {
            if (!okseg(segs.get(i), c.w[i], c) || segs.get(i).equals(zeros(c.w[i]))) {
                throw bad("段の書き方が不正です", HiercodeErrorCodes.BAD_SEGMENT);
            }
        }
        return fmtCode(segs, c);
    }

    /** 親のコード。1 段なら null。 */
    public static String parent(String code, String spec) {
        try {
            return implParent(code, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_PARENT, new Object[] {code, spec});
        }
    }

    private static String implParent(String code, String spec) {
        Cfg c = cfg(spec);
        List<String> segs = parseCode(code, c);
        if (segs.size() == 1) {
            return null;
        }
        return fmtCode(segs.subList(0, segs.size() - 1), c);
    }

    /** 祖先のコード（親から最上位の順）。 */
    public static List<String> ancestors(String code, String spec) {
        try {
            return implAncestors(code, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_ANCESTORS, new Object[] {code, spec});
        }
    }

    private static List<String> implAncestors(String code, String spec) {
        Cfg c = cfg(spec);
        List<String> segs = parseCode(code, c);
        List<String> out = new ArrayList<String>();
        for (int k = segs.size() - 1; k >= 1; k--) {
            out.add(fmtCode(segs.subList(0, k), c));
        }
        return out;
    }

    /** a が b の祖先か（自分自身は false）。 */
    public static boolean isAncestor(String a, String b, String spec) {
        try {
            return implIsAncestor(a, b, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_IS_ANCESTOR, new Object[] {a, b, spec});
        }
    }

    private static boolean implIsAncestor(String a, String b, String spec) {
        Cfg c = cfg(spec);
        List<String> sa = parseCode(a, c);
        List<String> sb = parseCode(b, c);
        return sa.size() < sb.size() && sb.subList(0, sa.size()).equals(sa);
    }

    private static final class Keyed {
        final List<String> segs;
        final int idx;
        final String code;

        Keyed(List<String> segs, int idx, String code) {
            this.segs = segs;
            this.idx = idx;
            this.code = code;
        }
    }

    private static int cmpSegs(List<String> a, List<String> b) {
        int n = Math.min(a.size(), b.size());
        for (int i = 0; i < n; i++) {
            int c = a.get(i).compareTo(b.get(i));
            if (c != 0) {
                return c;
            }
        }
        return Integer.compare(a.size(), b.size());
    }

    /** 階層の順（親が子より先・同じ段は番号順）に並べる。同じ順のものは元の順。 */
    public static List<String> sort(List<String> codes, String spec) {
        try {
            return implSort(codes, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_SORT, new Object[] {codes, spec});
        }
    }

    private static List<String> implSort(List<String> codes, String spec) {
        Cfg c = cfg(spec);
        List<String> cs = needList(codes);
        List<Keyed> keyed = new ArrayList<Keyed>();
        for (int i = 0; i < cs.size(); i++) {
            keyed.add(new Keyed(parseCode(cs.get(i), c), i, cs.get(i)));
        }
        Collections.sort(keyed, new Comparator<Keyed>() {
            @Override
            public int compare(Keyed x, Keyed y) {
                int r = cmpSegs(x.segs, y.segs);
                return r != 0 ? r : Integer.compare(x.idx, y.idx);
            }
        });
        List<String> out = new ArrayList<String>();
        for (Keyed k : keyed) {
            out.add(k.code);
        }
        return out;
    }

    /** コードの一覧を {@code [コード, 親のコード（最上位なら空）]} の表にする。 */
    public static List<List<String>> toTable(List<String> codes, String spec) {
        try {
            return implToTable(codes, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_TO_TABLE, new Object[] {codes, spec});
        }
    }

    private static List<List<String>> implToTable(List<String> codes, String spec) {
        Cfg c = cfg(spec);
        List<String> cs = needList(codes);
        List<List<String>> out = new ArrayList<List<String>>();
        for (String x : cs) {
            List<String> segs = parseCode(x, c);
            List<String> r = new ArrayList<String>();
            r.add(x);
            r.add(segs.size() > 1 ? fmtCode(segs.subList(0, segs.size() - 1), c) : "");
            out.add(r);
        }
        return out;
    }

    /** 作業中の 1 件（id・自分の番号・親までの段）。 */
    private static final class Item {
        final String id;
        final int no;
        final List<String> psegs;

        Item(String id, int no, List<String> psegs) {
            this.id = id;
            this.no = no;
            this.psegs = psegs;
        }
    }

    /** 親子の表 {@code 子|親|…} に、表の順の番号でコードをふる {@code [id, コード]}（深さ優先の順）。 */
    public static List<List<String>> fromTable(List<List<String>> table, String spec) {
        try {
            return implFromTable(table, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_FROM_TABLE, new Object[] {table, spec});
        }
    }

    private static List<List<String>> implFromTable(List<List<String>> table, String spec) {
        Cfg c = cfg(spec);
        Load t = Load.load(needRows(table));
        List<List<String>> out = new ArrayList<List<String>>();
        List<Item> stack = new ArrayList<Item>();
        for (int i = t.roots.size() - 1; i >= 0; i--) {
            stack.add(new Item(t.roots.get(i), i + 1, new ArrayList<String>()));
        }
        while (!stack.isEmpty()) {
            Item it = stack.remove(stack.size() - 1);
            int len = it.psegs.size() + 1;
            if (len > c.k) {
                throw HikariKitError.range("段の数が多すぎます", HiercodeErrorCodes.TOO_MANY_LEVELS);
            }
            List<String> segs = new ArrayList<String>(it.psegs);
            segs.add(segstr(it.no, c.w[len - 1], c));
            List<String> r = new ArrayList<String>();
            r.add(it.id);
            r.add(fmtCode(segs, c));
            out.add(r);
            List<String> ch = t.kids.get(it.id);
            for (int i = ch.size() - 1; i >= 0; i--) {
                stack.add(new Item(ch.get(i), i + 1, segs));
            }
        }
        return out;
    }

    /** parent の下の次の兄弟のコード。fill が 0 なら最大の次、1 なら空いている最小の番号。 */
    public static String nextSibling(List<String> codes, String parent, String spec, int fill) {
        try {
            return implNextSibling(codes, parent, spec, fill);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_NEXT_SIBLING, new Object[] {codes, parent, spec, fill});
        }
    }

    private static String implNextSibling(List<String> codes, String parent, String spec, int fill) {
        Cfg c = cfg(spec);
        if (fill < 0 || fill > 1) {
            throw bad("fill は 0 か 1 です", ComErrorCodes.BAD_ENUM);
        }
        List<List<String>> cs = new ArrayList<List<String>>();
        for (String x : needList(codes)) {
            cs.add(parseCode(x, c));
        }
        List<String> psegs = parent.isEmpty() ? new ArrayList<String>() : parseCode(parent, c);
        int len = psegs.size() + 1;
        if (len > c.k) {
            throw HikariKitError.range("段の数が多すぎます", HiercodeErrorCodes.TOO_MANY_LEVELS);
        }
        Set<Long> used = new HashSet<Long>();
        long mx = 0;
        for (List<String> s : cs) {
            if (s.size() == len && s.subList(0, len - 1).equals(psegs)) {
                long v = segval(s.get(len - 1), c);
                used.add(v);
                mx = Math.max(mx, v);
            }
        }
        long v;
        if (fill == 0) {
            v = mx + 1;
        } else {
            v = 1;
            while (used.contains(v)) {
                v++;
            }
        }
        List<String> segs = new ArrayList<String>(psegs);
        segs.add(segstr(v, c.w[len - 1], c));
        return fmtCode(segs, c);
    }
}
