package com.mileagetechno.hikarikit.tsugo;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.function.Supplier;
import org.junit.jupiter.api.Test;

/** 全言語共通の正解表（tests/vectors/tsugo_*.tsv）で照合する */
class TsugoVectorsTest {

    static List<String[]> read(String name) throws IOException {
        String dir = System.getProperty("hikarikit.vectors", "../tests/vectors");
        List<String[]> rows = new ArrayList<>();
        boolean header = true;
        for (String line : Files.readAllLines(Paths.get(dir, name), StandardCharsets.UTF_8)) {
            if (line.startsWith("#") || line.isEmpty()) {
                continue;
            }
            if (header) {
                header = false;
                continue;
            }
            rows.add(line.split("\t", -1));
        }
        return rows;
    }

    /** 表の書き方（行 ; 列 |。セルの中の ; | \ は \ で逃がす）で区切る。「\」で始まる 2 文字は 1 つとして扱う。 */
    static List<String> splitEsc(String s, char sep) {
        List<String> parts = new ArrayList<>();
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

    static String unesc(String s) {
        StringBuilder out = new StringBuilder();
        int i = 0;
        while (i < s.length()) {
            if (s.charAt(i) == '\\' && i + 1 < s.length()) {
                out.append(s.charAt(i + 1));
                i += 2;
            } else {
                out.append(s.charAt(i));
                i++;
            }
        }
        return out.toString();
    }

    static List<List<String>> parseTable(String s) {
        List<List<String>> rows = new ArrayList<>();
        if (s.isEmpty()) {
            return rows;
        }
        for (String r : splitEsc(s, ';')) {
            List<String> cols = new ArrayList<>();
            for (String c : splitEsc(r, '|')) {
                cols.add(unesc(c));
            }
            rows.add(cols);
        }
        return rows;
    }

    static String fmt(List<MatchRow> result) {
        StringBuilder sb = new StringBuilder();
        for (MatchRow r : result) {
            if (sb.length() > 0) {
                sb.append(';');
            }
            sb.append(String.join("|", r.toList()));
        }
        return sb.toString();
    }

    static String run(Supplier<String> f) {
        try {
            return f.get();
        } catch (HikariKitTsugoException e) {
            return "!INVALID";
        }
    }

    static void check(List<String> ng, String expect, String got, String label) {
        if (!expect.equals(got)) {
            ng.add(label + "\n  期待=[" + expect + "]\n  結果=[" + got + "]");
        }
    }

    static void done(List<String> ng, int count) {
        assertTrue(count > 0);
        assertTrue(ng.isEmpty(), () -> ng.size() + " 件の不一致\n" + String.join("\n", ng.subList(0, Math.min(ng.size(), 10))));
    }

    @Test
    void 突合() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("tsugo_reconcile.tsv")) {
            n++;
            check(ng, r[3], run(() -> fmt(Match.reconcile(parseTable(r[0]), parseTable(r[1]), r[2]))), "reconcile spec=" + r[2]);
        }
        done(ng, n);
    }

    @Test
    void 件数() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("tsugo_summary.tsv")) {
            n++;
            check(ng, r[1], run(() -> {
                List<MatchRow> rows = new ArrayList<>();
                for (List<String> x : parseTable(r[0])) {
                    rows.add(new MatchRow(x.get(0), 0, 0, ""));
                }
                return Match.summary(rows);
            }), "summary [" + r[0] + "]");
        }
        done(ng, n);
    }

    @Test
    void 合算() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("tsugo_find.tsv")) {
            n++;
            check(ng, r[3], run(() -> {
                List<Long> amounts = new ArrayList<>();
                if (!r[0].isEmpty()) {
                    for (String x : r[0].split("\\|", -1)) {
                        amounts.add(Long.valueOf(x));
                    }
                }
                StringBuilder sb = new StringBuilder();
                for (Integer i : Combination.find(amounts, Long.parseLong(r[1]), r[2])) {
                    if (sb.length() > 0) {
                        sb.append('|');
                    }
                    sb.append(i);
                }
                return sb.toString();
            }), "find " + r[0] + " -> " + r[1] + " spec=" + r[2]);
        }
        done(ng, n);
    }

    @Test
    void 結果の行() {
        List<List<String>> l = Arrays.asList(Arrays.asList("A", "1"));
        List<List<String>> r = Arrays.asList(Arrays.asList("A", "2"), Arrays.asList("B", "1"));
        List<MatchRow> res = Match.reconcile(l, r, "key=1:1;cmp=2:2:amount:0");
        assertEquals(Arrays.asList(new MatchRow("DIFF", 1, 1, "1"), new MatchRow("RIGHT", 0, 2, "")), res);
        assertEquals("DIFF", res.get(0).getStatus());
        assertEquals(Arrays.asList("DIFF", "1", "1", "1"), res.get(0).toList());
    }
}
