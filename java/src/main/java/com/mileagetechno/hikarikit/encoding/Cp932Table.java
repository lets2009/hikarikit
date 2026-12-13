package com.mileagetechno.hikarikit.encoding;

/**
 * CP932 の 2 バイト文字の表（Cp932Data の本文から作る）。{@code DEC} は 2 バイトのコード → Unicode（0 は無い）、
 * {@code ENC} は Unicode（BMP）→ 2 バイトのコード（0 は無い）。同じ字が複数のコードに当たるときは
 * 「JIS の区 → NEC 13 区（87）→ IBM 拡張（FA〜FC）→ NEC 選定 IBM 拡張（ED・EE）」の順で最初のものを使う（Windows と同じ向き）。
 */
final class Cp932Table {
    private Cp932Table() {
    }

    static final int[] DEC = new int[0x10000];
    static final int[] ENC = new int[0x10000];

    static {
        String t = Cp932Data.text();
        int pos = 0;
        int n = t.length();
        while (pos < n) {
            int e = t.indexOf('\n', pos);
            if (e < 0) {
                e = n;
            }
            if (e > pos) {
                int s1 = t.indexOf(' ', pos);
                int s2 = t.indexOf(' ', s1 + 1);
                int code = Integer.parseInt(t.substring(pos, s1), 16);
                int uni = Integer.parseInt(t.substring(s1 + 1, s2), 16);
                int cnt = Integer.parseInt(t.substring(s2 + 1, e));
                for (int k = 0; k < cnt; k++) {
                    DEC[code + k] = uni + k;
                }
            }
            pos = e + 1;
        }
        for (int code = 0; code < 0x10000; code++) {
            int u = DEC[code];
            if (u != 0) {
                int cur = ENC[u];
                if (cur == 0 || rank(code) < rank(cur) || (rank(code) == rank(cur) && code < cur)) {
                    ENC[u] = code;
                }
            }
        }
    }

    private static int rank(int code) {
        int a = code >> 8;
        if (a == 0x87) {
            return 1;
        }
        if (a >= 0xFA && a <= 0xFC) {
            return 2;
        }
        if (a == 0xED || a == 0xEE) {
            return 3;
        }
        return 0;
    }
}
