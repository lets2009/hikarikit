package com.mileagetechno.hikarikit.csv;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.ArrayList;
import java.util.List;

/**
 * 項目と 1 件（1 行）の読み書き。区切り delim: 0 {@code ,}・1 タブ・2 {@code ;}・3 {@code |}。
 * quote の mode: 0 必要なときだけ囲む（Excel と同じ）・1 すべて囲む・2 数字だけと空の項目以外を囲む。
 */
public final class Line {
    private Line() {
    }

    /** 項目を書く（区切り・{@code "}・CR・LF を含むときは {@code "} で囲み、中の {@code "} は 2 つにする）。 */
    public static String quoteField(String s, int delim, int mode) {
        try {
            return implQuoteField(s, delim, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_LINE_QUOTE_FIELD, new Object[] {s, delim, mode});
        }
    }

    private static String implQuoteField(String s, int delim, int mode) {
        return Fmt.quote(s, Fmt.delim(delim), mode);
    }

    /** 表計算で式として実行されうる先頭（{@code = + - @} タブ CR）の前に {@code '} を付ける。allowNumbers なら {@code -12.5} のような数はそのまま。 */
    public static String neutralizeFormula(String s, boolean allowNumbers) {
        if (!s.isEmpty() && "=+-@\t\r".indexOf(s.charAt(0)) >= 0) {
            if (allowNumbers && Fmt.isPlainNumber(s)) {
                return s;
            }
            return "'" + s;
        }
        return s;
    }

    /** 1 件の CSV 文字列 → 1 行だけの表。ちょうど 1 件でなければ !PARSE。 */
    public static List<List<String>> parseRecord(String text, int delim) {
        try {
            return implParseRecord(text, delim);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_LINE_PARSE_RECORD, new Object[] {text, delim});
        }
    }

    private static List<List<String>> implParseRecord(String text, int delim) {
        char d = Fmt.delim(delim);
        List<List<String>> recs = Fmt.parseRecords(text, d);
        if (recs.size() != 1) {
            throw HikariKitError.parse("1 件ではありません", null, CsvErrorCodes.NOT_ONE_RECORD);
        }
        return recs;
    }

    /** 1 行だけの表 → 1 件の CSV 文字列（行が 1 つでなければ !INVALID）。 */
    public static String formatRecord(List<List<String>> table, int delim, int mode) {
        try {
            return implFormatRecord(table, delim, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_LINE_FORMAT_RECORD, new Object[] {table, delim, mode});
        }
    }

    private static String implFormatRecord(List<List<String>> table, int delim, int mode) {
        char d = Fmt.delim(delim);
        if (table.size() != 1) {
            throw HikariKitError.invalidMsg("1 行ではありません", CsvErrorCodes.NOT_ONE_ROW);
        }
        return joinRow(table.get(0), d, mode);
    }

    static String joinRow(List<String> row, char d, int mode) {
        List<String> q = new ArrayList<String>(row.size());
        for (String c : row) {
            q.add(Fmt.quote(c, d, mode));
        }
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < q.size(); i++) {
            if (i > 0) {
                sb.append(d);
            }
            sb.append(q.get(i));
        }
        return sb.toString();
    }
}
