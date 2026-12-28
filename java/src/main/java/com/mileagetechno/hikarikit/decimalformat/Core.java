package com.mileagetechno.hikarikit.decimalformat;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;

/** decimal_format の内部の部品（引数の確かめ・値の書き込み）。公開しない。 */
final class Core {
    private Core() {
    }

    /** 桁数（PICTURE の 9 の数）の上限。値は 64 ビットの整数に入る。 */
    static final int MAX_DIGITS = 18;
    /** パック 10 進の読み取りで受けるバイト数（31 桁＋符号）。 */
    static final int MAX_PACKED_BYTES = 16;
    /** ゾーン 10 進の読み取りで受けるバイト数。 */
    static final int MAX_ZONED_BYTES = 31;

    static void checkDigits(int digits) {
        if (digits < 1 || digits > MAX_DIGITS) {
            throw HikariKitError.invalidMsg("桁数が 1〜18 の外です", DecimalFormatErrorCodes.BAD_DIGIT_COUNT);
        }
    }

    static void checkEnum(int v, int n) {
        if (v < 0 || v >= n) {
            throw HikariKitError.invalidMsg("番号が不正です", ComErrorCodes.BAD_ENUM);
        }
    }

    static long pow10(int k) {
        long r = 1;
        for (int i = 0; i < k; i++) {
            r *= 10;
        }
        return r;
    }

    /** 書き込む値 → {絶対値, 負か(1/0)}。overflow 0 は入らなければ RANGE、1 は PICTURE の桁数で上位を切り捨てる（TRUNC(STD)）。 */
    static long[] storeMagnitude(long value, int digits, boolean signed, int overflow) {
        long lim = pow10(digits);
        boolean neg = value < 0;
        long a = Math.abs(value);
        if (overflow == 0) {
            if (a >= lim || (neg && !signed)) {
                throw HikariKitError.range("桁があふれます", DecimalFormatErrorCodes.DIGITS_OVERFLOW);
            }
            return new long[] {a, neg ? 1 : 0};
        }
        a %= lim;
        if (!signed) {
            neg = false;
        }
        if (a == 0) {
            neg = false;
        }
        return new long[] {a, neg ? 1 : 0};
    }

    /** 上位 4 ビット・下位 4 ビットの 16 進の並び（半バイトの配列）。 */
    static int[] nibbles(byte[] data) {
        int[] n = new int[data.length * 2];
        for (int i = 0; i < data.length; i++) {
            n[2 * i] = (data[i] >> 4) & 15;
            n[2 * i + 1] = data[i] & 15;
        }
        return n;
    }
}
