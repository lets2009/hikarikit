package com.mileagetechno.hikarikit.decimalformat;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import java.math.BigInteger;

/** ゾーン 10 進（1 バイトに 1 桁。符号は最後の桁）。 */
public final class Zoned {
    private Zoned() {
    }

    private static final String POS_LETTERS = "{ABCDEFGHI";
    private static final String NEG_LETTERS = "}JKLMNOPQR";

    /** 符号のゾーン → 1 負・0 正・−1 有効でない。 */
    private static int zoneSign(int z, int style) {
        if (style == 0) {
            return z == 0xC ? 0 : z == 0xD ? 1 : z == 0xF ? 0 : -1;
        }
        switch (z) {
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

    private static Object[] read(byte[] data, int style, boolean signed) {
        if (data.length == 0) {
            throw HikariKitError.parse("空です", null, DecimalFormatErrorCodes.EMPTY_DATA);
        }
        StringBuilder digs = new StringBuilder();
        boolean neg = false;
        for (int i = 0; i < data.length; i++) {
            boolean last = i == data.length - 1;
            int b = data[i] & 0xFF;
            int d;
            if (style == 0 || style == 1) {
                int z = b >> 4;
                d = b & 15;
                if (d > 9) {
                    throw HikariKitError.parse("桁に 0〜9 以外があります", null, DecimalFormatErrorCodes.BAD_DIGIT_BYTE);
                }
                if (!last || !signed) {
                    if (z != 0xF) {
                        throw HikariKitError.parse("ゾーンが F ではありません", null, DecimalFormatErrorCodes.BAD_DIGIT_BYTE);
                    }
                } else {
                    int s = zoneSign(z, style);
                    if (s < 0) {
                        throw HikariKitError.parse("符号のゾーンが不正です", null, DecimalFormatErrorCodes.BAD_SIGN);
                    }
                    neg = s == 1;
                }
            } else if (style == 2) {
                if (b >= 0x30 && b <= 0x39) {
                    d = b - 0x30;
                } else if (last && signed && b >= 0x70 && b <= 0x79) {
                    d = b - 0x70;
                    neg = true;
                } else {
                    throw HikariKitError.parse("桁が不正です", null, DecimalFormatErrorCodes.BAD_DIGIT_BYTE);
                }
            } else {
                if (last && signed) {
                    int p = b < 128 ? POS_LETTERS.indexOf((char) b) : -1;
                    int n = b < 128 ? NEG_LETTERS.indexOf((char) b) : -1;
                    if (p >= 0) {
                        d = p;
                    } else if (n >= 0) {
                        d = n;
                        neg = true;
                    } else {
                        throw HikariKitError.parse("符号の文字が不正です", null, DecimalFormatErrorCodes.BAD_SIGN);
                    }
                } else if (b >= 0x30 && b <= 0x39) {
                    d = b - 0x30;
                } else {
                    throw HikariKitError.parse("桁が不正です", null, DecimalFormatErrorCodes.BAD_DIGIT_BYTE);
                }
            }
            digs.append((char) ('0' + d));
        }
        return new Object[] {digs.toString(), Boolean.valueOf(neg)};
    }

    /**
     * 値をゾーン 10 進にする。style: 0 EBCDIC（F0〜F9・符号は最後のゾーン C/D/F）・1 EBCDIC 拡張・2 ASCII（負は 0x70〜0x79）・
     * 3 ASCII の文字の符号（正 { A〜I・負 } J〜R）。positiveSign は EBCDIC だけ（0 C・1 F）。
     *
     * @param value 値
     * @param digits 桁数（1〜18）
     * @param signed 符号つきか
     * @param style 流儀
     * @param positiveSign 正の符号（0 C・1 F）
     * @param overflow あふれの扱い（0・1）
     * @return ゾーン 10 進のバイト列
     */
    public static byte[] encode(long value, int digits, boolean signed, int style, int positiveSign, int overflow) {
        try {
            return implEncode(value, digits, signed, style, positiveSign, overflow);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_ZONED_ENCODE, new Object[] {value, digits, signed, style, positiveSign, overflow});
        }
    }

    private static byte[] implEncode(long value, int digits, boolean signed, int style, int positiveSign, int overflow) {
        Core.checkEnum(style, 4);
        Core.checkEnum(positiveSign, 2);
        Core.checkEnum(overflow, 2);
        Num.checkLongArg(value);
        Core.checkDigits(digits);
        long[] ab = Core.storeMagnitude(value, digits, signed, overflow);
        boolean neg = ab[1] == 1;
        StringBuilder ds = new StringBuilder(Long.toString(ab[0]));
        while (ds.length() < digits) {
            ds.insert(0, '0');
        }
        byte[] out = new byte[digits];
        boolean ebcdic = style == 0 || style == 1;
        for (int i = 0; i < digits; i++) {
            boolean last = i == digits - 1;
            int d = ds.charAt(i) - '0';
            int v;
            if (ebcdic) {
                int zone = 0xF;
                if (last && signed) {
                    zone = neg ? 0xD : (positiveSign == 0 ? 0xC : 0xF);
                }
                v = zone * 16 + d;
            } else if (style == 2) {
                v = ((last && signed && neg) ? 0x70 : 0x30) + d;
            } else if (last && signed) {
                v = (neg ? NEG_LETTERS : POS_LETTERS).charAt(d);
            } else {
                v = 0x30 + d;
            }
            out[i] = (byte) v;
        }
        return out;
    }

    /**
     * ゾーン 10 進を読む。読めなければ PARSE。31 バイトを超える・18 桁を超える値は RANGE。
     *
     * @param data バイト列
     * @param style 流儀
     * @param signed 符号つきの欄か
     * @return 値
     */
    public static long decode(byte[] data, int style, boolean signed) {
        try {
            return implDecode(data, style, signed);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_ZONED_DECODE, new Object[] {data, style, signed});
        }
    }

    private static long implDecode(byte[] data, int style, boolean signed) {
        Core.checkEnum(style, 4);
        Object[] r = read(data, style, signed);
        if (data.length > Core.MAX_ZONED_BYTES) {
            throw HikariKitError.range("バイト数が多すぎます", DecimalFormatErrorCodes.TOO_MANY_BYTES);
        }
        BigInteger v = new BigInteger((String) r[0]);
        if (v.compareTo(BigInteger.TEN.pow(18)) >= 0) {
            throw HikariKitError.range("18 桁を超えます", DecimalFormatErrorCodes.VALUE_TOO_MANY_DIGITS);
        }
        return ((Boolean) r[1]).booleanValue() ? -v.longValue() : v.longValue();
    }

    /**
     * ゾーン 10 進として正しいか。形が読めなければ false。style の番号の誤りは INVALID。
     *
     * @param data バイト列
     * @param style 流儀
     * @param signed 符号つきの欄か
     * @return 正しければ true
     */
    public static boolean isValid(byte[] data, int style, boolean signed) {
        try {
            return implIsValid(data, style, signed);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_ZONED_IS_VALID, new Object[] {data, style, signed});
        }
    }

    private static boolean implIsValid(byte[] data, int style, boolean signed) {
        Core.checkEnum(style, 4);
        try {
            read(data, style, signed);
        } catch (HikariKitError e) {
            return false; // read が投げるのは PARSE だけ（番号の検査は上で済んでいる）
        }
        return true;
    }
}
