package com.mileagetechno.hikarikit;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.io.IOException;
import java.lang.reflect.Method;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.time.DateTimeException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/**
 * 拡充の新しいモジュール（docs/porting-guide-4.md）の正解表を、関数ごとに全件照合する補助。モジュールには依存しない。
 *
 * <p>表は見出し {@code fn a b c d e [f g h] expected}。引数は {@code a}〜{@code h} を関数の引数の数だけ左から使い、
 * 値は実行役の書き方のまま（文字列の \t \n \r \\、表の \; \| など）。関数の表は実行役（java/runner の XxxFns）と同じ形
 * （引数の型の並び・戻り値の型・呼び出し）で書く。手本は python/tests/vectors.py の wire_arg・wire_value・check_wire。
 */
public final class WireVectors {
    private WireVectors() {
    }

    /** 関数 1 つの呼び出し。引数は型に応じた値（int・enum は Integer、long は Long、string は String、bool は Boolean、
     *  date は LocalDate、bytes は byte[]、table は List&lt;List&lt;String&gt;&gt;、list:型 は List&lt;Object&gt;。省略は null）。 */
    public interface Fn {
        Object call(Object[] a) throws Exception;
    }

    /** 関数の表の 1 行（実行役の Reg.add と同じ並び）。 */
    public static final class Def {
        final String types;
        final String ret;
        final Fn fn;

        Def(String types, String ret, Fn fn) {
            this.types = types;
            this.ret = ret;
            this.fn = fn;
        }
    }

    public static Def def(String types, String ret, Fn fn) {
        return new Def(types, ret, fn);
    }

    /** 実行役が引数の型として読めない（!PROTOCOL）。 */
    private static final class ArgProtocol extends RuntimeException {
        private static final long serialVersionUID = 1L;

        ArgProtocol(String m) {
            super(m);
        }
    }

    /** 形は合うが存在しない日・long の −2^63（!INVALID）。 */
    private static final class ArgInvalid extends RuntimeException {
        private static final long serialVersionUID = 1L;

        ArgInvalid(String m) {
            super(m);
        }
    }


    // ---- 引数の取り出し（実行役の Args と同じ。Fn の中で使う）
    public static int i(Object[] a, int k) {
        return ((Number) a[k]).intValue();
    }

    public static long l(Object[] a, int k) {
        return ((Number) a[k]).longValue();
    }

    public static String s(Object[] a, int k) {
        return (String) a[k];
    }

    public static boolean b(Object[] a, int k) {
        return ((Boolean) a[k]).booleanValue();
    }

    public static LocalDate d(Object[] a, int k) {
        return (LocalDate) a[k];
    }

    @SuppressWarnings("unchecked")
    public static List<List<String>> table(Object[] a, int k) {
        return (List<List<String>>) a[k];
    }

    /** list:string */
    public static List<String> strs(Object[] a, int k) {
        List<String> out = new ArrayList<String>();
        for (Object x : (List<?>) a[k]) {
            out.add((String) x);
        }
        return out;
    }

    /** list:int（要素は Integer） */
    public static List<Integer> ints(Object[] a, int k) {
        List<Integer> out = new ArrayList<Integer>();
        for (Object x : (List<?>) a[k]) {
            out.add((Integer) x);
        }
        return out;
    }

    /** list:long（要素は Long） */
    public static List<Long> longs(Object[] a, int k) {
        List<Long> out = new ArrayList<Long>();
        for (Object x : (List<?>) a[k]) {
            out.add((Long) x);
        }
        return out;
    }

    public static Path dir() {
        String p = System.getProperty("hikarikit.vectors");
        if (p == null) {
            p = System.getenv("HIKARIKIT_VECTORS");
        }
        return Paths.get(p == null ? "../tests/vectors" : p);
    }

    /** 正解表の 1 行。 */
    public static final class Row {
        public final String fn;
        public final String[] args;
        public final String expected;

        Row(String fn, String[] args, String expected) {
            this.fn = fn;
            this.args = args;
            this.expected = expected;
        }
    }

    public static List<Row> rows(String name) throws IOException {
        List<Row> out = new ArrayList<Row>();
        String[] header = null;
        String text = new String(Files.readAllBytes(dir().resolve(name)), StandardCharsets.UTF_8);
        for (String line : text.split("\n", -1)) {
            if (line.endsWith("\r")) {
                line = line.substring(0, line.length() - 1);
            }
            if (line.startsWith("#") || (line.isEmpty() && header != null)) {
                continue;
            }
            String[] cols = line.split("\t", -1);
            if (header == null) {
                header = cols;
                continue;
            }
            String fn = "";
            String expected = "";
            String[] args = new String[8];
            for (int k = 0; k < 8; k++) {
                args[k] = "";
            }
            int nargs = 0;
            for (int i = 0; i < header.length; i++) {
                String v = i < cols.length ? cols[i] : "";
                String h = header[i];
                if (h.equals("fn")) {
                    fn = v;
                } else if (h.equals("expected")) {
                    expected = v;
                } else if (h.length() == 1 && h.charAt(0) >= 'a' && h.charAt(0) <= 'h') {
                    args[h.charAt(0) - 'a'] = v;
                    nargs = Math.max(nargs, h.charAt(0) - 'a' + 1);
                }
            }
            String[] a = new String[nargs];
            System.arraycopy(args, 0, a, 0, nargs);
            out.add(new Row(fn, a, expected));
        }
        return out;
    }

    // ---- 値の読み書き（実行役の Codec と同じ決まり）
    private static List<String> split(String s, char sep) {
        List<String> parts = new ArrayList<String>();
        StringBuilder cur = new StringBuilder();
        int i = 0;
        while (i < s.length()) {
            char c = s.charAt(i);
            if (c == '\\' && i + 1 < s.length()) {
                cur.append(s, i, i + 2);
                i += 2;
            } else if (c == sep) {
                parts.add(cur.toString());
                cur.setLength(0);
                i++;
            } else {
                cur.append(c);
                i++;
            }
        }
        parts.add(cur.toString());
        return parts;
    }

    private static String unesc(String s, String specials) {
        StringBuilder sb = new StringBuilder();
        int i = 0;
        while (i < s.length()) {
            char c = s.charAt(i);
            if (c == '\\' && i + 1 < s.length() && specials.indexOf(s.charAt(i + 1)) >= 0) {
                char n = s.charAt(i + 1);
                sb.append(n == 't' ? '\t' : n == 'n' ? '\n' : n == 'r' ? '\r' : n);
                i += 2;
            } else {
                sb.append(c);
                i++;
            }
        }
        return sb.toString();
    }

    private static boolean isInt(String s) {
        int st = s.startsWith("-") ? 1 : 0;
        if (s.length() == st) {
            return false;
        }
        for (int i = st; i < s.length(); i++) {
            if (s.charAt(i) < '0' || s.charAt(i) > '9') {
                return false;
            }
        }
        return true;
    }

    private static boolean isDateShape(String s) {
        if (s.length() != 10 || s.charAt(4) != '-' || s.charAt(7) != '-') {
            return false;
        }
        for (int i = 0; i < 10; i++) {
            if (i != 4 && i != 7 && (s.charAt(i) < '0' || s.charAt(i) > '9')) {
                return false;
            }
        }
        return true;
    }

    private static int hex(char c) {
        if (c >= '0' && c <= '9') {
            return c - '0';
        }
        if (c >= 'a' && c <= 'f') {
            return c - 'a' + 10;
        }
        throw new ArgProtocol("16 進（小文字・偶数桁）ではありません");
    }

    static Object arg(String t, String s) {
        if (t.endsWith("?")) {
            if (s.equals("!NULL")) {
                return null;
            }
            t = t.substring(0, t.length() - 1);
        }
        if (t.startsWith("list:")) {
            List<Object> out = new ArrayList<Object>();
            if (!s.isEmpty()) {
                for (String x : split(s, '|')) {
                    out.add(arg(t.substring(5), unesc(x, ";|\\tnr")));
                }
            }
            return out;
        }
        if (t.equals("int") || t.equals("enum") || t.equals("long")) {
            if (!isInt(s)) {
                throw new ArgProtocol("整数ではありません: " + s);
            }
            try {
                return t.equals("long") ? (Object) Long.valueOf(Long.parseLong(s)) : (Object) Integer.valueOf(Integer.parseInt(s));
            } catch (NumberFormatException e) {
                throw new ArgProtocol("整数の範囲を超えています: " + s);
            }
        }
        if (t.equals("string")) {
            return unesc(s, "tnr\\");
        }
        if (t.equals("bool")) {
            if (!s.equals("true") && !s.equals("false")) {
                throw new ArgProtocol("true / false ではありません: " + s);
            }
            return Boolean.valueOf(s.equals("true"));
        }
        if (t.equals("date")) {
            if (!isDateShape(s)) {
                throw new ArgProtocol("日付ではありません: " + s);
            }
            try {
                LocalDate d = LocalDate.parse(s);
                if (d.getYear() < 1) {
                    throw new ArgInvalid("存在しない日付です: " + s);
                }
                return d;
            } catch (DateTimeException e) {
                throw new ArgInvalid("存在しない日付です: " + s);
            }
        }
        if (t.equals("bytes")) {
            if (s.length() % 2 != 0) {
                throw new ArgProtocol("16 進（小文字・偶数桁）ではありません");
            }
            byte[] b = new byte[s.length() / 2];
            for (int i = 0; i < b.length; i++) {
                b[i] = (byte) (hex(s.charAt(2 * i)) * 16 + hex(s.charAt(2 * i + 1)));
            }
            return b;
        }
        if (t.equals("table")) {
            List<List<String>> rows = new ArrayList<List<String>>();
            if (!s.isEmpty()) {
                for (String r : split(s, ';')) {
                    List<String> cells = new ArrayList<String>();
                    for (String c : split(r, '|')) {
                        cells.add(unesc(c, ";|\\tnr"));
                    }
                    rows.add(cells);
                }
            }
            return rows;
        }
        throw new IllegalStateException("知らない型: " + t);
    }

    private static String cellEsc(String s) {
        return s.replace("\\", "\\\\").replace(";", "\\;").replace("|", "\\|")
                .replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r");
    }

    @SuppressWarnings("unchecked")
    static String value(String t, Object v) {
        if (v == null) {
            return "!NULL";
        }
        if (t.startsWith("list:")) {
            StringBuilder sb = new StringBuilder();
            boolean first = true;
            for (Object x : (List<Object>) v) {
                if (!first) {
                    sb.append('|');
                }
                first = false;
                sb.append(value(t.substring(5), x));
            }
            return sb.toString();
        }
        if (t.equals("int") || t.equals("long") || t.equals("enum")) {
            return String.valueOf(v);
        }
        if (t.equals("string")) {
            return ((String) v).replace("\\", "\\\\").replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r");
        }
        if (t.equals("bool")) {
            return ((Boolean) v).booleanValue() ? "true" : "false";
        }
        if (t.equals("date")) {
            return v.toString();
        }
        if (t.equals("bytes")) {
            byte[] b = (byte[]) v;
            char[] h = "0123456789abcdef".toCharArray();
            StringBuilder sb = new StringBuilder();
            for (byte x : b) {
                sb.append(h[(x >> 4) & 15]).append(h[x & 15]);
            }
            return sb.toString();
        }
        if (t.equals("table")) {
            StringBuilder sb = new StringBuilder();
            List<List<?>> rows = (List<List<?>>) v;
            for (int i = 0; i < rows.size(); i++) {
                if (i > 0) {
                    sb.append(';');
                }
                List<?> r = rows.get(i);
                for (int j = 0; j < r.size(); j++) {
                    if (j > 0) {
                        sb.append('|');
                    }
                    sb.append(cellEsc(String.valueOf(r.get(j))));
                }
            }
            return sb.toString();
        }
        throw new IllegalStateException("知らない型: " + t);
    }

    private static Object invoke(Throwable e, String method) {
        try {
            Method m = e.getClass().getMethod(method);
            return m.invoke(e);
        } catch (ReflectiveOperationException ex) {
            return null;
        }
    }

    /** 引数の文字列 args を型 types（空白区切り）で読み、呼び出して、実行役の書き方の答え（エラーは !RANGE・!INVALID@場所 など）を返す。 */
    static String outcome(Def d, String[] args) throws Exception {
        String[] ts = d.types.isEmpty() ? new String[0] : d.types.split(" ");
        try {
            Object[] vals = new Object[ts.length];
            for (int i = 0; i < ts.length; i++) {
                vals[i] = arg(ts[i], args[i]);
            }
            for (int i = 0; i < ts.length; i++) {
                if (ts[i].replace("?", "").equals("long") && vals[i] != null && ((Long) vals[i]).longValue() == Long.MIN_VALUE) {
                    throw new ArgInvalid("64 ビットの最小値は受けません");   // docs/boundary-rules.md §3.1
                }
            }
            return value(d.ret, d.fn.call(vals));
        } catch (ArgProtocol e) {
            return "!PROTOCOL";
        } catch (ArgInvalid e) {
            return "!INVALID";
        } catch (Exception e) {
            Object kind = invoke(e, "getKind");
            if (kind == null) {
                throw e;
            }
            String k = kind instanceof Enum ? ((Enum<?>) kind).name() : kind.toString();
            Object where = invoke(e, "getWhere");
            return "!" + k + (where != null ? "@" + where : "");
        }
    }

    /**
     * fns（関数 id → 関数の表の 1 行）を、正解表 tables の全件で照合する。
     * どの関数にも 1 行以上あること、正解表に fns に無い関数の行が無いこと、不一致が無いことを確かめる。照合した行の数を返す。
     */
    public static int check(Map<String, Def> fns, String... tables) throws Exception {
        List<Row> all = new ArrayList<Row>();
        for (String t : tables) {
            all.addAll(rows(t));
        }
        Map<String, List<Row>> byFn = new TreeMap<String, List<Row>>();
        for (Row r : all) {
            List<Row> l = byFn.get(r.fn);
            if (l == null) {
                l = new ArrayList<Row>();
                byFn.put(r.fn, l);
            }
            l.add(r);
        }
        List<String> extra = new ArrayList<String>();
        for (String k : byFn.keySet()) {
            if (!fns.containsKey(k)) {
                extra.add(k);
            }
        }
        assertEquals(new ArrayList<String>(), extra, "正解表にあるのに照合していない関数");
        int count = 0;
        List<String> ng = new ArrayList<String>();
        for (Map.Entry<String, Def> en : new TreeMap<String, Def>(fns).entrySet()) {
            List<Row> rs = byFn.get(en.getKey());
            assertTrue(rs != null && !rs.isEmpty(), "正解表に行がありません: " + en.getKey());
            int nargs = en.getValue().types.isEmpty() ? 0 : en.getValue().types.split(" ").length;
            for (Row r : rs) {
                String[] args = new String[nargs];
                for (int i = 0; i < nargs; i++) {
                    args[i] = i < r.args.length ? r.args[i] : "";
                }
                String got = outcome(en.getValue(), args);
                if (!got.equals(r.expected)) {
                    ng.add(en.getKey() + " " + String.join(" , ", args) + "\n  期待=[" + r.expected + "]\n  結果=[" + got + "]");
                }
                count++;
            }
        }
        assertEquals(new ArrayList<String>(), ng.subList(0, Math.min(10, ng.size())), ng.size() + " 件の不一致（" + count + " 件中）");
        return count;
    }
}
