package com.mileagetechno.hikarikit.report;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.ArrayList;
import java.util.List;

/** 帳票の組み立ての内部の部品（列番号の読み取り・表の形・切れ目の段）。 */
final class Util {
    private Util() {
    }

    static final List<String> NONE = new ArrayList<String>();
    static final int KEY_MAX = 8;
    static final int PER_PAGE_MAX = 1000;

    static boolean digits(String s) {
        if (s.isEmpty()) {
            return false;
        }
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c < '0' || c > '9') {
                return false;
            }
        }
        return true;
    }

    /** Python の {@code str.split(",")} と同じ（末尾の空も残す）。 */
    static List<String> split(String s, char sep) {
        List<String> out = new ArrayList<String>();
        int st = 0;
        while (true) {
            int i = s.indexOf(sep, st);
            if (i < 0) {
                out.add(s.substring(st));
                return out;
            }
            out.add(s.substring(st, i));
            st = i + 1;
        }
    }

    /** {@code 1,2,3}（1 始まりの列番号）→ リスト。重複・0・形の誤りは INVALID@what。 */
    static List<Integer> cols(String s, String what) {
        List<Integer> out = new ArrayList<Integer>();
        if (s.isEmpty()) {
            return out;
        }
        for (String p : split(s, ',')) {
            if (!digits(p) || p.length() > 4 || Integer.parseInt(p) < 1) {
                throw HikariKitError.invalid(what, "列番号が不正です", ReportErrorCodes.BAD_COLUMN_LIST);
            }
            Integer v = Integer.valueOf(p);
            if (out.contains(v)) {
                throw HikariKitError.invalid(what, "列番号が重複しています", ReportErrorCodes.BAD_COLUMN_LIST);
            }
            out.add(v);
        }
        return out;
    }

    /** 全部の行の列数が同じであること（列数を返す）。 */
    static int rect(List<List<String>> rows) {
        if (rows.isEmpty()) {
            return 0;
        }
        int w = rows.get(0).size();
        for (List<String> r : rows) {
            if (r.size() != w) {
                throw HikariKitError.invalidMsg("行の列数がそろっていません", ReportErrorCodes.RAGGED_ROWS);
            }
        }
        if (w < 1) {
            throw HikariKitError.invalidMsg("列がありません", ReportErrorCodes.NO_COLUMNS);
        }
        return w;
    }

    /** 各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0。 */
    static int[] levels(List<List<String>> rows, List<Integer> keys) {
        int[] out = new int[rows.size()];
        for (int i = 1; i < rows.size(); i++) {
            List<String> r = rows.get(i);
            List<String> p = rows.get(i - 1);
            for (int j = 0; j < keys.size(); j++) {
                int k = keys.get(j) - 1;
                if (!r.get(k).equals(p.get(k))) {
                    out[i] = j + 1;
                    break;
                }
            }
        }
        return out;
    }
}
