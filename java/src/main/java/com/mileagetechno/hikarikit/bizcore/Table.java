package com.mileagetechno.hikarikit.bizcore;

import java.util.List;

/** 表（行 × 文字列の列）・一覧の引数の確かめと、文字の小さな部品。 */
public final class Table {
    private Table() {
    }

    /**
     * 表の各行の列の数が ncols のどれかでなければ、表の形の誤り（実行役では !PROTOCOL。§2.1）。行を上から順に確かめる。
     */
    public static <T extends List<String>> List<T> needColumns(List<T> rows, int... ncols) {
        for (List<String> r : rows) {
            boolean ok = false;
            for (int n : ncols) {
                if (r.size() == n) {
                    ok = true;
                    break;
                }
            }
            if (!ok) {
                StringBuilder sb = new StringBuilder();
                for (int i = 0; i < ncols.length; i++) {
                    sb.append(i > 0 ? "・" : "").append(ncols[i]);
                }
                throw HikariKitError.shape("表の列の数が " + sb + " ではありません");
            }
        }
        return rows;
    }

    /** 全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする（NFKC は使わない）。 */
    public static String fullwidthAsciiToHalf(String s) {
        StringBuilder sb = null;
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            char r = c;
            if (c >= 0xFF01 && c <= 0xFF5E) {
                r = (char) (c - 0xFEE0);
            } else if (c == 0x3000) {
                r = ' ';
            }
            if (r != c && sb == null) {
                sb = new StringBuilder(s.length());
                sb.append(s, 0, i);
            }
            if (sb != null) {
                sb.append(r);
            }
        }
        return sb == null ? s : sb.toString();
    }
}
