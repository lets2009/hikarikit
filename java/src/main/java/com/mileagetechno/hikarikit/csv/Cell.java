package com.mileagetechno.hikarikit.csv;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;

/** Excel の列名（A〜XFD）・セル番地（{@code B2}・{@code $B$2}）・範囲（{@code A1:C3}）。列は 1〜16384、行は 1〜1048576。 */
public final class Cell {
    private Cell() {
    }

    private static boolean isAsciiLetter(char c) {
        return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z');
    }

    /** ASCII の英字だけの列名 → 列番号。XFD を超えたら途中で打ち切って !RANGE。 */
    private static int colNum(String letters) {
        int v = 0;
        for (int i = 0; i < letters.length(); i++) {
            char c = letters.charAt(i);
            int d = c >= 'a' ? c - 'a' + 1 : c - 'A' + 1;
            v = v * 26 + d;
            if (v > Fmt.MAX_COL) {
                throw HikariKitError.range("列が XFD を超えています", CsvErrorCodes.COLUMN_BEYOND_XFD);
            }
        }
        return v;
    }

    private static String colName(long n) {
        if (n < 1) {
            throw HikariKitError.invalidMsg("列番号は 1 以上です", CsvErrorCodes.COLUMN_NUMBER_TOO_SMALL);
        }
        if (n > Fmt.MAX_COL) {
            throw HikariKitError.range("列番号が 16384 を超えています", CsvErrorCodes.COLUMN_BEYOND_XFD);
        }
        StringBuilder sb = new StringBuilder();
        int v = (int) n;
        while (v > 0) {
            sb.append((char) (65 + (v - 1) % 26));
            v = (v - 1) / 26;
        }
        return sb.reverse().toString();
    }

    /** セル番地 → {列, 行}。 */
    private static int[] refOf(String s) {
        int i = s.startsWith("$") ? 1 : 0;
        int j = i;
        while (j < s.length() && isAsciiLetter(s.charAt(j))) {
            j++;
        }
        String letters = s.substring(i, j);
        if (letters.isEmpty()) {
            throw HikariKitError.invalidMsg("列の英字がありません", CsvErrorCodes.BAD_COLUMN_NAME);
        }
        if (j < s.length() && s.charAt(j) == '$') {
            j++;
        }
        String digits = s.substring(j);
        if (!Fmt.digits(digits) || digits.charAt(0) == '0') {
            throw HikariKitError.invalidMsg("行番号が不正です", CsvErrorCodes.BAD_ROW_NUMBER);
        }
        int col = colNum(letters);
        if (digits.length() > 7 || Integer.parseInt(digits) > Fmt.MAX_ROW) {
            throw HikariKitError.range("行が 1048576 を超えています", CsvErrorCodes.ROW_BEYOND_LIMIT);
        }
        return new int[] {col, Integer.parseInt(digits)};
    }

    /** 列名 → 列番号（A=1・XFD=16384。大文字小文字は区別しない）。英字以外・空は !INVALID・XFD を超えると !RANGE。 */
    public static int columnToNumber(String letters) {
        try {
            return implColumnToNumber(letters);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_CELL_COLUMN_TO_NUMBER, new Object[] {letters});
        }
    }

    private static int implColumnToNumber(String letters) {
        if (letters.isEmpty()) {
            throw HikariKitError.invalidMsg("列名ではありません", CsvErrorCodes.BAD_COLUMN_NAME);
        }
        for (int i = 0; i < letters.length(); i++) {
            if (!isAsciiLetter(letters.charAt(i))) {
                throw HikariKitError.invalidMsg("列名ではありません", CsvErrorCodes.BAD_COLUMN_NAME);
            }
        }
        return colNum(letters);
    }

    /** 列番号 → 列名。1 未満は !INVALID・16384 超は !RANGE。 */
    public static String numberToColumn(long n) {
        try {
            return implNumberToColumn(n);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_CELL_NUMBER_TO_COLUMN, new Object[] {n});
        }
    }

    private static String implNumberToColumn(long n) {
        return colName(n);
    }

    /** セル番地（{@code B2}・{@code $B$2}・{@code $B2}・{@code B$2}）→ {列番号, 行番号}。 */
    public static int[] parseRef(String ref) {
        try {
            return implParseRef(ref);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_CELL_PARSE_REF, new Object[] {ref});
        }
    }

    private static int[] implParseRef(String ref) {
        return refOf(ref);
    }

    /** 列番号・行番号 → セル番地。absolute 0 {@code B2}・1 {@code $B$2}・2 {@code $B2}・3 {@code B$2}。 */
    public static String formatRef(long col, long row, int absolute) {
        try {
            return implFormatRef(col, row, absolute);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_CELL_FORMAT_REF, new Object[] {col, row, absolute});
        }
    }

    private static String implFormatRef(long col, long row, int absolute) {
        if (absolute < 0 || absolute > 3) {
            throw HikariKitError.invalidMsg("絶対参照の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        String name = colName(col);
        if (row < 1) {
            throw HikariKitError.invalidMsg("行番号は 1 以上です", CsvErrorCodes.BAD_ROW_NUMBER);
        }
        if (row > Fmt.MAX_ROW) {
            throw HikariKitError.range("行が 1048576 を超えています", CsvErrorCodes.ROW_BEYOND_LIMIT);
        }
        String ca = absolute == 1 || absolute == 2 ? "$" : "";
        String ra = absolute == 1 || absolute == 3 ? "$" : "";
        return ca + name + ra + row;
    }

    /** 範囲（{@code A1:C3}・1 つのセルも可）→ {左の列, 上の行, 右の列, 下の行}。逆向きは小さい順にそろえる。 */
    public static int[] parseRange(String ref) {
        try {
            return implParseRange(ref);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_CELL_PARSE_RANGE, new Object[] {ref});
        }
    }

    private static int[] implParseRange(String ref) {
        int colon = ref.indexOf(':');
        if (colon >= 0 && ref.indexOf(':', colon + 1) >= 0) {
            throw HikariKitError.invalidMsg("範囲の書き方が不正です", CsvErrorCodes.BAD_RANGE);
        }
        String a = colon >= 0 ? ref.substring(0, colon) : ref;
        String b = colon >= 0 ? ref.substring(colon + 1) : ref;
        int[] p = refOf(a);
        int[] q = refOf(b);
        return new int[] {Math.min(p[0], q[0]), Math.min(p[1], q[1]), Math.max(p[0], q[0]), Math.max(p[1], q[1])};
    }
}
