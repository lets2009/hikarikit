package com.mileagetechno.hikarikit.doitsu;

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

/** 全言語共通の正解表（tests/vectors/doitsu_*.tsv）で照合する */
class DoitsuVectorsTest {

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
            rows.add(parseList(r));
        }
        return rows;
    }

    static List<String> parseList(String s) {
        List<String> cols = new ArrayList<>();
        if (s.isEmpty()) {
            return cols;
        }
        for (String c : splitEsc(s, '|')) {
            cols.add(unesc(c));
        }
        return cols;
    }

    static String fmtRows(List<List<String>> rows) {
        StringBuilder sb = new StringBuilder();
        for (List<String> r : rows) {
            if (sb.length() > 0) {
                sb.append(';');
            }
            sb.append(String.join("|", r));
        }
        return sb.toString();
    }

    static String run(Supplier<String> f) {
        try {
            return f.get();
        } catch (HikariKitDoitsuException e) {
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
    void 二件の点数() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("doitsu_score_pair.tsv")) {
            n++;
            check(ng, r[3], run(() -> Score.pair(parseList(r[0]), parseList(r[1]), r[2]).toString()), "pair spec=" + r[2]);
        }
        done(ng, n);
    }

    @Test
    void 束ね() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("doitsu_cluster_group.tsv")) {
            n++;
            check(ng, r[2], run(() -> {
                List<List<String>> out = new ArrayList<>();
                for (GroupRow g : Cluster.group(parseTable(r[0]), r[1])) {
                    out.add(g.toList());
                }
                return fmtRows(out);
            }), "group #" + n + " spec=" + r[1]);
        }
        done(ng, n);
    }

    @Test
    void 比べた組() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("doitsu_cluster_pairs.tsv")) {
            n++;
            check(ng, r[2], run(() -> {
                List<List<String>> out = new ArrayList<>();
                for (PairRow g : Cluster.pairs(parseTable(r[0]), r[1])) {
                    out.add(g.toList());
                }
                return fmtRows(out);
            }), "pairs #" + n + " spec=" + r[1]);
        }
        done(ng, n);
    }

    @Test
    void 結果の形() {
        PairScore s = Score.pair(Arrays.asList("サンプル商事", "03-0000-1234"), Arrays.asList("サンプル商事株式会社", ""),
                "fields=1:company:1,2:phone:1");
        assertEquals(100, s.getScore());
        assertEquals(Arrays.asList(100, null), s.getPoints());
        assertEquals("1:100,2:-", s.detail());
        List<List<String>> t = Arrays.asList(Arrays.asList("a"), Arrays.asList("a"), Arrays.asList("b"));
        assertEquals(Arrays.asList(new GroupRow(1, 1, 1, 100, 2, 100), new GroupRow(2, 1, 1, 100, 1, 100),
                new GroupRow(3, 3, 3, 100, 0, 0)), Cluster.group(t, "fields=1:exact:1"));
        assertEquals(Arrays.asList(new PairRow(1, 2, 100, "1:100")), Cluster.pairs(t, "fields=1:exact:1"));
    }
}
