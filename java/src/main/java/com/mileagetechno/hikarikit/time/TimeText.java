package com.mileagetechno.hikarikit.time;

import com.mileagetechno.hikarikit.bizcore.Num;
import com.mileagetechno.hikarikit.bizcore.Table;

/** 読み取りの関数が使う小さな部品（内部用）。 */
final class TimeText {
    private TimeText() {
    }

    private static boolean ws(char c) {
        return c == ' ' || c == '\t' || c == '\r' || c == '\n';
    }

    /** 人が書いた文字を読む前の整形：全角英数を半角にして、前後の空白（半角の空白・タブ・CR・LF）を取る（NFKC は使わない）。 */
    static String readText(String text) {
        String s = Table.fullwidthAsciiToHalf(text);
        int a = 0;
        int b = s.length();
        while (a < b && ws(s.charAt(a))) {
            a++;
        }
        while (b > a && ws(s.charAt(b - 1))) {
            b--;
        }
        return s.substring(a, b);
    }

    /** ASCII の 0〜9 だけか（空は偽） */
    static boolean digits(String s) {
        return Num.isAsciiDigits(s);
    }

    /** 2 桁以上の 0 埋め */
    static String pad2(long v) {
        return v < 10 ? "0" + v : Long.toString(v);
    }
}
