package com.mileagetechno.hikarikit.textcheck;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;

/** 文字の整え（docs/text-check.md）。空白の範囲 scope 0 空白類（U+0020・U+3000・U+00A0・タブ）・1 Unicode の White_Space 全部。 */
public final class Clean {
    private Clean() {
    }

    private static boolean isWs(int o, int scope) {
        if (scope == 0) {
            return o == 0x20 || o == 0x3000 || o == 0xA0 || o == 0x09;
        }
        return (o >= 0x09 && o <= 0x0D) || o == 0x20 || o == 0x85 || o == 0xA0 || o == 0x1680 || (o >= 0x2000 && o <= 0x200A)
                || o == 0x2028 || o == 0x2029 || o == 0x202F || o == 0x205F || o == 0x3000;
    }

    private static void scopeOk(int scope) {
        if (scope != 0 && scope != 1) {
            throw HikariKitError.invalidMsg("空白の範囲の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
    }

    /** 前後の空白を取り除く。mode 0 両端・1 前だけ・2 後ろだけ。 */
    public static String trim(String s, int scope, int mode) {
        try {
            return implTrim(s, scope, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_CLEAN_TRIM, new Object[] {s, scope, mode});
        }
    }

    private static String implTrim(String s, int scope, int mode) {
        scopeOk(scope);
        if (mode < 0 || mode > 2) {
            throw HikariKitError.invalidMsg("取り除く側の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        int[] c = s.codePoints().toArray();
        int a = 0;
        int b = c.length;
        if (mode == 0 || mode == 1) {
            while (a < b && isWs(c[a], scope)) {
                a++;
            }
        }
        if (mode == 0 || mode == 2) {
            while (b > a && isWs(c[b - 1], scope)) {
                b--;
            }
        }
        return new String(c, a, b - a);
    }

    /** 空白の並びを 1 つにする。keep 0 半角空白にする・1 並びの最初の文字を残す。 */
    public static String squeezeSpaces(String s, int scope, int keep) {
        try {
            return implSqueezeSpaces(s, scope, keep);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_CLEAN_SQUEEZE_SPACES, new Object[] {s, scope, keep});
        }
    }

    private static String implSqueezeSpaces(String s, int scope, int keep) {
        scopeOk(scope);
        if (keep != 0 && keep != 1) {
            throw HikariKitError.invalidMsg("残し方の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        int[] c = s.codePoints().toArray();
        StringBuilder out = new StringBuilder(s.length());
        int i = 0;
        while (i < c.length) {
            if (isWs(c[i], scope)) {
                int j = i;
                while (j < c.length && isWs(c[j], scope)) {
                    j++;
                }
                out.appendCodePoint(keep == 0 ? ' ' : c[i]);
                i = j;
            } else {
                out.appendCodePoint(c[i]);
                i++;
            }
        }
        return out.toString();
    }

    /** CRLF・LF・CR を style（0 CRLF・1 LF・2 CR）にそろえる。U+2028・U+0085・VT・FF は改行として扱わない。 */
    public static String normalizeNewline(String s, int style) {
        try {
            return implNormalizeNewline(s, style);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_CLEAN_NORMALIZE_NEWLINE, new Object[] {s, style});
        }
    }

    private static String implNormalizeNewline(String s, int style) {
        if (style < 0 || style > 2) {
            throw HikariKitError.invalidMsg("改行の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        String nl = style == 0 ? "\r\n" : style == 1 ? "\n" : "\r";
        StringBuilder out = new StringBuilder(s.length());
        int i = 0;
        while (i < s.length()) {
            char c = s.charAt(i);
            if (c == '\r') {
                out.append(nl);
                i += (i + 1 < s.length() && s.charAt(i + 1) == '\n') ? 2 : 1;
            } else if (c == '\n') {
                out.append(nl);
                i++;
            } else {
                out.append(c);
                i++;
            }
        }
        return out.toString();
    }

    /** 先頭が U+FEFF か。 */
    public static boolean hasBom(String s) {
        return !s.isEmpty() && s.charAt(0) == '﻿';
    }

    /** 先頭の U+FEFF を 1 つだけ取り除く。 */
    public static String stripBom(String s) {
        return hasBom(s) ? s.substring(1) : s;
    }

    /** 先頭が U+FEFF でなければ付ける。 */
    public static String addBom(String s) {
        return hasBom(s) ? s : "﻿" + s;
    }

    /** {@link Kind#findControl} と同じ種類の文字を取り除く。 */
    public static String removeControl(String s, int flags) {
        try {
            return implRemoveControl(s, flags);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_CLEAN_REMOVE_CONTROL, new Object[] {s, flags});
        }
    }

    private static String implRemoveControl(String s, int flags) {
        if (flags < 0 || flags > 15) {
            throw HikariKitError.invalidMsg("flags が不正です", TextCheckErrorCodes.BAD_FLAGS);
        }
        StringBuilder out = new StringBuilder(s.length());
        int i = 0;
        while (i < s.length()) {
            int cp = s.codePointAt(i);
            i += Character.charCount(cp);
            if (!Kind.isCtl(cp, flags)) {
                out.appendCodePoint(cp);
            }
        }
        return out.toString();
    }
}
