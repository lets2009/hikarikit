package com.mileagetechno.hikarikit.encoding;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.HashMap;
import java.util.Map;

/** 外字の置き換え表（{@code U+XXXX=U+YYYY,U+ZZZZ;…}）の読み取り。 */
final class ReplaceMap {
    private ReplaceMap() {
    }

    /** 置き換え表の項目数の上限。 */
    static final int MAX_MAP = 10000;

    static boolean isHex(char c) {
        return (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F');
    }

    /** {@code U+} と 16 進 4〜6 桁（サロゲートと U+10FFFF 超は不可）。誤りは -1。 */
    private static int parseU(String tok) {
        if (!tok.startsWith("U+")) {
            return -1;
        }
        String h = tok.substring(2);
        if (h.length() < 4 || h.length() > 6) {
            return -1;
        }
        for (int i = 0; i < h.length(); i++) {
            if (!isHex(h.charAt(i))) {
                return -1;
            }
        }
        int v = Integer.parseInt(h, 16);
        if (v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF)) {
            return -1;
        }
        return v;
    }

    /** 置き換え表 → {元の 1 文字: 置き換えの文字（コードポイントの並び）}。誤りは !INVALID@map:何番目（1 始まり）。 */
    static Map<Integer, int[]> parse(String m) {
        Map<Integer, int[]> out = new HashMap<Integer, int[]>();
        if (m.isEmpty()) {
            return out;
        }
        String[] items = m.split(";", -1);
        if (items.length > MAX_MAP) {
            throw HikariKitError.range("置き換え表の項目が多すぎます", EncodingErrorCodes.TABLE_TOO_LARGE);
        }
        for (int n = 1; n <= items.length; n++) {
            String item = items[n - 1];
            String where = "map:" + n;
            int eq = item.indexOf('=');
            if (eq < 0) {
                throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_REPLACE_TABLE);
            }
            int src = parseU(item.substring(0, eq));
            if (src < 0) {
                throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_REPLACE_TABLE);
            }
            String right = item.substring(eq + 1);
            int[] dst = new int[0];
            if (!right.isEmpty()) {
                String[] toks = right.split(",", -1);
                dst = new int[toks.length];
                for (int k = 0; k < toks.length; k++) {
                    int v = parseU(toks[k]);
                    if (v < 0) {
                        throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_REPLACE_TABLE);
                    }
                    dst[k] = v;
                }
            }
            if (dst.length > 8 || out.containsKey(Integer.valueOf(src))) {
                throw HikariKitError.invalid(where, "不正な値です", EncodingErrorCodes.BAD_REPLACE_TABLE);
            }
            out.put(Integer.valueOf(src), dst);
        }
        return out;
    }
}
