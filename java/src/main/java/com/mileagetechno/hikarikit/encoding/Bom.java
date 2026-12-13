package com.mileagetechno.hikarikit.encoding;

import java.util.Arrays;

/** バイト列の先頭の BOM。 */
public final class Bom {
    private Bom() {
    }

    private static boolean starts(byte[] d, int... p) {
        if (d.length < p.length) {
            return false;
        }
        for (int i = 0; i < p.length; i++) {
            if ((d[i] & 0xFF) != p[i]) {
                return false;
            }
        }
        return true;
    }

    /** {kind, 長さ}。 */
    private static Object[] kind(byte[] d) {
        if (starts(d, 0xEF, 0xBB, 0xBF)) {
            return new Object[] {"utf8", Integer.valueOf(3)};
        }
        if (starts(d, 0xFF, 0xFE, 0x00, 0x00)) {
            return new Object[] {"utf32le", Integer.valueOf(4)};
        }
        if (starts(d, 0x00, 0x00, 0xFE, 0xFF)) {
            return new Object[] {"utf32be", Integer.valueOf(4)};
        }
        if (starts(d, 0xFF, 0xFE)) {
            return new Object[] {"utf16le", Integer.valueOf(2)};
        }
        if (starts(d, 0xFE, 0xFF)) {
            return new Object[] {"utf16be", Integer.valueOf(2)};
        }
        return new Object[] {"none", Integer.valueOf(0)};
    }

    /** BOM の種類: utf8・utf16le・utf16be・utf32le・utf32be・none（UTF-32LE を先に判定する）。 */
    public static String detect(byte[] d) {
        return (String) kind(d)[0];
    }

    /** 先頭の BOM を取り除く（無ければそのまま）。 */
    public static byte[] strip(byte[] d) {
        int n = ((Integer) kind(d)[1]).intValue();
        return Arrays.copyOfRange(d, n, d.length);
    }
}
