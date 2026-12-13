package com.mileagetechno.hikarikit.runner;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.DirectoryStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.TreeSet;
import org.junit.jupiter.api.DynamicTest;
import org.junit.jupiter.api.TestFactory;

/**
 * 拡充の新しいモジュール（docs/porting-guide-4.md）の正解表（tests/vectors の {@code <モジュール>_*.tsv}）を、
 * 実行役（{@link Runner}）の入口から全件照合する。引数は見出しの {@code a}〜{@code h} の列を関数の引数の数だけ左から使い、
 * 値は実行役の書き方のまま（docs/runner-protocol.md）。実行役が呼べない関数（このビルドに無いモジュール）の行は照合しない。
 * システムプロパティ {@code hikarikit.modules}（カンマ区切り）で、照合するモジュールを絞れる。
 */
public class ExpansionVectorsTest {
    /** 拡充の新しいモジュール。ファイル名の先頭（{@code <モジュール>_}）の長いものから当てる。 */
    static final String[] MODULES = {"time", "dates_terms", "kintai", "encoding", "text_check", "fixed", "csv", "numtext", "allocate",
        "kinshu", "decimal_format", "units", "migrate", "codemap", "reconcile_totals", "delta", "validate", "stats", "ranking",
        "aggregate", "ratio", "tree", "bom", "hiercode", "report", "chihouzei", "kokuho", "fukushi", "gyousei", "shuunou",
        "koumuin_kyuyo", "koumuin_teate", "kimatsu_kinben", "kyousai", "taishoku_teate", "tokubetsushoku", "shaho", "zaiko", "kessai",
        "tsuhan", "yoyaku", "compound"};

    static final class Row {
        final String file;
        final String fn;
        final List<String> args;
        final String expected;

        Row(String file, String fn, List<String> args, String expected) {
            this.file = file;
            this.fn = fn;
            this.args = args;
            this.expected = expected;
        }
    }

    static Path dir() {
        String p = System.getProperty("hikarikit.vectors");
        if (p == null) {
            p = System.getenv("HIKARIKIT_VECTORS");
        }
        return Paths.get(p == null ? "../tests/vectors" : p);
    }

    /** 関数 id のモジュール（先頭の語。dates.terms.* だけ dates_terms）。 */
    static String moduleOf(String fn) {
        if (fn.startsWith("dates.terms.")) {
            return "dates_terms";
        }
        int i = fn.indexOf('.');
        return i < 0 ? fn : fn.substring(0, i);
    }

    static String moduleOfFile(String name) {
        String best = null;
        for (String m : MODULES) {
            if (name.startsWith(m + "_") && (best == null || m.length() > best.length())) {
                best = m;
            }
        }
        return best;
    }

    static List<Row> read(Path file) throws IOException {
        List<Row> out = new ArrayList<Row>();
        String[] header = null;
        String text = new String(Files.readAllBytes(file), StandardCharsets.UTF_8);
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
            Map<String, String> d = new TreeMap<String, String>();
            for (int i = 0; i < header.length; i++) {
                d.put(header[i], i < cols.length ? cols[i] : "");
            }
            List<String> args = new ArrayList<String>();
            for (char c : "abcdefgh".toCharArray()) {
                if (d.containsKey(String.valueOf(c))) {
                    args.add(d.get(String.valueOf(c)));
                }
            }
            out.add(new Row(file.getFileName().toString(), d.get("fn"), args, d.get("expected")));
        }
        return out;
    }

    /** 実行役に 1 行流して、答え（エラーは !RANGE・!INVALID@場所 など）を返す。 */
    static String run(Runner r, Row row, int nargs) {
        StringBuilder sb = new StringBuilder(row.fn);
        for (int i = 0; i < nargs; i++) {
            sb.append('\t').append(i < row.args.size() ? row.args.get(i) : "");
        }
        String res = r.handle(sb.toString());
        if (res.startsWith("OK\t")) {
            return res.substring(3);
        }
        String[] f = res.split("\t", 3);
        return f[1];
    }

    @TestFactory
    public List<DynamicTest> 拡充のモジュールの正解表() throws IOException {
        Runner runner = new Runner();
        String sel = System.getProperty("hikarikit.modules");
        List<String> only = sel == null || sel.isEmpty() ? null : Arrays.asList(sel.split(","));
        Map<String, List<Row>> byModule = new TreeMap<String, List<Row>>();
        if (!Files.isDirectory(dir())) {
            return new ArrayList<DynamicTest>(); // 正解表を書き出していない（bizcore だけを選んだときなど）
        }
        try (DirectoryStream<Path> ds = Files.newDirectoryStream(dir(), "*.tsv")) {
            List<Path> files = new ArrayList<Path>();
            for (Path p : ds) {
                files.add(p);
            }
            java.util.Collections.sort(files);
            for (Path p : files) {
                String m = moduleOfFile(p.getFileName().toString());
                if (m == null || (only != null && !only.contains(m))) {
                    continue;
                }
                List<Row> rows = byModule.get(m);
                if (rows == null) {
                    rows = new ArrayList<Row>();
                    byModule.put(m, rows);
                }
                rows.addAll(read(p));
            }
        }
        List<DynamicTest> tests = new ArrayList<DynamicTest>();
        for (final Map.Entry<String, List<Row>> en : byModule.entrySet()) {
            final String module = en.getKey();
            final List<Row> rows = en.getValue();
            tests.add(DynamicTest.dynamicTest(module, () -> check(runner, module, rows)));
        }
        return tests;
    }

    static void check(Runner runner, String module, List<Row> rows) {
        Map<String, Reg.Entry> table = runner.table();
        TreeSet<String> mine = new TreeSet<String>();
        for (String id : table.keySet()) {
            if (moduleOf(id).equals(module)) {
                mine.add(id);
            }
        }
        if (mine.isEmpty()) {
            return; // このビルドに無いモジュール
        }
        Map<String, Integer> counts = new TreeMap<String, Integer>();
        List<String> ng = new ArrayList<String>();
        TreeSet<String> unknown = new TreeSet<String>();
        int total = 0;
        for (Row row : rows) {
            Reg.Entry en = table.get(row.fn);
            if (en == null) {
                unknown.add(row.fn);
                continue;
            }
            total++;
            counts.merge(row.fn, 1, Integer::sum);
            String got = run(runner, row, en.types.length);
            if (!got.equals(row.expected)) {
                ng.add(row.fn + " " + row.args + "\n  期待=[" + row.expected + "]\n  結果=[" + got + "]");
            }
        }
        assertEquals(new ArrayList<String>(), ng.subList(0, Math.min(10, ng.size())), module + ": " + ng.size() + " 件の不一致（" + total + " 件中）");
        for (String id : mine) {
            assertTrue(counts.containsKey(id), "正解表に行がありません: " + id);
        }
        assertEquals(new TreeSet<String>(), unknown, module + ": 正解表にあるのに実行役に無い関数");
    }
}
