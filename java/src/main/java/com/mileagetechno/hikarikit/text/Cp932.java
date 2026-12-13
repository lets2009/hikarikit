package com.mileagetechno.hikarikit.text;

import java.util.Base64;

/**
 * CP932（Windows の Shift_JIS）で表せない文字の検出。
 *
 * <p>「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
 * 〜（波ダッシュ U+301C）や −（マイナス U+2212）は Shift_JIS に変換できるように見えて、
 * Windows で読み戻すと ～ や － に化ける。これらも「表せない」として扱い、
 * {@link #toCp932Safe(String)} で化けない字に置き換えられる。</p>
 */
public final class Cp932 {

    private static final byte[] BITS = Base64.getDecoder().decode(Cp932Table.BITS_BASE64);

    /** 化けやすい 7 文字と、その置き換え先 */
    private static final String UNSAFE = "〜−‖¢£¬—";
    private static final String SAFE = "～－∥￠￡￢―";

    private Cp932() {
    }

    /** そのコードポイントを CP932 で表せるか */
    public static boolean isCp932Char(int codePoint) {
        if (codePoint < 0 || codePoint > 0xFFFF) {
            return false;
        }
        return (BITS[codePoint >> 3] & (1 << (codePoint & 7))) != 0;
    }

    /** 全部 CP932 で表せるなら true */
    public static boolean isCp932(String s) {
        return findNonCp932(s) < 0;
    }

    /** CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1 */
    public static int findNonCp932(String s) {
        int idx = 0;
        for (int i = 0; i < s.length(); idx++) {
            int c = s.codePointAt(i);
            if (!isCp932Char(c)) {
                return idx;
            }
            i += Character.charCount(c);
        }
        return -1;
    }

    /** 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える */
    public static String toCp932Safe(String s) {
        StringBuilder sb = new StringBuilder(s.length());
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            int k = UNSAFE.indexOf(c);
            sb.append(k >= 0 ? SAFE.charAt(k) : c);
        }
        return sb.toString();
    }
}
