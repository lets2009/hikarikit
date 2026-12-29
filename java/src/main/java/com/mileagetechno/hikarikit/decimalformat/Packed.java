package com.mileagetechno.hikarikit.decimalformat;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import java.math.BigInteger;

/** パック 10 進（COMP-3）。1 バイトに 2 桁、最後の半バイトが符号。桁数が偶数なら先頭に 0 の半バイトを足す。 */
public final class Packed {
    private Packed() {
    }

    /** 符号の半バイト → 1 負・0 正・−1 有効でない。 */
    private static int packedSign(int sign, int style, boolean signed) {
        if (style == 2) {
            return sign == 0xD ? 1 : 0;
        }
        if (!signed) {
            return sign == 0xF ? 0 : -1;
        }
        if (style == 0) {
            return sign == 0xC ? 0 : sign == 0xD ? 1 : sign == 0xF ? 0 : -1;
        }
        switch (sign) {
            case 0xA:
            case 0xC:
            case 0xE:
            case 0xF:
                return 0;
            case 0xB:
            case 0xD:
                return 1;
            default:
                return -1;
        }
    }

    /** 桁の文字列と負か（"1"/"0"）を返す。形が読めなければ PARSE。 */
    private static Object[] read(byte[] data, int style, boolean signed) {
        if (data.length == 0) {
            throw HikariKitError.parse("空です", null, DecimalFormatErrorCodes.EMPTY_DATA);
        }
        int[] nib = Core.nibbles(data);
        int last = nib.length - 1;
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < last; i++) {
            if (nib[i] > 9) {
                throw HikariKitError.parse("桁に 0〜9 以外があります", null, DecimalFormatErrorCodes.BAD_DIGIT_BYTE);
            }
            sb.append((char) ('0' + nib[i]));
        }
        int neg = packedSign(nib[last], style, signed);
        if (neg < 0) {
            throw HikariKitError.parse("符号の半バイトが不正です", null, DecimalFormatErrorCodes.BAD_SIGN);
        }
        return new Object[] {sb.toString(), Boolean.valueOf(neg == 1)};
    }

    /**
     * 値をパック 10 進にする。positiveSign: 0 は C・1 は F（符号つきの正）。overflow: 0 は入らなければ RANGE・1 は桁数で上位を切り捨てる。
     * 符号なしは符号の半バイトが F。
     *
     * @param value 値
     * @param digits 桁数（1〜18）
     * @param signed 符号つきか
     * @param positiveSign 正の符号（0 C・1 F）
     * @param overflow あふれの扱い（0・1）
     * @return パック 10 進のバイト列
     */
    public static byte[] encode(long value, int digits, boolean signed, int positiveSign, int overflow) {
        try {
            return implEncode(value, digits, signed, positiveSign, overflow);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_PACKED_ENCODE, new Object[] {value, digits, signed, positiveSign, overflow});
        }
    }

    private static byte[] implEncode(long value, int digits, boolean signed, int positiveSign, int overflow) {
        Core.checkEnum(positiveSign, 2);
        Core.checkEnum(overflow, 2);
        Num.checkLongArg(value);
        Core.checkDigits(digits);
        long[] ab = Core.storeMagnitude(value, digits, signed, overflow);
        boolean neg = ab[1] == 1;
        int sign;
        if (!signed) {
            sign = 0xF;
        } else if (neg) {
            sign = 0xD;
        } else {
            sign = positiveSign == 0 ? 0xC : 0xF;
        }
        StringBuilder nibbles = new StringBuilder(Long.toString(ab[0]));
        while (nibbles.length() < digits) {
            nibbles.insert(0, '0');
        }
        if (digits % 2 == 0) {
            nibbles.insert(0, '0');
        }
        int n = nibbles.length() + 1;
        byte[] out = new byte[n / 2];
        for (int i = 0; i < n; i++) {
            int v = i < n - 1 ? nibbles.charAt(i) - '0' : sign;
            out[i / 2] |= (byte) (i % 2 == 0 ? v << 4 : v);
        }
        return out;
    }

    /**
     * パック 10 進を読む。style: 0 IBM（C・D・F）・1 IBM 拡張（A〜F）・2 GnuCOBOL（D だけ負）。
     * 読めなければ PARSE。16 バイトを超える・18 桁を超える値は RANGE。
     *
     * @param data パック 10 進のバイト列
     * @param style 符号の流儀
     * @param signed 符号つきの欄か
     * @return 値
     */
    public static long decode(byte[] data, int style, boolean signed) {
        try {
            return implDecode(data, style, signed);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_PACKED_DECODE, new Object[] {data, style, signed});
        }
    }

    private static long implDecode(byte[] data, int style, boolean signed) {
        Core.checkEnum(style, 3);
        Object[] r = read(data, style, signed);
        if (data.length > Core.MAX_PACKED_BYTES) {
            throw HikariKitError.range("バイト数が多すぎます", DecimalFormatErrorCodes.TOO_MANY_BYTES);
        }
        String digits = (String) r[0];
        BigInteger v = new BigInteger(digits); // 空でないバイト列は桁が 1 つ以上ある（read が空を PARSE にする）
        if (v.compareTo(BigInteger.TEN.pow(18)) >= 0) {
            throw HikariKitError.range("18 桁を超えます", DecimalFormatErrorCodes.VALUE_TOO_MANY_DIGITS);
        }
        return ((Boolean) r[1]).booleanValue() ? -v.longValue() : v.longValue();
    }

    /**
     * パック 10 進として正しいか（数値クラステスト）。形が読めなければ false。style の番号の誤りは INVALID。
     *
     * @param data バイト列
     * @param style 符号の流儀
     * @param signed 符号つきの欄か
     * @return 正しければ true
     */
    public static boolean isValid(byte[] data, int style, boolean signed) {
        try {
            return implIsValid(data, style, signed);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_PACKED_IS_VALID, new Object[] {data, style, signed});
        }
    }

    private static boolean implIsValid(byte[] data, int style, boolean signed) {
        Core.checkEnum(style, 3);
        try {
            read(data, style, signed);
        } catch (HikariKitError e) {
            return false; // read が投げるのは PARSE だけ（番号の検査は上で済んでいる）
        }
        return true;
    }
}
