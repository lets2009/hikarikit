package com.mileagetechno.hikarikit.encoding;

import com.mileagetechno.hikarikit.ComErrorDetail;
import java.util.Map;

/** 外字の置き換え表の適用。 */
public final class Convert {
    private Convert() {
    }

    /**
     * 置き換え表（{@code U+301C=U+FF5E} を {@code ;} でつなぐ。右が空なら削除）を 1 回だけ適用する。
     * 置き換えた結果は再び置き換えない。誤りは !INVALID@map:何番目。
     */
    public static String applyReplaceTable(String s, String replaceMap) {
        try {
            return implApplyReplaceTable(s, replaceMap);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CONVERT_APPLY_REPLACE_TABLE, new Object[] {s, replaceMap});
        }
    }

    private static String implApplyReplaceTable(String s, String replaceMap) {
        Map<Integer, int[]> mp = ReplaceMap.parse(replaceMap);
        StringBuilder sb = new StringBuilder(s.length());
        int i = 0;
        while (i < s.length()) {
            int cp = s.codePointAt(i);
            i += Character.charCount(cp);
            int[] r = mp.isEmpty() ? null : mp.get(Integer.valueOf(cp));
            if (r == null) {
                sb.appendCodePoint(cp);
            } else {
                for (int rc : r) {
                    sb.appendCodePoint(rc);
                }
            }
        }
        return sb.toString();
    }
}
