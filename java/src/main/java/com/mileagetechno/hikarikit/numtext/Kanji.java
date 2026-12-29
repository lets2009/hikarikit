package com.mileagetechno.hikarikit.numtext;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import java.math.BigInteger;

/** 漢数字・大字を数にする・位取りの漢数字（二〇二六）にする。 */
public final class Kanji {
    private Kanji() {
    }

    private static final int KANJI_MAX = 60;
    private static final BigInteger VALUE_LIMIT = BigInteger.TEN.pow(16);
    private static final String DIGITS = "〇一二三四五六七八九";

    /** 数字の字の値。数字でなければ −1。壱弐参も 1 2 3。 */
    private static int digit(char c) {
        int k = DIGITS.indexOf(c);
        if (k >= 0) {
            return k;
        }
        return c == '壱' ? 1 : c == '弐' ? 2 : c == '参' ? 3 : -1;
    }

    private static int smallOrder(char c) {
        return (c == '十' || c == '拾') ? 1 : c == '百' ? 2 : c == '千' ? 3 : -1;
    }

    private static int bigOrder(char c) {
        return c == '万' ? 1 : c == '億' ? 2 : c == '兆' ? 3 : -1;
    }

    /**
     * 漢数字・大字（一万二千・壱万弐千・金壱万円也・二〇二六）を数にする。money の書き出しの逆。読めなければ PARSE（60 文字まで）。
     * 位取りの書き方（二〇二六）は 16 桁を超えると RANGE。
     *
     * @param text 読む文字列
     * @return 数
     */
    public static long parse(String text) {
        try {
            return implParse(text);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_KANJI_PARSE, new Object[] {text});
        }
    }

    private static long implParse(String text) {
        if (text.codePointCount(0, text.length()) > KANJI_MAX) {
            throw HikariKitError.parse("文字列が長すぎます", null, NumtextErrorCodes.TEXT_TOO_LONG);
        }
        String t = text;
        if (t.startsWith("金")) {
            t = t.substring(1);
        }
        if (t.endsWith("円也")) {
            t = t.substring(0, t.length() - 2);
        } else if (t.endsWith("円")) {
            t = t.substring(0, t.length() - 1);
        }
        if (t.isEmpty()) {
            throw HikariKitError.parse("数字がありません", null, NumtextErrorCodes.NOT_A_NUMBER);
        }
        if (t.equals("零")) {
            return 0;
        }
        boolean allDigits = true;
        for (int i = 0; i < t.length(); i++) {
            if (digit(t.charAt(i)) < 0) {
                allDigits = false;
                break;
            }
        }
        if (allDigits) {
            if (t.length() > 16) {
                throw HikariKitError.range("桁数が多すぎます", NumtextErrorCodes.TOO_MANY_DIGITS);
            }
            long v = 0;
            for (int i = 0; i < t.length(); i++) {
                v = v * 10 + digit(t.charAt(i));
            }
            return v;
        }
        int pos = 0;
        int n = t.length();
        int lastBig = 4;
        BigInteger total = BigInteger.ZERO;
        while (true) {
            BigInteger sec = BigInteger.ZERO;
            int lastSmall = 4;
            boolean anyTerm = false;
            while (true) {
                int d = -1;
                if (pos < n && digit(t.charAt(pos)) >= 0 && t.charAt(pos) != '〇') {
                    d = digit(t.charAt(pos));
                    pos++;
                }
                if (pos < n && smallOrder(t.charAt(pos)) > 0) {
                    int o = smallOrder(t.charAt(pos));
                    if (o >= lastSmall) {
                        throw HikariKitError.parse("単位の順序が不正です", null, NumtextErrorCodes.BAD_UNIT_ORDER);
                    }
                    sec = sec.add(BigInteger.valueOf(d < 0 ? 1 : d).multiply(Num.pow10(o)));
                    lastSmall = o;
                    pos++;
                    anyTerm = true;
                    continue;
                }
                if (d >= 0) {
                    sec = sec.add(BigInteger.valueOf(d));
                    anyTerm = true;
                }
                break;
            }
            if (!anyTerm) {
                throw HikariKitError.parse("数字がありません", null, NumtextErrorCodes.NOT_A_NUMBER);
            }
            if (pos < n && bigOrder(t.charAt(pos)) > 0) {
                int o = bigOrder(t.charAt(pos));
                if (o >= lastBig) {
                    throw HikariKitError.parse("単位の順序が不正です", null, NumtextErrorCodes.BAD_UNIT_ORDER);
                }
                total = total.add(sec.multiply(Num.pow10(4 * o)));
                lastBig = o;
                pos++;
                if (pos == n) {
                    break;
                }
                continue;
            }
            total = total.add(sec);
            if (pos != n) {
                throw HikariKitError.parse("読めない文字があります", null, NumtextErrorCodes.NOT_A_NUMBER);
            }
            break;
        }
        return total.longValue();
    }

    /**
     * 数を位取りの漢数字（2026 → 二〇二六）にする。0 以上 1 京未満。外は RANGE。
     *
     * @param number 数
     * @return 位取りの漢数字
     */
    public static String toPositional(long number) {
        try {
            return implToPositional(number);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_KANJI_TO_POSITIONAL, new Object[] {number});
        }
    }

    private static String implToPositional(long number) {
        Num.checkLongArg(number);
        if (number < 0 || BigInteger.valueOf(number).compareTo(VALUE_LIMIT) >= 0) {
            throw HikariKitError.range("範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE);
        }
        String s = Long.toString(number);
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < s.length(); i++) {
            sb.append(DIGITS.charAt(s.charAt(i) - '0'));
        }
        return sb.toString();
    }
}
