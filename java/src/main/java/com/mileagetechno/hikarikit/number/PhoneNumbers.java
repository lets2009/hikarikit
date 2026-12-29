package com.mileagetechno.hikarikit.number;

import com.mileagetechno.hikarikit.ComErrorDetail;
import java.util.HashMap;
import java.util.Map;

/**
 * 電話番号・郵便番号の整形。
 *
 * <p>電話番号の固定電話の区切り（市外局番の長さ）は、総務省「電気通信番号指定状況」の
 * 固定電話（0AB～J 番号）のデータによる。元データで市外局番が決まらない番号
 * （まだ使われていない番号の範囲など）はエラーにする。</p>
 */
public final class PhoneNumbers {

    private static final Map<String, Integer> RULES = new HashMap<>();

    static {
        for (String r : PhoneAreaTable.RULES.split(";")) {
            int eq = r.indexOf('=');
            RULES.put(r.substring(0, eq), Integer.parseInt(r.substring(eq + 1)));
        }
    }

    private PhoneNumbers() {
    }

    /**
     * 電話番号をハイフン区切りにする。
     * <ul>
     * <li>受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
     *     （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）</li>
     * <li>固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）</li>
     * <li>携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678</li>
     * <li>0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567</li>
     * </ul>
     * 上のどれにも当たらないものは {@link HikariKitNumberException}。
     */
    public static String formatPhone(String s) {
        try {
            return implFormatPhone(s);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_PHONE_NUMBERS_FORMAT_PHONE, new Object[] {s});
        }
    }

    private static String implFormatPhone(String s) {
        String d = phoneDigits(s);
        if (d == null || !d.startsWith("0")) {
            throw invalid(s, NumberErrorCodes.CANNOT_FORMAT_PHONE);
        }
        int n = d.length();
        if (n == 11 && d.startsWith("0800")) {
            return d.substring(0, 4) + "-" + d.substring(4, 7) + "-" + d.substring(7);
        }
        if (n == 11) {
            String p3 = d.substring(0, 3);
            if (p3.equals("070") || p3.equals("080") || p3.equals("090") || p3.equals("060")
                    || p3.equals("050") || p3.equals("020")) {
                return p3 + "-" + d.substring(3, 7) + "-" + d.substring(7);
            }
        }
        if (n == 10) {
            String p4 = d.substring(0, 4);
            if (p4.equals("0120") || p4.equals("0570") || p4.equals("0990") || p4.equals("0180")) {
                return p4 + "-" + d.substring(4, 7) + "-" + d.substring(7);
            }
            if (d.charAt(1) != '0') {
                for (int k = 6; k >= 2; k--) {
                    Integer len = RULES.get(d.substring(0, k));
                    if (len != null) {
                        return d.substring(0, len) + "-" + d.substring(len, 6) + "-" + d.substring(6);
                    }
                }
            }
        }
        throw invalid(s, NumberErrorCodes.CANNOT_FORMAT_PHONE);
    }

    /** 電話番号として整形できれば true */
    public static boolean isValidPhone(String s) {
        try {
            formatPhone(s);
            return true;
        } catch (HikariKitNumberException e) {
            return false;
        }
    }

    /** 数字だけにする（+81 は 0 に）。使えない文字があれば null */
    private static String phoneDigits(String s) {
        if (s == null) {
            return null;
        }
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c >= '０' && c <= '９') {
                c = (char) (c - 0xFEE0);
            } else if (c == '＋') {
                c = '+';
            }
            if ((c >= '0' && c <= '9') || c == '+') {
                sb.append(c);
            } else if (" 　-‐−ー－―()（）.".indexOf(c) < 0) {
                return null;
            }
        }
        String d = sb.toString();
        if (d.startsWith("+81")) {
            d = "0" + d.substring(3);
        }
        return d.indexOf('+') >= 0 ? null : d;
    }

    /**
     * 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
     * 7 桁でなければ {@link HikariKitNumberException}（実在するかは確かめない）。
     */
    public static String formatPostalCode(String s) {
        try {
            return implFormatPostalCode(s);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE, new Object[] {s});
        }
    }

    private static String implFormatPostalCode(String s) {
        if (s == null) {
            throw invalid(null, NumberErrorCodes.CANNOT_FORMAT_POSTAL);
        }
        String t = s;
        int a = 0;
        int b = t.length();
        while (a < b && (t.charAt(a) == ' ' || t.charAt(a) == '　')) {
            a++;
        }
        while (b > a && (t.charAt(b - 1) == ' ' || t.charAt(b - 1) == '　')) {
            b--;
        }
        t = t.substring(a, b);
        if (t.startsWith("〒")) {
            t = t.substring(1);
        }
        t = CheckDigits.normalize(t);
        if (t.length() != 7) {
            throw invalid(s, NumberErrorCodes.CANNOT_FORMAT_POSTAL);
        }
        for (int i = 0; i < 7; i++) {
            if (t.charAt(i) < '0' || t.charAt(i) > '9') {
                throw invalid(s, NumberErrorCodes.CANNOT_FORMAT_POSTAL);
            }
        }
        return t.substring(0, 3) + "-" + t.substring(3);
    }

    private static HikariKitNumberException invalid(String s, String code) {
        return new HikariKitNumberException(code, "整形できない番号です");
    }
}
