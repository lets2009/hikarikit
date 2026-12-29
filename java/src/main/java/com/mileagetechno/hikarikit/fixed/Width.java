package com.mileagetechno.hikarikit.fixed;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.encoding.Cp932;

/**
 * 文字列の幅（CP932 のバイト数。全角＝2・半角＝1）。{@code other} は CP932 に無い文字の扱い:
 * 0 エラー（!INVALID@位置）・1 1 バイトと数える・2 2 バイトと数える。
 */
public final class Width {
    private Width() {
    }

    /** 幅・レコードの長さの上限（バイト）。 */
    static final int MAX_WIDTH = 100000;

    /** 1 文字の幅。pos は文字の位置。 */
    static int w(int cp, int other, int pos) {
        int w = Cp932.charWidth(cp);
        if (w < 0) {
            if (other == 0) {
                throw HikariKitError.invalid(Integer.toString(pos), "不正な値です", FixedErrorCodes.CHAR_NOT_IN_CP932);
            }
            return other;
        }
        return w;
    }

    static void otherOk(int other) {
        if (other < 0 || other > 2) {
            throw HikariKitError.invalidMsg("CP932 に無い文字の扱いが不正です", ComErrorCodes.BAD_ENUM);
        }
    }

    static void widthArg(long width) {
        if (width < 0) {
            throw HikariKitError.invalidMsg("幅が負です", FixedErrorCodes.BAD_WIDTH);
        }
        if (width > MAX_WIDTH) {
            throw HikariKitError.range("幅が大きすぎます", FixedErrorCodes.WIDTH_TOO_LARGE);
        }
    }

    static long byteLen(String s, int other) {
        long tot = 0;
        int i = 0;
        int pos = 0;
        while (i < s.length()) {
            int cp = s.codePointAt(i);
            i += Character.charCount(cp);
            tot += w(cp, other, pos);
            pos++;
        }
        return tot;
    }

    static String truncateTo(String s, long width, int other) {
        long tot = 0;
        int i = 0;
        int pos = 0;
        while (i < s.length()) {
            int cp = s.codePointAt(i);
            int w = w(cp, other, pos);
            if (tot + w > width) {
                return s.substring(0, i);
            }
            tot += w;
            i += Character.charCount(cp);
            pos++;
        }
        return s;
    }

    /** CP932 に直したときのバイト数（表示幅も同じ）。 */
    public static long byteLength(String s, int other) {
        try {
            return implByteLength(s, other);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_WIDTH_BYTE_LENGTH, new Object[] {s, other});
        }
    }

    private static long implByteLength(String s, int other) {
        otherOk(other);
        return byteLen(s, other);
    }

    /** width バイトに収まるか。width が負は !INVALID・100000 超は !RANGE。 */
    public static boolean fits(String s, long width, int other) {
        try {
            return implFits(s, width, other);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_WIDTH_FITS, new Object[] {s, width, other});
        }
    }

    private static boolean implFits(String s, long width, int other) {
        otherOk(other);
        widthArg(width);
        return byteLen(s, other) <= width;
    }

    /** width バイトに収まる先頭の部分（全角を半分に切らない）。 */
    public static String truncate(String s, long width, int other) {
        try {
            return implTruncate(s, width, other);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_WIDTH_TRUNCATE, new Object[] {s, width, other});
        }
    }

    private static String implTruncate(String s, long width, int other) {
        otherOk(other);
        widthArg(width);
        return truncateTo(s, width, other);
    }
}
