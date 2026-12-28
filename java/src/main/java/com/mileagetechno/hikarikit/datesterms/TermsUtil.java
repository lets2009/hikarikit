package com.mileagetechno.hikarikit.datesterms;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Table;
import com.mileagetechno.hikarikit.datescalc.DateCalc;
import com.mileagetechno.hikarikit.datescalc.DateCore;
import com.mileagetechno.hikarikit.datescalendar.CompanyCalendar;
import com.mileagetechno.hikarikit.datescalendar.CompanyCalendar.Cal;

/**
 * 締め・支払い・契約の内部の部品（外に公開しない）。日付は 0001-01-01 を 1 とする通日（整数）で計算する。
 * 会社のカレンダーは {@link CompanyCalendar}（datescalendar）の内部の部品（定義の読み取り・営業日の判定・次の営業日）を使う。
 */
final class TermsUtil {
    private TermsUtil() {
    }

    /** 一覧の要素の上限 */
    static final int LIST_LIMIT = 3700;
    /** 月の一覧の上限（100 年） */
    static final int MONTH_LIMIT = 1200;
    /** 更新の回数の上限 */
    static final int RENEW_LIMIT = 10000;
    /** 期間の上限（1,000 年） */
    static final long TERM_MONTHS_MAX = 12000;
    static final long TERM_DAYS_MAX = 3660000;
    static final long SITE_DAYS_MAX = 3650;
    static final long SITE_MONTHS_MAX = 120;

    private static boolean ws(char c) {
        return c == ' ' || c == '\t' || c == '\r' || c == '\n';
    }

    /** 全角英数を半角にして、空白（全角も）を全部取る。書き方（締めと支払い・期間・サイト）を読む前の整形。 */
    static String squash(String text) {
        String s = Table.fullwidthAsciiToHalf(text);
        StringBuilder sb = new StringBuilder(s.length());
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (!ws(c)) {
                sb.append(c);
            }
        }
        return sb.toString();
    }

    static boolean isDigitAt(String s, int i) {
        if (i >= s.length()) {
            return false;
        }
        char c = s.charAt(i);
        return c >= '0' && c <= '9';
    }

    /** s の i から ASCII の数字を読む → {値, 次の位置}。数字が無い・maxlen 桁を超えるときは PARSE。 */
    static long[] digitsAt(String s, int i, int maxlen) {
        int j = i;
        while (j < s.length() && s.charAt(j) >= '0' && s.charAt(j) <= '9') {
            j++;
        }
        if (j == i || j - i > maxlen) {
            throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
        }
        return new long[] {Long.parseLong(s.substring(i, j)), j};
    }

    /** y 年 m 月の締め日（c=0 や月の日数以上は月末）の通日 */
    static int closeOf(int y, int m, int c) {
        int dm = DateCore.dim(y, m);
        return DateCore.toOrd(y, m, (c == 0 || c >= dm) ? dm : c);
    }

    /** n 日を含む締めの期間の締め日（通日） */
    static int closingOrd(int n, int c) {
        int[] v = DateCore.fromOrd(n);
        int e = closeOf(v[0], v[1], c);
        if (n <= e) {
            return e;
        }
        int[] y2 = DateCore.ymAdd(v[0], v[1], 1);
        return closeOf(y2[0], y2[1], c);
    }

    /** 列挙の番号の確かめ（範囲の検査より先に行う。boundary-rules §4） */
    static void needEnum(long value, int lo, int hi) {
        if (value < lo || value > hi) {
            throw HikariKitError.invalidMsg("番号が不正です", ComErrorCodes.BAD_ENUM);
        }
    }

    /** 通日に月を足す（mode 0 丸める・1 あふれる・2 月末を保つ）。datescalc の公開の API を通す。 */
    static int addMonthsOrd(int n, long k, int mode) {
        if (k > Integer.MAX_VALUE || k < Integer.MIN_VALUE) {
            throw DateCore.rangeError();
        }
        return DateCore.ordOf(DateCalc.addMonths(DateCore.dateOf(n), (int) k, mode));
    }

    static Cal parseCalendar(String text) {
        return CompanyCalendar.parseCalendar(text);
    }

    static boolean isBd(Cal cal, int n) {
        return CompanyCalendar.isBd(cal, n);
    }

    /** 休みの日の寄せ方（dates.calendar.adjust と同じ。定義は読み込み済み）。0 そのまま・1 翌営業日・2 前営業日・
     * 3 翌営業日（月をまたぐなら前営業日）・4 前営業日（月をまたぐなら翌営業日）。 */
    static int adjustDay(Cal cal, int n, int mode) {
        if (mode == 0 || isBd(cal, n)) {
            return n;
        }
        if (mode == 1) {
            return CompanyCalendar.step(cal, n, 1);
        }
        if (mode == 2) {
            return CompanyCalendar.step(cal, n, -1);
        }
        int[] ym = DateCore.fromOrd(n);
        if (mode == 3) {
            int f = CompanyCalendar.step(cal, n, 1);
            int[] fv = DateCore.fromOrd(f);
            return (fv[0] == ym[0] && fv[1] == ym[1]) ? f : CompanyCalendar.step(cal, n, -1);
        }
        int p = CompanyCalendar.step(cal, n, -1);
        int[] pv = DateCore.fromOrd(p);
        return (pv[0] == ym[0] && pv[1] == ym[1]) ? p : CompanyCalendar.step(cal, n, 1);
    }
}
