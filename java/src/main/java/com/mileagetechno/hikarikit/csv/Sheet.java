package com.mileagetechno.hikarikit.csv;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.ArrayList;
import java.util.List;

/** CSV 全体の読み書き。 */
public final class Sheet {
    private Sheet() {
    }

    /** CSV 全体 → 表。bom が true なら先頭の BOM を読み飛ばす。閉じていない引用符などは !PARSE。件数が 1,000,000 超は !RANGE。 */
    public static List<List<String>> parse(String text, int delim, boolean bom) {
        try {
            return implParse(text, delim, bom);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_SHEET_PARSE, new Object[] {text, delim, bom});
        }
    }

    private static List<List<String>> implParse(String text, int delim, boolean bom) {
        return Fmt.sheetParse(text, delim, bom);
    }

    /** 表 → CSV 全体。newline 0 CRLF・1 LF・2 CR。flags 1 先頭に BOM・2 最後の行にも改行（0〜3）。 */
    public static String format(List<List<String>> table, int delim, int newline, int mode, int flags) {
        try {
            return implFormat(table, delim, newline, mode, flags);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_SHEET_FORMAT, new Object[] {table, delim, newline, mode, flags});
        }
    }

    private static String implFormat(List<List<String>> table, int delim, int newline, int mode, int flags) {
        char d = Fmt.delim(delim);
        if (newline < 0 || newline > 2) {
            throw HikariKitError.invalidMsg("改行の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        if (flags < 0 || flags > 3) {
            throw HikariKitError.invalidMsg("flags が不正です", CsvErrorCodes.BAD_FLAGS);
        }
        String nl = newline == 0 ? "\r\n" : newline == 1 ? "\n" : "\r";
        StringBuilder sb = new StringBuilder();
        if ((flags & 1) != 0) {
            sb.append(Fmt.BOM);
        }
        for (int i = 0; i < table.size(); i++) {
            if (i > 0) {
                sb.append(nl);
            }
            sb.append(Line.joinRow(table.get(i), d, mode));
        }
        if ((flags & 2) != 0 && !table.isEmpty()) {
            sb.append(nl);
        }
        return sb.toString();
    }

    /** 区切り（0〜3）を推定する（引用符の外の、最初の行で数えた個数が最大のもの。同数は番号の小さい方）。 */
    public static int detectDelimiter(String text) {
        if (text.startsWith(Fmt.BOM)) {
            text = text.substring(1);
        }
        int[] counts = new int[4];
        char[] ds = {',', '\t', ';', '|'};
        boolean inq = false;
        int i = 0;
        while (i < text.length()) {
            char c = text.charAt(i);
            if (c == '"') {
                if (inq && i + 1 < text.length() && text.charAt(i + 1) == '"') {
                    i += 2;
                    continue;
                }
                inq = !inq;
            } else if (!inq) {
                if (c == '\r' || c == '\n') {
                    if (counts[0] + counts[1] + counts[2] + counts[3] > 0) {
                        break;
                    }
                } else {
                    for (int k = 0; k < 4; k++) {
                        if (c == ds[k]) {
                            counts[k]++;
                        }
                    }
                }
            }
            i++;
        }
        int best = 0;
        int bc = counts[0];
        for (int k = 1; k < 4; k++) {
            if (counts[k] > bc) {
                best = k;
                bc = counts[k];
            }
        }
        return best;
    }

    /** 件数（BOM は読み飛ばす）。 */
    public static long recordCount(String text, int delim) {
        try {
            return implRecordCount(text, delim);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_SHEET_RECORD_COUNT, new Object[] {text, delim});
        }
    }

    private static long implRecordCount(String text, int delim) {
        return Fmt.sheetParse(text, delim, true).size();
    }

    /** 各行の項目の数。 */
    public static List<Integer> columnCounts(String text, int delim) {
        try {
            return implColumnCounts(text, delim);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_SHEET_COLUMN_COUNTS, new Object[] {text, delim});
        }
    }

    private static List<Integer> implColumnCounts(String text, int delim) {
        List<List<String>> recs = Fmt.sheetParse(text, delim, true);
        List<Integer> out = new ArrayList<Integer>(recs.size());
        for (List<String> r : recs) {
            out.add(Integer.valueOf(r.size()));
        }
        return out;
    }

    /** 項目の数が違う最初の行（1 始まり）。全部同じなら 0。expected 0 は 1 行目に合わせる。負は !INVALID。 */
    public static long checkColumns(String text, int delim, long expected) {
        try {
            return implCheckColumns(text, delim, expected);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_SHEET_CHECK_COLUMNS, new Object[] {text, delim, expected});
        }
    }

    private static long implCheckColumns(String text, int delim, long expected) {
        if (expected < 0) {
            throw HikariKitError.invalidMsg("項目の数が負です", CsvErrorCodes.NEGATIVE_COLUMN_COUNT);
        }
        List<Integer> counts = columnCounts(text, delim);
        if (counts.isEmpty()) {
            return 0;
        }
        long want = expected == 0 ? counts.get(0).longValue() : expected;
        for (int i = 0; i < counts.size(); i++) {
            if (counts.get(i).longValue() != want) {
                return i + 1;
            }
        }
        return 0;
    }

    /** row 行目（1 始まり）・col 列目の項目。範囲の外は null（実行役では !NULL）。row・col が 1 未満は !INVALID。 */
    public static String getCell(String text, int delim, long row, long col) {
        try {
            return implGetCell(text, delim, row, col);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_SHEET_GET_CELL, new Object[] {text, delim, row, col});
        }
    }

    private static String implGetCell(String text, int delim, long row, long col) {
        if (row < 1 || col < 1) {
            throw HikariKitError.invalidMsg("行・列は 1 以上です", CsvErrorCodes.ROW_COL_TOO_SMALL);
        }
        List<List<String>> recs = Fmt.sheetParse(text, delim, true);
        if (row > recs.size() || col > recs.get((int) (row - 1)).size()) {
            return null;
        }
        return recs.get((int) (row - 1)).get((int) (col - 1));
    }
}
