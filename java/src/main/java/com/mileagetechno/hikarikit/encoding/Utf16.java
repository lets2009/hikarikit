package com.mileagetechno.hikarikit.encoding;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.io.ByteArrayOutputStream;

/** UTF-16（Java の標準の変換は使わない）。endian 0 ビッグ・1 リトル（decode だけ 2 は先頭の BOM で判定）。 */
public final class Utf16 {
    private Utf16() {
    }

    private static void unit(ByteArrayOutputStream out, int u, int endian) {
        if (endian == 0) {
            out.write(u >> 8);
            out.write(u & 0xFF);
        } else {
            out.write(u & 0xFF);
            out.write(u >> 8);
        }
    }

    /** 文字列 → UTF-16 のバイト列。bom が true なら先頭に BOM（U+FEFF）を付ける。 */
    public static byte[] encode(String s, int endian, boolean bom) {
        if (endian != 0 && endian != 1) {
            throw HikariKitError.invalidMsg("バイト順が不正です");
        }
        ByteArrayOutputStream out = new ByteArrayOutputStream(s.length() * 2 + 4);
        if (bom) {
            unit(out, 0xFEFF, endian);
        }
        int i = 0;
        while (i < s.length()) {
            int o = s.codePointAt(i);
            i += Character.charCount(o);
            if (o >= 0x10000) {
                o -= 0x10000;
                unit(out, 0xD800 | (o >> 10), endian);
                unit(out, 0xDC00 | (o & 0x3FF), endian);
            } else {
                unit(out, o, endian);
            }
        }
        return out.toByteArray();
    }

    private static int at(byte[] d, int i, int endian) {
        return endian == 0 ? (((d[i] & 0xFF) << 8) | (d[i + 1] & 0xFF)) : (((d[i + 1] & 0xFF) << 8) | (d[i] & 0xFF));
    }

    /**
     * UTF-16 のバイト列 → 文字列。対のないサロゲート・奇数の長さは !INVALID@バイト位置。
     * endian 2 は先頭の BOM で判定して取り除く（無ければ !INVALID@0）。
     */
    public static String decode(byte[] d, int endian) {
        if (endian < 0 || endian > 2) {
            throw HikariKitError.invalidMsg("バイト順が不正です");
        }
        int start = 0;
        if (endian == 2) {
            if (d.length >= 2 && (d[0] & 0xFF) == 0xFE && (d[1] & 0xFF) == 0xFF) {
                endian = 0;
            } else if (d.length >= 2 && (d[0] & 0xFF) == 0xFF && (d[1] & 0xFF) == 0xFE) {
                endian = 1;
            } else {
                throw HikariKitError.invalid("0");
            }
            start = 2;
        }
        StringBuilder out = new StringBuilder(d.length / 2);
        int i = start;
        int n = d.length;
        while (i < n) {
            if (i + 1 >= n) {
                throw HikariKitError.invalid(Integer.toString(i));
            }
            int u = at(d, i, endian);
            if (u >= 0xD800 && u <= 0xDBFF) {
                if (i + 3 >= n) {
                    throw HikariKitError.invalid(Integer.toString(i));
                }
                int v = at(d, i + 2, endian);
                if (v < 0xDC00 || v > 0xDFFF) {
                    throw HikariKitError.invalid(Integer.toString(i));
                }
                out.appendCodePoint(0x10000 + ((u - 0xD800) << 10) + (v - 0xDC00));
                i += 4;
            } else if (u >= 0xDC00 && u <= 0xDFFF) {
                throw HikariKitError.invalid(Integer.toString(i));
            } else {
                out.append((char) u);
                i += 2;
            }
        }
        return out.toString();
    }
}
