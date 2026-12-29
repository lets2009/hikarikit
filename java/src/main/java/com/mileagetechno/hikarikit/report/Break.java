package com.mileagetechno.hikarikit.report;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns;
import static com.mileagetechno.hikarikit.bizcore.Scaled.needRows;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.rescale;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec;
import com.mileagetechno.hikarikit.bizcore.Spec;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * キーが変わる所（report.break.*）。小計・合計の行を差し込む、切れ目の段を調べる、キーごとの累計を出す。
 * 合計する列は小数（桁数は列ごとに最大のものにそろえる）。積み上げは 64 ビットを超えてよく、出力する小計・合計だけを答えとして確かめる。
 */
public final class Break {
    private Break() {
    }

    private static final List<String> BREAK_KNOWN;
    private static final List<String> RUN_KNOWN = Arrays.asList("keys", "sum");

    static {
        List<String> k = new ArrayList<String>(Arrays.asList("keys", "sum", "grand", "labelcol", "single", "detail", "g"));
        for (int i = 1; i <= Util.KEY_MAX; i++) {
            k.add("s" + i);
        }
        BREAK_KNOWN = k;
    }

    /** 積み上げの作業状態。 */
    private static final class State {
        final int nKeys;
        final int nSums;
        final BigInteger[][] acc;
        final int[] cnt;

        State(int nKeys, int nSums) {
            this.nKeys = nKeys;
            this.nSums = nSums;
            this.acc = new BigInteger[nKeys + 1][];
            for (int i = 0; i <= nKeys; i++) {
                acc[i] = zeros(nSums);
            }
            this.cnt = new int[nKeys + 1];
        }
    }

    private static BigInteger[] zeros(int n) {
        BigInteger[] a = new BigInteger[n];
        Arrays.fill(a, BigInteger.ZERO);
        return a;
    }

    /**
     * 小計・合計の行を差し込む。結果の各行は「種類（D 明細・S1〜S8 小計・G 合計）」を先頭に足した行。
     * spec: keys（切れ目の列）・sum（合計する列）・grand・single・detail（0 か 1。既定 1）・labelcol・s1〜s8・g（見出し）。
     */
    public static List<List<String>> insertTotals(List<List<String>> table, String spec) {
        try {
            return implInsertTotals(table, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_BREAK_INSERT_TOTALS, new Object[] {table, spec});
        }
    }

    private static List<List<String>> implInsertTotals(List<List<String>> table, String spec) {
        List<List<String>> rows = needRows(table);
        Map<String, String> sp = Spec.parse(spec, BREAK_KNOWN, Util.NONE);
        List<Integer> keys = Util.cols(sp.containsKey("keys") ? sp.get("keys") : "", "keys");
        final List<Integer> sums = Util.cols(sp.containsKey("sum") ? sp.get("sum") : "", "sum");
        long grand = Spec.specInt(sp, "grand", 0L, 1L, 1L);
        long single = Spec.specInt(sp, "single", 0L, 1L, 1L);
        long detail = Spec.specInt(sp, "detail", 0L, 1L, 1L);
        Integer labelcol = null;
        if (sp.containsKey("labelcol")) {
            List<Integer> lcs = Util.cols(sp.get("labelcol"), "labelcol");
            if (lcs.size() != 1) {
                throw HikariKitError.invalid("labelcol", "labelcol は列 1 つです", ReportErrorCodes.BAD_LABEL_COLUMN);
            }
            labelcol = lcs.get(0);
        }
        if (keys.size() > Util.KEY_MAX) {
            throw HikariKitError.invalid("keys", "キーは 8 つまでです", ReportErrorCodes.TOO_MANY_KEYS);
        }
        Set<Integer> ks = new HashSet<Integer>(keys);
        for (Integer s : sums) {
            if (ks.contains(s)) {
                throw HikariKitError.invalid("sum", "キーの列は合計できません", ReportErrorCodes.SUM_KEY_OVERLAP);
            }
        }
        if (labelcol != null && (keys.contains(labelcol) || sums.contains(labelcol))) {
            throw HikariKitError.invalid("labelcol", "見出しの列がキー・合計の列と重なっています", ReportErrorCodes.BAD_LABEL_COLUMN);
        }
        final int nKeys = keys.size();
        String[] labels = new String[nKeys + 1];
        for (int j = 1; j <= nKeys; j++) {
            labels[j] = sp.containsKey("s" + j) ? sp.get("s" + j) : "小計";
        }
        final String glabel = sp.containsKey("g") ? sp.get("g") : "合計";
        for (String name : sp.keySet()) {
            if (name.startsWith("s") && Util.digits(name.substring(1)) && Integer.parseInt(name.substring(1)) > nKeys) {
                throw HikariKitError.invalid(name, "キーの数より大きい段の見出しです", ReportErrorCodes.BAD_LEVEL_LABEL);
            }
        }
        final int w = Util.rect(rows);
        List<Integer> all = new ArrayList<Integer>(keys);
        all.addAll(sums);
        if (labelcol != null) {
            all.add(labelcol);
        }
        for (Integer c : all) {
            if (c > w) {
                throw HikariKitError.invalidMsg("列番号が列数を超えています", ReportErrorCodes.COLUMN_OUT_OF_TABLE);
            }
        }
        List<List<String>> out = new ArrayList<List<String>>();
        if (rows.isEmpty()) {
            return out;
        }
        final int nSums = sums.size();
        final int[] sc = new int[nSums];
        final BigInteger[][] xs = new BigInteger[nSums][];
        for (int si = 0; si < nSums; si++) {
            int c = sums.get(si);
            List<Dec> ps = new ArrayList<Dec>();
            for (List<String> r : rows) {
                ps.add(parseDec(r.get(c - 1)));
            }
            int s = 0;
            for (Dec d : ps) {
                s = Math.max(s, d.sc);
            }
            sc[si] = s;
            xs[si] = new BigInteger[rows.size()];
            for (int i = 0; i < ps.size(); i++) {
                xs[si][i] = rescale(ps.get(i).m, ps.get(i).sc, s);
            }
        }
        int[] lv = Util.levels(rows, keys);
        int n = rows.size();
        State st = new State(nKeys, nSums);
        for (int i = 0; i < n; i++) {
            if (i > 0 && lv[i] > 0) {
                close(st, lv[i], i - 1, single, out, rows, keys, sums, sc, labelcol, labels, glabel, w);
            }
            if (detail == 1) {
                List<String> r = new ArrayList<String>();
                r.add("D");
                r.addAll(rows.get(i));
                out.add(r);
            }
            for (int lev = 0; lev <= nKeys; lev++) {
                for (int si = 0; si < nSums; si++) {
                    st.acc[lev][si] = st.acc[lev][si].add(xs[si][i]);
                }
                st.cnt[lev]++;
            }
        }
        close(st, 1, n - 1, single, out, rows, keys, sums, sc, labelcol, labels, glabel, w);
        if (grand == 1) {
            out.add(totalRow(st, 0, n - 1, rows, keys, sums, sc, labelcol, labels, glabel, w));
        }
        return out;
    }

    /** level 段目（1〜K）の小計、0 は全体の合計の行。 */
    private static List<String> totalRow(State st, int level, int iLast, List<List<String>> rows, List<Integer> keys, List<Integer> sums,
            int[] sc, Integer labelcol, String[] labels, String glabel, int w) {
        String[] row = new String[w];
        Arrays.fill(row, "");
        for (int j = 0; j < level; j++) {
            row[keys.get(j) - 1] = rows.get(iLast).get(keys.get(j) - 1);
        }
        for (int si = 0; si < sums.size(); si++) {
            row[sums.get(si) - 1] = fmtAns(st.acc[level][si], sc[si]);
        }
        if (labelcol != null) {
            row[labelcol - 1] = level >= 1 ? labels[level] : glabel;
        }
        List<String> out = new ArrayList<String>();
        out.add(level >= 1 ? "S" + level : "G");
        out.addAll(Arrays.asList(row));
        return out;
    }

    /** levelFrom 段から K 段までの小計を（深い段から）出して、積み上げを空にする。 */
    private static void close(State st, int levelFrom, int iLast, long single, List<List<String>> out, List<List<String>> rows,
            List<Integer> keys, List<Integer> sums, int[] sc, Integer labelcol, String[] labels, String glabel, int w) {
        for (int lev = st.nKeys; lev >= levelFrom; lev--) {
            if (st.cnt[lev] >= 2 || single == 1) {
                out.add(totalRow(st, lev, iLast, rows, keys, sums, sc, labelcol, labels, glabel, w));
            }
            st.acc[lev] = zeros(st.nSums);
            st.cnt[lev] = 0;
        }
    }

    /** 各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。keys は列番号のカンマ区切り。 */
    public static List<Integer> breakLevels(List<List<String>> table, String keys) {
        try {
            return implBreakLevels(table, keys);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_BREAK_BREAK_LEVELS, new Object[] {table, keys});
        }
    }

    private static List<Integer> implBreakLevels(List<List<String>> table, String keys) {
        List<List<String>> rows = needRows(table);
        List<Integer> ks = Util.cols(keys, "keys");
        if (ks.size() > Util.KEY_MAX) {
            throw HikariKitError.invalid("keys", "キーは 8 つまでです", ReportErrorCodes.TOO_MANY_KEYS);
        }
        int w = Util.rect(rows);
        for (Integer k : ks) {
            if (k > w) {
                throw HikariKitError.invalidMsg("列番号が列数を超えています", ReportErrorCodes.COLUMN_OUT_OF_TABLE);
            }
        }
        List<Integer> out = new ArrayList<Integer>();
        for (int v : Util.levels(rows, ks)) {
            out.add(v);
        }
        return out;
    }

    /** キーが変わるたびに 0 に戻る累計。spec: keys・sum（列 1 つ）。 */
    public static List<String> runningTotal(List<List<String>> table, String spec) {
        try {
            return implRunningTotal(table, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_BREAK_RUNNING_TOTAL, new Object[] {table, spec});
        }
    }

    private static List<String> implRunningTotal(List<List<String>> table, String spec) {
        List<List<String>> rows = needRows(table);
        Map<String, String> sp = Spec.parse(spec, RUN_KNOWN, Util.NONE);
        List<Integer> keys = Util.cols(sp.containsKey("keys") ? sp.get("keys") : "", "keys");
        List<Integer> sc = Util.cols(sp.containsKey("sum") ? sp.get("sum") : "", "sum");
        if (sc.size() != 1) {
            throw HikariKitError.invalid("sum", "sum は列 1 つです", ReportErrorCodes.BAD_SUM_COUNT);
        }
        if (keys.size() > Util.KEY_MAX) {
            throw HikariKitError.invalid("keys", "キーは 8 つまでです", ReportErrorCodes.TOO_MANY_KEYS);
        }
        int w = Util.rect(rows);
        List<Integer> all = new ArrayList<Integer>(keys);
        all.addAll(sc);
        for (Integer k : all) {
            if (k > w) {
                throw HikariKitError.invalidMsg("列番号が列数を超えています", ReportErrorCodes.COLUMN_OUT_OF_TABLE);
            }
        }
        List<Dec> ps = new ArrayList<Dec>();
        for (List<String> r : rows) {
            ps.add(parseDec(r.get(sc.get(0) - 1)));
        }
        List<String> out = new ArrayList<String>(); // rows は空にならない（列番号が列数 0 を超えるので上で INVALID）
        int s = 0;
        for (Dec d : ps) {
            s = Math.max(s, d.sc);
        }
        int[] lv = Util.levels(rows, keys);
        BigInteger t = BigInteger.ZERO;
        for (int i = 0; i < ps.size(); i++) {
            BigInteger x = rescale(ps.get(i).m, ps.get(i).sc, s);
            if (lv[i] > 0) {
                t = BigInteger.ZERO;
            }
            t = t.add(x);
            out.add(fmtAns(t, s));
        }
        return out;
    }
}
