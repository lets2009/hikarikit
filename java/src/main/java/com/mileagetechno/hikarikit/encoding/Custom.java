package com.mileagetechno.hikarikit.encoding;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * 利用者の変換表（JEF・KEIS・JIPS などを利用者が渡す）。書き方:
 * {@code so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1}。
 * {@code s:} は 1 バイト・{@code d:} は 2 バイト。{@code |1} は Unicode→バイトだけ・{@code |3} はバイト→Unicode だけ（省略は往復）。
 * 誤りは !INVALID@table:何番目。
 */
public final class Custom {
    private Custom() {
    }

    /** 項目数の上限。 */
    private static final int MAX_TABLE = 100000;

    private static int hex(String tok, int n) {
        if (tok.length() != n) {
            return -1;
        }
        for (int i = 0; i < tok.length(); i++) {
            if (!ReplaceMap.isHex(tok.charAt(i))) {
                return -1;
            }
        }
        return Integer.parseInt(tok, 16);
    }

    private static TableCodec parse(String table) {
        String[] items = table.isEmpty() ? new String[0] : table.split(";", -1);
        if (items.length > MAX_TABLE) {
            throw HikariKitError.range("変換表の項目が多すぎます", EncodingErrorCodes.TABLE_TOO_LARGE);
        }
        int so = -1;
        int si = -1;
        boolean soSet = false;
        boolean siSet = false;
        List<TableCodec.Entry> sent = new ArrayList<TableCodec.Entry>();
        List<TableCodec.Entry> dent = new ArrayList<TableCodec.Entry>();
        Set<Integer> seenS = new HashSet<Integer>();
        Set<Integer> seenD = new HashSet<Integer>();
        for (int n = 1; n <= items.length; n++) {
            String item = items[n - 1];
            String where = "table:" + n;
            if (item.startsWith("so=") || item.startsWith("si=")) {
                int v = hex(item.substring(3), 2);
                if (v < 0) {
                    throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE);
                }
                if (item.charAt(1) == 'o') {
                    if (soSet) {
                        throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE);
                    }
                    so = v;
                    soSet = true;
                } else {
                    if (siSet) {
                        throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE);
                    }
                    si = v;
                    siSet = true;
                }
                continue;
            }
            if (item.length() < 3 || item.charAt(1) != ':' || (item.charAt(0) != 's' && item.charAt(0) != 'd')
                    || item.indexOf('=') < 0) {
                throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE);
            }
            boolean single = item.charAt(0) == 's';
            String body = item.substring(2);
            int eq = body.indexOf('=');
            String left = body.substring(0, eq);
            String right = body.substring(eq + 1);
            int flag = 0;
            int bar = right.indexOf('|');
            if (bar >= 0) {
                String fl = right.substring(bar + 1);
                right = right.substring(0, bar);
                if (!fl.equals("0") && !fl.equals("1") && !fl.equals("3")) {
                    throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE);
                }
                flag = Integer.parseInt(fl);
            }
            int code = hex(left, single ? 2 : 4);
            if (code < 0 || !right.startsWith("U+")) {
                throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE);
            }
            String[] hs = right.substring(2).split("\\+", -1);
            int[] cps = new int[hs.length];
            for (int k = 0; k < hs.length; k++) {
                String h = hs[k];
                int v = h.length() >= 4 && h.length() <= 6 ? hex(h, h.length()) : -1;
                if (v < 0 || v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF)) {
                    throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE);
                }
                cps[k] = v;
            }
            if (cps.length > 2) {
                throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE);
            }
            Set<Integer> seen = single ? seenS : seenD;
            if (flag == 0 || flag == 3) {
                if (seen.contains(Integer.valueOf(code))) {
                    throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE);
                }
                seen.add(Integer.valueOf(code));
            }
            (single ? sent : dent).add(new TableCodec.Entry(code, cps, flag));
        }
        if (soSet != siSet || (soSet && so == si)) {
            throw HikariKitError.invalid("table:so", "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE);
        }
        Set<Integer> sbytes = new HashSet<Integer>();
        for (TableCodec.Entry e : sent) {
            sbytes.add(Integer.valueOf(e.code));
        }
        if (soSet && (sbytes.contains(Integer.valueOf(so)) || sbytes.contains(Integer.valueOf(si)))) {
            throw HikariKitError.invalid("table:so", "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE);
        }
        if (!soSet) {
            for (TableCodec.Entry e : dent) {
                if (sbytes.contains(Integer.valueOf(e.code >> 8))) {
                    throw HikariKitError.invalid("table:lead", "不正な値です", EncodingErrorCodes.BAD_CONVERSION_TABLE);
                }
            }
        }
        return new TableCodec(sent, dent, soSet ? so : -1, siSet ? si : -1);
    }

    /** 表を読んで検査し、変換の項目数（so・si を除く）を返す。 */
    public static long checkTable(String table) {
        try {
            return implCheckTable(table);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CUSTOM_CHECK_TABLE, new Object[] {table});
        }
    }

    private static long implCheckTable(String table) {
        parse(table);
        long cnt = 0;
        if (!table.isEmpty()) {
            for (String it : table.split(";", -1)) {
                if (!it.startsWith("so=") && !it.startsWith("si=")) {
                    cnt++;
                }
            }
        }
        return cnt;
    }

    /**
     * 文字列 → バイト列。
     *
     * @param onError 0 エラー・1 代わりの文字（3F）・2 読み飛ばす
     */
    public static byte[] encode(String s, String table, int onError) {
        try {
            return implEncode(s, table, onError);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CUSTOM_ENCODE, new Object[] {s, table, onError});
        }
    }

    private static byte[] implEncode(String s, String table, int onError) {
        TableCodec c = parse(table);
        if (onError < 0 || onError > 2) {
            throw HikariKitError.invalidMsg("変換できない文字の扱いが不正です", ComErrorCodes.BAD_ENUM);
        }
        return c.encode(s.codePoints().toArray(), onError);
    }

    /**
     * バイト列 → 文字列。
     *
     * @param onError 0 エラー・1 U+FFFD・2 読み飛ばす
     */
    public static String decode(byte[] data, String table, int onError) {
        try {
            return implDecode(data, table, onError);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CUSTOM_DECODE, new Object[] {data, table, onError});
        }
    }

    private static String implDecode(byte[] data, String table, int onError) {
        TableCodec c = parse(table);
        if (onError < 0 || onError > 2) {
            throw HikariKitError.invalidMsg("読めないバイトの扱いが不正です", ComErrorCodes.BAD_ENUM);
        }
        return c.decode(data, onError);
    }
}
