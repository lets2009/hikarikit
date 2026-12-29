package com.mileagetechno.hikarikit.encoding;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.io.ByteArrayOutputStream;
import java.util.Map;

/**
 * CP932（Windows の Shift_JIS）。埋め込んだ表だけで変換する（Java の Charset は使わない）。
 * 同じ字が複数のコードに当たるときは Windows と同じ向き（髙=FBFC・①=8740）。
 * 位置は、文字列は文字（コードポイント）の 0 始まり、バイト列はバイトの 0 始まり。
 */
public final class Cp932 {
    private Cp932() {
    }

    /** {@link #decodeAt} の結果。{@code cp} は読めた文字（読めないときは -1）、{@code len} は使うバイト数。 */
    public static final class At {
        /** 読めた文字のコードポイント。読めないときは -1。 */
        public final int cp;
        /** 使う（読み飛ばす）バイト数。 */
        public final int len;

        At(int cp, int len) {
            this.cp = cp;
            this.len = len;
        }
    }

    /** 1 文字 → CP932 のバイト列。表せなければ null。 */
    public static byte[] encodeChar(int cp) {
        if (cp >= 0 && cp < 0x80) {
            return new byte[] {(byte) cp};
        }
        if (cp >= 0xFF61 && cp <= 0xFF9F) {
            return new byte[] {(byte) (cp - 0xFF61 + 0xA1)};
        }
        if (cp < 0 || cp > 0xFFFF) {
            return null;
        }
        int code = Cp932Table.ENC[cp];
        if (code == 0) {
            return null;
        }
        return new byte[] {(byte) (code >> 8), (byte) (code & 0xFF)};
    }

    /** 1 文字の CP932 のバイト数（1 か 2）。表せなければ -1。 */
    public static int charWidth(int cp) {
        if ((cp >= 0 && cp < 0x80) || (cp >= 0xFF61 && cp <= 0xFF9F)) {
            return 1;
        }
        if (cp >= 0 && cp <= 0xFFFF && Cp932Table.ENC[cp] != 0) {
            return 2;
        }
        return -1;
    }

    private static boolean isLead(int b) {
        return (b >= 0x81 && b <= 0x9F) || (b >= 0xE0 && b <= 0xFC);
    }

    private static boolean isTrail(int b) {
        return (b >= 0x40 && b <= 0x7E) || (b >= 0x80 && b <= 0xFC);
    }

    /** data[index] からの先頭の 1 文字を読む。読めないときは cp が -1（len は読み飛ばす長さ）。 */
    public static At decodeAt(byte[] data, int index) {
        int b = data[index] & 0xFF;
        if (b < 0x80) {
            return new At(b, 1);
        }
        if (b >= 0xA1 && b <= 0xDF) {
            return new At(b - 0xA1 + 0xFF61, 1);
        }
        if (isLead(b)) {
            if (index + 1 >= data.length) {
                return new At(-1, 1);
            }
            int t = data[index + 1] & 0xFF;
            if (!isTrail(t)) {
                return new At(-1, 1);
            }
            int u = Cp932Table.DEC[(b << 8) | t];
            if (u == 0) {
                return new At(-1, 2);
            }
            return new At(u, 2);
        }
        return new At(-1, 1);
    }

    /** (元の位置, 置き換えたあとの文字) の並び。{@code [0]} が位置、{@code [1]} が文字。 */
    private static int[][] pieces(String s, Map<Integer, int[]> mp) {
        int[] cps = s.codePoints().toArray();
        int total = 0;
        for (int cp : cps) {
            int[] r = mp.isEmpty() ? null : mp.get(Integer.valueOf(cp));
            total += r == null ? 1 : r.length;
        }
        int[][] out = new int[2][total];
        int k = 0;
        for (int i = 0; i < cps.length; i++) {
            int[] r = mp.isEmpty() ? null : mp.get(Integer.valueOf(cps[i]));
            if (r == null) {
                out[0][k] = i;
                out[1][k] = cps[i];
                k++;
            } else {
                for (int rc : r) {
                    out[0][k] = i;
                    out[1][k] = rc;
                    k++;
                }
            }
        }
        return out;
    }

    /**
     * 文字列 → CP932 のバイト列。置き換え表を先に適用する。
     *
     * @param onError 変換できない文字: 0 エラー（!INVALID@位置）・1 {@code ?}・2 {@code 〓}・3 読み飛ばす
     * @param replaceMap 置き換え表（空文字なら無し）
     */
    public static byte[] encode(String s, int onError, String replaceMap) {
        try {
            return implEncode(s, onError, replaceMap);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CP932_ENCODE, new Object[] {s, onError, replaceMap});
        }
    }

    private static byte[] implEncode(String s, int onError, String replaceMap) {
        if (onError < 0 || onError > 3) {
            throw HikariKitError.invalidMsg("変換できない文字の扱いが不正です", ComErrorCodes.BAD_ENUM);
        }
        Map<Integer, int[]> mp = ReplaceMap.parse(replaceMap);
        int[][] pc = pieces(s, mp);
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        for (int k = 0; k < pc[0].length; k++) {
            byte[] b = encodeChar(pc[1][k]);
            if (b == null) {
                if (onError == 0) {
                    throw HikariKitError.invalid(Integer.toString(pc[0][k]), "不正な値です", EncodingErrorCodes.CHAR_NOT_CONVERTIBLE);
                }
                if (onError == 1) {
                    b = new byte[] {'?'};
                } else if (onError == 2) {
                    b = encodeChar(0x3013);
                } else {
                    continue;
                }
            }
            out.write(b, 0, b.length);
        }
        return out.toByteArray();
    }

    /** CP932 に変換できない最初の文字の（元の）位置（置き換え表を適用したあと）。無ければ -1。 */
    public static long findUnconvertible(String s, String replaceMap) {
        try {
            return implFindUnconvertible(s, replaceMap);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CP932_FIND_UNCONVERTIBLE, new Object[] {s, replaceMap});
        }
    }

    private static long implFindUnconvertible(String s, String replaceMap) {
        Map<Integer, int[]> mp = ReplaceMap.parse(replaceMap);
        int[][] pc = pieces(s, mp);
        for (int k = 0; k < pc[0].length; k++) {
            if (encodeChar(pc[1][k]) == null) {
                return pc[0][k];
            }
        }
        return -1;
    }

    /**
     * CP932 のバイト列 → 文字列。
     *
     * @param onError 読めないバイト: 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす
     */
    public static String decode(byte[] data, int onError) {
        try {
            return implDecode(data, onError);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CP932_DECODE, new Object[] {data, onError});
        }
    }

    private static String implDecode(byte[] data, int onError) {
        if (onError < 0 || onError > 2) {
            throw HikariKitError.invalidMsg("読めないバイトの扱いが不正です", ComErrorCodes.BAD_ENUM);
        }
        StringBuilder out = new StringBuilder();
        int i = 0;
        while (i < data.length) {
            At a = decodeAt(data, i);
            if (a.cp < 0) {
                if (onError == 0) {
                    throw HikariKitError.invalid(Integer.toString(i), "不正な値です", EncodingErrorCodes.BAD_BYTES);
                }
                if (onError == 1) {
                    out.append('�');
                }
            } else {
                out.appendCodePoint(a.cp);
            }
            i += a.len;
        }
        return out.toString();
    }
}
