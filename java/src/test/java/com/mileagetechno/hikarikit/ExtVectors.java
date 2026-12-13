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
 * 日付の拡充・旧暦（dates_calc・dates_text・dates_calendar・koyomi）の正解表（tests/vectors の
 * dates_ext_*.tsv・koyomi_*.tsv）を、関数ごとに全件照合する補助。モジュールには依存しない。
 *
 * <p>表は見出し {@code fn a b c d e expected}。関数は {@code fn} 列で選び、引数は {@code a}〜{@code e} を順に使い、答えは
 * {@code expected}（日付は YYYY-MM-DD・真偽は true/false・値なしは !NULL・一覧は | でつなぐ・表は行を ; 列を | でつなぐ・
 * エラーは !RANGE !INVALID !PARSE と、場所つきの !INVALID@場所）。
 */
public final class ExtVectors {
    private ExtVectors() {
    }

    /** 1 つの関数の呼び出し（引数は表の a〜e の文字列）。 */
    public interface Call {
        Object call(String a, String b, String c, String d, String e) throws Exception;
    }

    /** 形は YYYY-MM-DD だが存在しない日（実行役の取り決めでは !INVALID）。 */
    public static final class ArgInvalid extends RuntimeException {
        private static final long serialVersionUID = 1L;

        public ArgInvalid(String message) {
            super(message);
        }

        public String getKind() {
            return "INVALID";
        }
    }

    public static Path dir() {
        String p = System.getProperty("hikarikit.vectors");
        if (p == null) {
            p = System.getenv("HIKARIKIT_VECTORS");
        }
        return Paths.get(p == null ? "../tests/vectors" : p);
    }

    /** 見出しとコメントを除いた行。7 列にそろえる（足りない末尾は空）。 */
    public static List<String[]> read(String name) throws IOException {
        List<String[]> rows = new ArrayList<String[]>();
        boolean header = true;
        for (String line : Files.readAllLines(dir().resolve(name), StandardCharsets.UTF_8)) {
            if (line.startsWith("#") || line.isEmpty()) {
                continue;
            }
            if (header) {
                header = false;
                continue;
            }
            String[] f = line.split("\t", -1);
            String[] r = new String[7];
            for (int i = 0; i < 7; i++) {
                r[i] = i < f.length ? f[i] : "";
            }
            rows.add(r);
        }
        return rows;
    }

    /** 正解表の日付の引数 → LocalDate。存在しない日（2100-02-29・0000-01-01）は ArgInvalid。 */
    public static LocalDate date(String s) {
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

    private static String cellEscape(String s) {
        return s.replace("\\", "\\\\").replace(";", "\\;").replace("|", "\\|").replace("\t", "\\t").replace("\n", "\\n");
    }

    /** 戻り値を、実行役の取り決めと同じ書き方の文字列にする。 */
    public static String wire(Object v) {
        if (v == null) {
            return "!NULL";
        }
        if (v instanceof Boolean) {
            return ((Boolean) v).booleanValue() ? "true" : "false";
        }
        if (v instanceof List) {
            List<?> l = (List<?>) v;
            StringBuilder sb = new StringBuilder();
            if (!l.isEmpty() && l.get(0) instanceof List) {
                for (int i = 0; i < l.size(); i++) {
                    if (i > 0) {
                        sb.append(';');
                    }
                    List<?> row = (List<?>) l.get(i);
                    for (int j = 0; j < row.size(); j++) {
                        if (j > 0) {
                            sb.append('|');
                        }
                        sb.append(cellEscape(String.valueOf(row.get(j))));
                    }
                }
            } else {
                for (int i = 0; i < l.size(); i++) {
                    if (i > 0) {
                        sb.append('|');
                    }
                    sb.append(wire(l.get(i)));
                }
            }
            return sb.toString();
        }
        return String.valueOf(v);
    }

    private static Object invoke(Throwable e, String method) {
        try {
            Method m = e.getClass().getMethod(method);
            return m.invoke(e);
        } catch (ReflectiveOperationException ex) {
            return null;
        }
    }

    /** 呼び出しの結果を wire() の書き方で返す。日付モジュールの例外は !RANGE・!INVALID・!PARSE（場所つきは !INVALID@場所）。 */
    public static String outcome(Call c, String[] r) throws Exception {
        try {
            return wire(c.call(r[0], r[1], r[2], r[3], r[4]));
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
     * fns（関数 id → 呼び出し）を、正解表 tables の行で全件照合する。どの関数にも 1 行以上あること、不一致が無いことを確かめる。
     * 照合した行の総数を返す。
     */
    public static int check(Map<String, Call> fns, String... tables) throws Exception {
        List<List<String[]>> all = new ArrayList<List<String[]>>();
        for (String t : tables) {
            all.add(read(t));
        }
        int count = 0;
        List<String> ng = new ArrayList<String>();
        for (Map.Entry<String, Call> en : new TreeMap<String, Call>(fns).entrySet()) {
            int rows = 0;
            for (List<String[]> table : all) {
                for (String[] r : table) {
                    if (!r[0].equals(en.getKey())) {
                        continue;
                    }
                    rows++;
                    String[] args = {r[1], r[2], r[3], r[4], r[5]};
                    String got = outcome(en.getValue(), args);
                    if (!got.equals(r[6])) {
                        ng.add(en.getKey() + " " + String.join(",", args) + "\n  期待=[" + r[6] + "]\n  結果=[" + got + "]");
                    }
                }
            }
            assertTrue(rows > 0, "正解表に行がありません: " + en.getKey());
            count += rows;
        }
        assertEquals(new ArrayList<String>(), ng.subList(0, Math.min(10, ng.size())), ng.size() + " 件の不一致（" + count + " 件中）");
        return count;
    }
}
