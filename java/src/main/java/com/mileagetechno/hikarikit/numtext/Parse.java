package com.mileagetechno.hikarikit.numtext;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import com.mileagetechno.hikarikit.bizcore.Table;
import java.math.BigInteger;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** 数字のゆれ（全角・桁区切り・円・¥・▲△・かっこ・万 億 兆 千 百 十）を読んで金額・固定小数にする。 */
public final class Parse {
    private Parse() {
    }

    private static final int TEXT_MAX = 100;
    private static final int RUN_INT_MAX = 18;
    private static final int RUN_FRAC_AMOUNT = 6;
    private static final int RUN_FRAC_FIXED = 18;
    private static final Pattern NUM = Pattern.compile("(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\\.[0-9]+)?");
    private static final String NEG_MARKS = "-▲△";
    private static final String SIGNS = "-+▲△";
    private static final BigInteger K = BigInteger.TEN.pow(RUN_FRAC_AMOUNT);

    private static boolean isSpace(char c) {
        return c == ' ' || c == '　';
    }

    private static String strip(String t, boolean left, boolean right) {
        int s = 0;
        int e = t.length();
        while (left && s < e && isSpace(t.charAt(s))) {
            s++;
        }
        while (right && e > s && isSpace(t.charAt(e - 1))) {
            e--;
        }
        return t.substring(s, e);
    }

    private static String toHalf(String s) {
        return Table.fullwidthAsciiToHalf(s).replace('−', '-').replace('￥', '¥');
    }

    /** 符号・かっこ・通貨記号・円 を取り除いて {本体, 負か("1"/"0")} を返す。読めなければ PARSE。 */
    private static String[] stripWrappers(String text) {
        if (text.codePointCount(0, text.length()) > TEXT_MAX) {
            throw HikariKitError.parse("文字列が長すぎます", null, NumtextErrorCodes.TEXT_TOO_LONG);
        }
        String t = strip(toHalf(text), true, true);
        int signCount = 0;
        char first = 0;
        if (t.length() >= 2 && t.startsWith("(") && t.endsWith(")")) {
            signCount++;
            first = '(';
            t = strip(t.substring(1, t.length() - 1), true, true);
        }
        if (!t.isEmpty() && SIGNS.indexOf(t.charAt(0)) >= 0) {
            if (signCount == 0) {
                first = t.charAt(0);
            }
            signCount++;
            t = strip(t.substring(1), true, false);
        }
        boolean cur = false;
        if (t.startsWith("¥")) {
            cur = true;
            t = strip(t.substring(1), true, false);
        }
        if (!t.isEmpty() && SIGNS.indexOf(t.charAt(0)) >= 0) {
            if (signCount == 0) {
                first = t.charAt(0);
            }
            signCount++;
            t = strip(t.substring(1), true, false);
        }
        if (t.endsWith("円")) {
            if (cur) {
                throw HikariKitError.parse("¥ と 円 が両方あります", null, NumtextErrorCodes.CURRENCY_MARK_CONFLICT);
            }
            t = strip(t.substring(0, t.length() - 1), false, true);
        }
        if (signCount > 1) {
            throw HikariKitError.parse("符号が 2 つあります", null, NumtextErrorCodes.TOO_MANY_SIGNS);
        }
        boolean neg = signCount == 1 && (first == '(' || NEG_MARKS.indexOf(first) >= 0);
        return new String[] {t, neg ? "1" : "0"};
    }

    /** 数字の並び → {整数部と小数部をつなげた整数, 小数部の桁数}。桁数の上限超過は flag[0] に記録（あとで RANGE）。 */
    private static BigInteger[] numValue(String matched, int fracMax, boolean[] flag) {
        String s = matched.replace(",", "");
        int dot = s.indexOf('.');
        String ip = dot < 0 ? s : s.substring(0, dot);
        String fp = dot < 0 ? "" : s.substring(dot + 1);
        if (ip.length() > RUN_INT_MAX || fp.length() > fracMax) {
            flag[0] = true;
            return new BigInteger[] {BigInteger.ZERO, BigInteger.ZERO};
        }
        return new BigInteger[] {new BigInteger(ip + fp), BigInteger.valueOf(fp.length())};
    }

    /**
     * 数字のゆれを読んで固定小数（整数。小数点以下 scale 桁）にする。形が読めなければ PARSE、scale が 0〜9 の外は INVALID、
     * 10^18 以上・桁数の上限（整数部 18 桁・小数部 18 桁）超過は RANGE。例: {@code ¥1,234.567}・scale 2・四捨五入 → 123457。
     *
     * @param text 読む文字列
     * @param scale 小数点以下の桁数（0〜9）
     * @param rounding 端数処理（0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型）
     * @return 固定小数の整数
     */
    public static long fixed(String text, int scale, int rounding) {
        try {
            return implFixed(text, scale, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_PARSE_FIXED, new Object[] {text, scale, rounding});
        }
    }

    private static long implFixed(String text, int scale, int rounding) {
        Check.mode(rounding);
        if (scale < 0 || scale > 9) {
            throw HikariKitError.invalidMsg("小数点以下の桁数が 0〜9 の外です", BizcoreErrorCodes.BAD_DIGITS);
        }
        String[] w = stripWrappers(text);
        Matcher m = NUM.matcher(w[0]);
        if (!m.matches()) {
            throw HikariKitError.parse("数字として読めません", null, NumtextErrorCodes.NOT_A_NUMBER);
        }
        boolean[] flag = new boolean[1];
        BigInteger[] uf = numValue(m.group(), RUN_FRAC_FIXED, flag);
        if (flag[0]) {
            throw HikariKitError.range("桁数が多すぎます", NumtextErrorCodes.TOO_MANY_DIGITS);
        }
        BigInteger v = Num.roundDiv(uf[0].multiply(Num.pow10(scale)), Num.pow10(uf[1].intValue()), rounding);
        if (v.compareTo(Check.FIXED_LIMIT) >= 0) {
            throw HikariKitError.range("範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE);
        }
        return w[1].equals("1") ? v.negate().longValue() : v.longValue();
    }

    private static int smallOrder(char c) {
        return c == '千' ? 3 : c == '百' ? 2 : c == '十' ? 1 : -1;
    }

    private static int bigOrder(char c) {
        return c == '兆' ? 3 : c == '億' ? 2 : c == '万' ? 1 : -1;
    }

    /**
     * 数字のゆれ（全角・,・円・¥・▲△・(1,234)・1.2万・3億5千万 など）を読んで金額（円）にする。
     * 読めなければ PARSE。10^15 以上・桁数の上限超過は RANGE。小数点以下は数字の並び 1 つにつき 6 桁まで。
     * 途中の値は BigInteger で持つ（128 ビットを超えうる）。
     *
     * @param text 読む文字列
     * @param rounding 端数処理（0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型）
     * @return 金額（円）
     */
    public static long amount(String text, int rounding) {
        try {
            return implAmount(text, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_PARSE_AMOUNT, new Object[] {text, rounding});
        }
    }

    private static long implAmount(String text, int rounding) {
        Check.mode(rounding);
        String[] w = stripWrappers(text);
        String body = w[0];
        if (body.isEmpty()) {
            throw HikariKitError.parse("数字がありません", null, NumtextErrorCodes.NOT_A_NUMBER);
        }
        boolean[] flag = new boolean[1];
        int n = body.length();
        int pos = 0;
        int lastBig = 4;
        BigInteger total = BigInteger.ZERO;
        Matcher m = NUM.matcher(body);
        while (true) {
            BigInteger sec = BigInteger.ZERO;
            int lastSmall = 4;
            boolean anyTerm = false;
            while (true) {
                BigInteger num = null;
                m.region(pos, n);
                if (m.lookingAt()) {
                    BigInteger[] uf = numValue(m.group(), RUN_FRAC_AMOUNT, flag);
                    num = uf[0].multiply(Num.pow10(RUN_FRAC_AMOUNT - uf[1].intValue()));
                    pos = m.end();
                }
                if (pos < n && smallOrder(body.charAt(pos)) > 0) {
                    int o = smallOrder(body.charAt(pos));
                    if (o >= lastSmall) {
                        throw HikariKitError.parse("単位の順序が不正です", null, NumtextErrorCodes.BAD_UNIT_ORDER);
                    }
                    sec = sec.add((num == null ? K : num).multiply(Num.pow10(o)));
                    lastSmall = o;
                    pos++;
                    anyTerm = true;
                    continue;
                }
                if (num != null) {
                    sec = sec.add(num);
                    anyTerm = true;
                }
                break;
            }
            if (!anyTerm) {
                throw HikariKitError.parse("数字がありません", null, NumtextErrorCodes.NOT_A_NUMBER);
            }
            if (pos < n && bigOrder(body.charAt(pos)) > 0) {
                int o = bigOrder(body.charAt(pos));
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
        if (flag[0]) {
            throw HikariKitError.range("桁数が多すぎます", NumtextErrorCodes.TOO_MANY_DIGITS);
        }
        BigInteger v = Num.roundDiv(total, K, rounding);
        if (v.compareTo(Check.AMOUNT_LIMIT) >= 0) {
            throw HikariKitError.range("範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE);
        }
        return w[1].equals("1") ? v.negate().longValue() : v.longValue();
    }
}
