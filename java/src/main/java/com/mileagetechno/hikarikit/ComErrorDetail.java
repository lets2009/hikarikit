package com.mileagetechno.hikarikit;

import java.lang.reflect.Array;
import java.math.BigInteger;
import java.time.chrono.ChronoLocalDate;
import java.time.chrono.ChronoLocalDateTime;
import java.util.Calendar;
import java.util.Collection;
import java.util.Date;
import java.util.Map;

/**
 * 【内部用。利用者は呼ばない】エラーの文に「どの引数が、どんな値だったか」を足す部品。
 *
 * <p>各分野の公開の関数の出入口で、例外を受けて {@link #look} に指定と引数を渡す。エラー番号から見る引数を選び、
 * 文の末尾に {@code （引数 taxable_income: 負の数）} を足す（{@code getMessage()} が返す）。例外の型・番号・種類・場所・スタックは変えない。
 * 金額・日付・文字列は個人情報になり得るので、値は書かず形（負の数・16 桁の数・12 文字 など）だけを書く。
 * 指定の書き方は tools/error_look.py、書く形は docs/error-detail.md。
 *
 * <p>public なのは、例外の型が分野ごとの包みに分かれていて、包みをまたいで呼ぶ必要があるため。エラーの起きないときは何もしない。
 */
public final class ComErrorDetail {
    private ComErrorDetail() {
    }

    /** 【内部用】見る引数の文を受け取れる例外（各分野の例外が実装する）。 */
    public interface Target {
        /** エラー番号。無ければ null。 */
        String getErrorCode();

        /** 場所（{@code table:3} など）。場所を持たない例外は null。 */
        default String getWhere() {
            return null;
        }

        /** 【内部用】文の末尾に足す文（空なら足さない）を置き直す。利用者は呼ばない。 */
        void internalSetLook(String detail);
    }

    /**
     * 例外に見る引数を付け直して、同じ例外を返す（投げ直すのは呼び出し側）。いちばん外側（利用者が呼んだ関数）の引数で書き直す。
     * 番号の無いエラー・指定に無い番号には付けない（前に付いたものは外す）。
     */
    public static IllegalArgumentException look(IllegalArgumentException e, String spec, Object[] args) {
        if (!(e instanceof Target)) {
            return e;
        }
        Target t = (Target) e;
        String code = t.getErrorCode();
        if (code == null) {
            return e;
        }
        t.internalSetLook(detail(spec, code, args, t.getWhere()));
        return e;
    }

    /** 足す文。見る引数が分からなければ空文字。候補が 2 つ以上でも、エラーの場所が引数の名前（{@code table:3} など）ならその 1 つにする。 */
    static String detail(String spec, String code, Object[] args, String where) {
        int bar = spec.indexOf('|');
        String head = spec.substring(0, bar);
        String at = null;
        for (String x : spec.substring(bar + 1).split(" ")) {
            int eq = x.indexOf('=');
            if (eq > 0 && x.substring(0, eq).equals(code)) {
                at = x.substring(eq + 1);
            }
        }
        if (at == null) {
            return "";
        }
        String[] names = head.split(",");
        String[] parts = at.split("\\.");
        int[] idx = new int[parts.length];
        for (int k = 0; k < parts.length; k++) {
            idx[k] = Integer.parseInt(parts[k]);
        }
        if (where != null) {
            String w = where.split(":", -1)[0];
            int n = 0;
            int[] keep = new int[idx.length];
            for (int i : idx) {
                if (bare(names[i]).equals(w)) {
                    keep[n++] = i;
                }
            }
            if (n > 0) {
                idx = java.util.Arrays.copyOf(keep, n);
            }
        }
        StringBuilder sb = new StringBuilder("（引数 ");
        boolean first = true;
        for (int i : idx) {
            if (i >= args.length) {
                continue;
            }
            String n = names[i];
            char last = n.charAt(n.length() - 1);
            sb.append(first ? "" : "、");
            first = false;
            sb.append(last == '-' ? n.substring(0, n.length() - 1) : bare(n) + ": " + shape(args[i], last == '='));
        }
        return sb.append("）").toString();
    }

    private static String bare(String n) {
        int e = n.length();
        while (e > 0 && (n.charAt(e - 1) == '=' || n.charAt(e - 1) == '-')) {
            e--;
        }
        return n.substring(0, e);
    }

    /** 値の書き方。show が真なら値、偽なら形だけ。 */
    static String shape(Object v, boolean show) {
        if (v == null) {
            return "値なし";
        }
        if (v instanceof Boolean) {
            return show ? v.toString() : "値";
        }
        if (v instanceof Integer || v instanceof Long || v instanceof Short || v instanceof Byte) {
            long n = ((Number) v).longValue();
            return show ? Long.toString(n) : n < 0 ? "負の数" : n == 0 ? "0" : Long.toString(n).length() + " 桁の数";
        }
        if (v instanceof BigInteger) {
            BigInteger b = (BigInteger) v;
            return show ? b.toString() : b.signum() < 0 ? "負の数" : b.signum() == 0 ? "0" : b.toString().length() + " 桁の数";
        }
        if (v instanceof CharSequence) {
            String s = v.toString();
            return s.isEmpty() ? "空の文字列" : s.codePointCount(0, s.length()) + " 文字";
        }
        if (v instanceof Character) {
            return "1 文字";
        }
        if (v instanceof byte[]) {
            return ((byte[]) v).length + " バイト";
        }
        if (v instanceof ChronoLocalDate || v instanceof ChronoLocalDateTime || v instanceof Date || v instanceof Calendar) {
            return "日付";
        }
        if (v instanceof Collection) {
            return ((Collection<?>) v).size() + " 件";
        }
        if (v instanceof Map) {
            return ((Map<?, ?>) v).size() + " 件";
        }
        if (v.getClass().isArray()) {
            return Array.getLength(v) + " 件";
        }
        return "値";
    }
}
