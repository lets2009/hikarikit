package com.mileagetechno.hikarikit.fixed;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.encoding.Cp932;

/** 埋め。overflow は幅を超えたときの扱い: 0 !RANGE・1 切り詰める。 */
public final class Pad {
    private Pad() {
    }

    private static int fillWidth(String fill) {
        if (fill.codePointCount(0, fill.length()) != 1) {
            throw HikariKitError.invalidMsg("埋め文字は 1 文字です", FixedErrorCodes.BAD_FILL_LENGTH);
        }
        int w = Cp932.charWidth(fill.codePointAt(0));
        if (w < 0) {
            throw HikariKitError.invalidMsg("埋め文字が CP932 に無い文字です", FixedErrorCodes.FILL_NOT_IN_CP932);
        }
        return w;
    }

    private static String pad(String s, long width, String fill, int overflow, int other, boolean left) {
        Width.otherOk(other);
        Width.widthArg(width);
        if (overflow != 0 && overflow != 1) {
            throw HikariKitError.invalidMsg("あふれたときの扱いが不正です", ComErrorCodes.BAD_ENUM);
        }
        int fw = fillWidth(fill);
        long n = Width.byteLen(s, other);
        if (n > width) {
            if (overflow == 0) {
                throw HikariKitError.range("幅を超えています", FixedErrorCodes.VALUE_TOO_LONG);
            }
            s = Width.truncateTo(s, width, other);
            n = Width.byteLen(s, other);
        }
        long rem = width - n;
        StringBuilder pad = new StringBuilder();
        for (long k = 0; k < rem / fw; k++) {
            pad.append(fill);
        }
        if (rem % fw != 0) {
            pad.append(' '); // 全角の埋め文字で 1 バイト余るときは半角空白 1 つ
        }
        return left ? pad + s : s + pad;
    }

    /** 左に寄せて右を fill で埋める（幅は CP932 のバイト）。全角の fill で 1 バイト余れば、末尾に半角空白を足す。 */
    public static String ljust(String s, long width, String fill, int overflow, int other) {
        try {
            return implLjust(s, width, fill, overflow, other);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_PAD_LJUST, new Object[] {s, width, fill, overflow, other});
        }
    }

    private static String implLjust(String s, long width, String fill, int overflow, int other) {
        return pad(s, width, fill, overflow, other, false);
    }

    /** 右に寄せて左を fill で埋める。全角の fill で 1 バイト余れば、先頭に半角空白を足す。 */
    public static String rjust(String s, long width, String fill, int overflow, int other) {
        try {
            return implRjust(s, width, fill, overflow, other);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_PAD_RJUST, new Object[] {s, width, fill, overflow, other});
        }
    }

    private static String implRjust(String s, long width, String fill, int overflow, int other) {
        return pad(s, width, fill, overflow, other, true);
    }

    /** 数を width 桁に 0 埋め。sign 0 負の数は !INVALID・1 先頭に - を付ける（- も 1 桁に数える）。width が 1 未満は !INVALID。 */
    public static String zeroPad(long n, long width, int sign) {
        try {
            return implZeroPad(n, width, sign);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_PAD_ZERO_PAD, new Object[] {n, width, sign});
        }
    }

    private static String implZeroPad(long n, long width, int sign) {
        Width.widthArg(width);
        if (sign != 0 && sign != 1) {
            throw HikariKitError.invalidMsg("符号の扱いが不正です", ComErrorCodes.BAD_ENUM);
        }
        if (width < 1) {
            throw HikariKitError.invalidMsg("幅は 1 以上です", FixedErrorCodes.BAD_WIDTH);
        }
        int w = (int) width;
        String d = Long.toString(n);
        boolean neg = n < 0;
        if (neg) {
            if (sign == 0) {
                throw HikariKitError.invalidMsg("負の数です", FixedErrorCodes.NEGATIVE_NOT_ALLOWED);
            }
            d = d.substring(1);
        }
        int need = d.length() + (neg ? 1 : 0);
        if (need > w) {
            throw HikariKitError.range("桁があふれます", FixedErrorCodes.DIGITS_OVERFLOW);
        }
        StringBuilder sb = new StringBuilder(w);
        if (neg) {
            sb.append('-');
        }
        for (int k = need; k < w; k++) {
            sb.append('0');
        }
        return sb.append(d).toString();
    }
}
