package com.mileagetechno.hikarikit.encoding;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.io.ByteArrayOutputStream;

/** UTF-8（Java の標準の変換は使わない。厳密な規則を自前で持つ）。 */
public final class Utf8 {
    private Utf8() {
    }

    /** 文字列 → UTF-8 のバイト列（BOM は付けない）。 */
    public static byte[] encode(String s) {
        ByteArrayOutputStream out = new ByteArrayOutputStream(s.length() + 16);
        int i = 0;
        while (i < s.length()) {
            int o = s.codePointAt(i);
            i += Character.charCount(o);
            if (o < 0x80) {
                out.write(o);
            } else if (o < 0x800) {
                out.write(0xC0 | (o >> 6));
                out.write(0x80 | (o & 0x3F));
            } else if (o < 0x10000) {
                out.write(0xE0 | (o >> 12));
                out.write(0x80 | ((o >> 6) & 0x3F));
                out.write(0x80 | (o & 0x3F));
            } else {
                out.write(0xF0 | (o >> 18));
                out.write(0x80 | ((o >> 12) & 0x3F));
                out.write(0x80 | ((o >> 6) & 0x3F));
                out.write(0x80 | (o & 0x3F));
            }
        }
        return out.toByteArray();
    }

    /**
     * 厳密な UTF-8 の復号。最短形でないもの・サロゲート・U+10FFFF 超・途中で切れた並びは !INVALID@不正な並びの先頭のバイト位置。
     * BOM は文字 U+FEFF として残す。
     */
    public static String decode(byte[] d) {
        try {
            return implDecode(d);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_UTF8_DECODE, new Object[] {d});
        }
    }

    private static String implDecode(byte[] d) {
        StringBuilder out = new StringBuilder(d.length);
        int i = 0;
        int n = d.length;
        while (i < n) {
            int b = d[i] & 0xFF;
            if (b < 0x80) {
                out.append((char) b);
                i++;
                continue;
            }
            int need;
            int lo;
            int hi;
            if (b >= 0xC2 && b <= 0xDF) {
                need = 1;
                lo = 0x80;
                hi = 0xBF;
            } else if (b == 0xE0) {
                need = 2;
                lo = 0xA0;
                hi = 0xBF;
            } else if ((b >= 0xE1 && b <= 0xEC) || b == 0xEE || b == 0xEF) {
                need = 2;
                lo = 0x80;
                hi = 0xBF;
            } else if (b == 0xED) {
                need = 2;
                lo = 0x80;
                hi = 0x9F;
            } else if (b == 0xF0) {
                need = 3;
                lo = 0x90;
                hi = 0xBF;
            } else if (b >= 0xF1 && b <= 0xF3) {
                need = 3;
                lo = 0x80;
                hi = 0xBF;
            } else if (b == 0xF4) {
                need = 3;
                lo = 0x80;
                hi = 0x8F;
            } else {
                throw HikariKitError.invalid(Integer.toString(i), "不正な値です", EncodingErrorCodes.BAD_UTF8);
            }
            if (i + need >= n) {
                throw HikariKitError.invalid(Integer.toString(i), "不正な値です", EncodingErrorCodes.BAD_UTF8);
            }
            int b1 = d[i + 1] & 0xFF;
            if (b1 < lo || b1 > hi) {
                throw HikariKitError.invalid(Integer.toString(i), "不正な値です", EncodingErrorCodes.BAD_UTF8);
            }
            for (int k = 2; k <= need; k++) {
                int bk = d[i + k] & 0xFF;
                if (bk < 0x80 || bk > 0xBF) {
                    throw HikariKitError.invalid(Integer.toString(i), "不正な値です", EncodingErrorCodes.BAD_UTF8);
                }
            }
            int o;
            if (need == 1) {
                o = ((b & 0x1F) << 6) | (b1 & 0x3F);
            } else if (need == 2) {
                o = ((b & 0x0F) << 12) | ((b1 & 0x3F) << 6) | (d[i + 2] & 0x3F);
            } else {
                o = ((b & 0x07) << 18) | ((b1 & 0x3F) << 12) | ((d[i + 2] & 0x3F) << 6) | (d[i + 3] & 0x3F);
            }
            out.appendCodePoint(o);
            i += need + 1;
        }
        return out.toString();
    }

    /** UTF-8 として正しいか（{@link #decode} が成功するか）。 */
    public static boolean isValid(byte[] d) {
        try {
            decode(d);
            return true;
        } catch (HikariKitError e) {
            return false;
        }
    }
}
