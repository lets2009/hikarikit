package com.mileagetechno.hikarikit.datesterms;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.datesterms.TermsUtil.MONTH_LIMIT;
import static com.mileagetechno.hikarikit.datesterms.TermsUtil.SITE_DAYS_MAX;
import static com.mileagetechno.hikarikit.datesterms.TermsUtil.SITE_MONTHS_MAX;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Spec;
import com.mileagetechno.hikarikit.date.DateErrorCodes;
import com.mileagetechno.hikarikit.datescalc.DateCore;
import com.mileagetechno.hikarikit.datescalendar.CompanyCalendar.Cal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * 締めと支払い（関数 id {@code dates.terms.*} のうち締め・支払日・サイト）。
 * 締め日 closingDay は 0〜31（0 と 31 は月末）。カレンダー calendar は会社のカレンダーの定義の文字列（空文字は全部の日が営業日）。
 * 休みの日の寄せ方 adjust: 0 そのまま・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌）。
 * 月度の名づけ naming: 0 期間の終わりの月・1 期間の始まりの月（締め日 0〜28 だけ）。
 */
public final class Terms {
    private Terms() {
    }

    /** close: 締め日（0 は月末）。after と pay: 締めの月から何か月後の何日（0 は月末）か。days: 締め日から何日後か（どちらか一方） */
    static final class TermsRule {
        final int close;
        final int after;
        final int pay;
        final int days; // 0 なら days 形式ではない（days は 1 以上）

        TermsRule(int close, int after, int pay, int days) {
            this.close = close;
            this.after = after;
            this.pay = pay;
            this.days = days;
        }

        String spec() {
            if (days != 0) {
                return "close=" + close + ";days=" + days;
            }
            return "close=" + close + ";after=" + after + ";pay=" + pay;
        }

        String japanese() {
            String c = close == 0 ? "月末" : close + "日";
            if (days != 0) {
                return c + "締め" + days + "日後払い";
            }
            String p = pay == 0 ? "末" : pay + "日";
            String[] names = {"当月", "翌月", "翌々月"};
            String a = after <= 2 ? names[after] : after + "か月後の";
            return c + "締め" + a + p + "払い";
        }
    }

    private static int day31(long v) {
        return v == 31 ? 0 : (int) v;
    }

    private static TermsRule specTerms(String text) {
        Map<String, String> spec = Spec.parse(text, "close", "after", "pay", "days");
        long close = Spec.specInt(spec, "close", 0L, 31L);
        if (spec.containsKey("days")) {
            if (spec.containsKey("after")) {
                throw HikariKitError.invalid("after", "不正な値です", DatesTermsErrorCodes.SPEC_KEY_NOT_ALLOWED);
            }
            if (spec.containsKey("pay")) {
                throw HikariKitError.invalid("pay", "不正な値です", DatesTermsErrorCodes.SPEC_KEY_NOT_ALLOWED);
            }
            return new TermsRule(day31(close), 0, 0, (int) Spec.specInt(spec, "days", 1L, SITE_DAYS_MAX));
        }
        long after = Spec.specInt(spec, "after", 0L, 120L);
        long pay = Spec.specInt(spec, "pay", 0L, 31L);
        return new TermsRule(day31(close), (int) after, day31(pay), 0);
    }

    private static final String KA = "かヶケカヵ箇";
    private static final String[] PAY_SUFFIX = {"", "お支払い", "お支払", "支払い", "支払", "払い", "払", "振込み", "振込"};

    private static boolean isPaySuffix(String rest) {
        for (String w : PAY_SUFFIX) {
            if (rest.equals(w)) {
                return true;
            }
        }
        return false;
    }

    /** {@code 月末日} {@code 月末} {@code 末日} {@code 末} {@code N日} を読む → {日・0 は月末, 次の位置}。読めなければ null。 */
    private static int[] dayAt(String s, int i) {
        String[] ws = {"月末日", "月末", "末日", "末"};
        for (String w : ws) {
            if (s.startsWith(w, i)) {
                return new int[] {0, i + w.length()};
            }
        }
        if (TermsUtil.isDigitAt(s, i)) {
            long[] nj = TermsUtil.digitsAt(s, i, 3);
            int j = (int) nj[1];
            if (j < s.length() && s.charAt(j) == '日') {
                long n = nj[0];
                if (n < 1 || n > 31) {
                    throw HikariKitError.invalidMsg("日は 1〜31 です", DatesTermsErrorCodes.BAD_CLOSING_DAY);
                }
                return new int[] {day31(n), j + 1};
            }
        }
        return null;
    }

    private static TermsRule phrasePay(String s, int i, int close, int after) {
        int[] got = dayAt(s, i);
        if (got == null) {
            throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
        }
        if (!isPaySuffix(s.substring(got[1]))) {
            throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
        }
        return new TermsRule(close, after, got[0], 0);
    }

    private static TermsRule phraseTerms(String text) {
        String s = TermsUtil.squash(text).replace("〆", "締め");
        if (s.startsWith("毎月")) {
            s = s.substring(2);
        }
        int[] got = dayAt(s, 0);
        if (got == null) {
            throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
        }
        int close = got[0];
        int i = got[1];
        if (s.startsWith("締め", i)) {
            i += 2;
        } else if (s.startsWith("締", i)) {
            i += 1;
        } else {
            throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
        }
        // N日後払い・N日サイト
        if (TermsUtil.isDigitAt(s, i)) {
            long[] nj = TermsUtil.digitsAt(s, i, 4);
            long n = nj[0];
            int j = (int) nj[1];
            if (j < s.length() && s.charAt(j) == '日' && (s.startsWith("後", j + 1) || s.startsWith("サイト", j + 1))) {
                if (n < 1 || n > SITE_DAYS_MAX) {
                    throw HikariKitError.invalidMsg("日数は 1〜3650 です", DatesTermsErrorCodes.BAD_TERM_LENGTH);
                }
                j = s.startsWith("後", j + 1) ? j + 2 : j + 4;
                if (!isPaySuffix(s.substring(j))) {
                    throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
                }
                return new TermsRule(close, 0, 0, (int) n);
            }
            if (j < s.length() && KA.indexOf(s.charAt(j)) >= 0 && s.startsWith("月後", j + 1)) {
                if (n < 1 || n > 120) {
                    throw HikariKitError.invalidMsg("月数は 1〜120 です", DatesTermsErrorCodes.BAD_TERM_LENGTH);
                }
                int after = (int) n;
                i = j + 3;
                if (s.startsWith("の", i)) {
                    i += 1;
                }
                return phrasePay(s, i, close, after);
            }
        }
        String[] ws = {"翌々月", "翌翌月", "翌月", "当月"};
        int[] as = {2, 2, 1, 0};
        for (int k = 0; k < ws.length; k++) {
            if (s.startsWith(ws[k], i)) {
                return phrasePay(s, i + ws[k].length(), close, as[k]);
            }
        }
        throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
    }

    /** 締めと支払いの書き方（日本語か {@code close=…;after=…;pay=…} の spec）を読む。 */
    static TermsRule readTerms(String text) {
        return text.indexOf('=') >= 0 ? specTerms(text) : phraseTerms(text);
    }

    private static void needClose(long c) {
        if (c < 0 || c > 31) {
            throw HikariKitError.invalidMsg("締め日は 0〜31 です（0 と 31 は月末）", DatesTermsErrorCodes.BAD_CLOSING_DAY);
        }
    }

    /** y 年 m 月の締めの期間の初日（前の月の締め日の翌日） */
    private static int prevCloseNextDay(int y, int m, int c) {
        if (y == 1 && m == 1) {
            if (c == 0 || c >= 31) {
                return 1;
            }
            throw HikariKitError.range("0001-01 より前の締め日は扱えません", DateErrorCodes.DATE_OUT_OF_RANGE);
        }
        int[] p = DateCore.ymAdd(y, m, -1);
        return TermsUtil.closeOf(p[0], p[1], c) + 1;
    }

    static int payOrd(int n, TermsRule t) {
        int e = TermsUtil.closingOrd(n, t.close);
        if (t.days != 0) {
            return DateCore.chk((long) e + t.days);
        }
        int[] v = DateCore.fromOrd(e);
        int[] y2 = DateCore.ymAdd(v[0], v[1], t.after);
        return TermsUtil.closeOf(y2[0], y2[1], t.pay);
    }

    private static void needNaming(int c, int naming) {
        // 期間の始まりの月で名づけるのは締め日 0〜28 だけ
        if (naming == 1 && c > 28) {
            throw HikariKitError.invalidMsg("期間の始まりの月で名づけるのは締め日 0〜28 だけです", DatesTermsErrorCodes.NAMING_CLOSING_DAY);
        }
    }

    /** 締めと支払いの書き方を spec（{@code close=20;after=1;pay=10}）にする。 */
    public static String parse(String text) {
        try {
            return implParse(text);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_PARSE, new Object[] {text});
        }
    }

    private static String implParse(String text) {
        return readTerms(text).spec();
    }

    /** 書き方か spec を日本語の書き方（{@code 20日締め翌月10日払い}）にする。 */
    public static String format(String text) {
        try {
            return implFormat(text);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_FORMAT, new Object[] {text});
        }
    }

    private static String implFormat(String text) {
        return readTerms(text).japanese();
    }

    /** date を含む締めの期間の締め日。 */
    public static LocalDate closingDate(LocalDate date, long closingDay) {
        try {
            return implClosingDate(date, closingDay);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_CLOSING_DATE, new Object[] {date, closingDay});
        }
    }

    private static LocalDate implClosingDate(LocalDate date, long closingDay) {
        needClose(closingDay);
        return DateCore.dateOf(TermsUtil.closingOrd(DateCore.ordOf(date), (int) closingDay));
    }

    /** date を含む締めの期間 [初日, 締め日]。 */
    public static List<LocalDate> closingPeriod(LocalDate date, long closingDay) {
        try {
            return implClosingPeriod(date, closingDay);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_CLOSING_PERIOD, new Object[] {date, closingDay});
        }
    }

    private static List<LocalDate> implClosingPeriod(LocalDate date, long closingDay) {
        needClose(closingDay);
        int e = TermsUtil.closingOrd(DateCore.ordOf(date), (int) closingDay);
        int[] v = DateCore.fromOrd(e);
        List<LocalDate> out = new ArrayList<LocalDate>();
        out.add(DateCore.dateOf(prevCloseNextDay(v[0], v[1], (int) closingDay)));
        out.add(DateCore.dateOf(e));
        return out;
    }

    /** 年月 fromYm〜toYm（{@code YYYY-MM}）の月ごとの締め日の一覧。1,200 か月まで。 */
    public static List<LocalDate> closingDates(String fromYm, String toYm, int closingDay) {
        try {
            return implClosingDates(fromYm, toYm, closingDay);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_CLOSING_DATES, new Object[] {fromYm, toYm, closingDay});
        }
    }

    private static List<LocalDate> implClosingDates(String fromYm, String toYm, int closingDay) {
        int[] a = DateCore.parseYm(fromYm);
        int[] b = DateCore.parseYm(toYm);
        needClose(closingDay);
        long cnt = ((long) b[0] * 12 + b[1]) - ((long) a[0] * 12 + a[1]) + 1;
        if (cnt > MONTH_LIMIT) {
            throw HikariKitError.range("月の一覧は 1200 か月までです", DatesTermsErrorCodes.TOO_MANY_MONTHS);
        }
        List<LocalDate> out = new ArrayList<LocalDate>();
        for (long k = 0; k < Math.max(cnt, 0L); k++) {
            int[] ym = DateCore.ymAdd(a[0], a[1], k);
            out.add(DateCore.dateOf(TermsUtil.closeOf(ym[0], ym[1], closingDay)));
        }
        return out;
    }

    /** date の月度（{@code YYYY-MM}）。naming 0 は期間の終わりの月、1 は期間の始まりの月（締め日 0〜28 だけ）。 */
    public static String fiscalMonth(LocalDate date, int closingDay, int naming) {
        try {
            return implFiscalMonth(date, closingDay, naming);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_FISCAL_MONTH, new Object[] {date, closingDay, naming});
        }
    }

    private static String implFiscalMonth(LocalDate date, int closingDay, int naming) {
        TermsUtil.needEnum(naming, 0, 1);
        needClose(closingDay);
        needNaming(closingDay, naming);
        int[] v = DateCore.fromOrd(TermsUtil.closingOrd(DateCore.ordOf(date), closingDay));
        int y = v[0];
        int m = v[1];
        if (naming == 1 && closingDay != 0) {
            int[] ym = DateCore.ymAdd(y, m, -1);
            y = ym[0];
            m = ym[1];
        }
        return DateCore.fmtYm(y, m);
    }

    /** 月度 ym（{@code YYYY-MM}）の期間 [初日, 末日]。 */
    public static List<LocalDate> fiscalMonthRange(String ym, int closingDay, int naming) {
        try {
            return implFiscalMonthRange(ym, closingDay, naming);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_FISCAL_MONTH_RANGE, new Object[] {ym, closingDay, naming});
        }
    }

    private static List<LocalDate> implFiscalMonthRange(String ym, int closingDay, int naming) {
        TermsUtil.needEnum(naming, 0, 1);
        int[] v = DateCore.parseYm(ym);
        int y = v[0];
        int m = v[1];
        needClose(closingDay);
        needNaming(closingDay, naming);
        List<LocalDate> out = new ArrayList<LocalDate>();
        if (naming == 1 && closingDay != 0) {
            int[] n = DateCore.ymAdd(y, m, 1);
            out.add(DateCore.dateOf((long) TermsUtil.closeOf(y, m, closingDay) + 1));
            out.add(DateCore.dateOf(TermsUtil.closeOf(n[0], n[1], closingDay)));
            return out;
        }
        out.add(DateCore.dateOf(prevCloseNextDay(y, m, closingDay)));
        out.add(DateCore.dateOf(TermsUtil.closeOf(y, m, closingDay)));
        return out;
    }

    /** 取引日 date の支払日。terms は締めと支払いの書き方、calendar は会社のカレンダーの定義、adjust は休みの日の寄せ方（0〜4）。 */
    public static LocalDate paymentDate(LocalDate date, String terms, String calendar, int adjust) {
        try {
            return implPaymentDate(date, terms, calendar, adjust);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_PAYMENT_DATE, new Object[] {date, terms, calendar, adjust});
        }
    }

    private static LocalDate implPaymentDate(LocalDate date, String terms, String calendar, int adjust) {
        TermsUtil.needEnum(adjust, 0, 4);
        TermsRule t = readTerms(terms);
        Cal cal = TermsUtil.parseCalendar(calendar);
        return DateCore.dateOf(TermsUtil.adjustDay(cal, payOrd(DateCore.ordOf(date), t), adjust));
    }

    /** 年月 fromYm〜toYm の月ごとの支払日の一覧（その月の締め日の分）。1,200 か月まで。 */
    public static List<LocalDate> paymentDates(String fromYm, String toYm, String terms, String calendar, int adjust) {
        try {
            return implPaymentDates(fromYm, toYm, terms, calendar, adjust);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_PAYMENT_DATES, new Object[] {fromYm, toYm, terms, calendar, adjust});
        }
    }

    private static List<LocalDate> implPaymentDates(String fromYm, String toYm, String terms, String calendar, int adjust) {
        TermsUtil.needEnum(adjust, 0, 4);
        int[] a = DateCore.parseYm(fromYm);
        int[] b = DateCore.parseYm(toYm);
        TermsRule t = readTerms(terms);
        Cal cal = TermsUtil.parseCalendar(calendar);
        long cnt = ((long) b[0] * 12 + b[1]) - ((long) a[0] * 12 + a[1]) + 1;
        if (cnt > MONTH_LIMIT) {
            throw HikariKitError.range("月の一覧は 1200 か月までです", DatesTermsErrorCodes.TOO_MANY_MONTHS);
        }
        List<LocalDate> out = new ArrayList<LocalDate>();
        for (long k = 0; k < Math.max(cnt, 0L); k++) {
            int[] ym = DateCore.ymAdd(a[0], a[1], k);
            out.add(DateCore.dateOf(TermsUtil.adjustDay(cal, payOrd(TermsUtil.closeOf(ym[0], ym[1], t.close), t), adjust)));
        }
        return out;
    }

    /** 手形のサイト（{@code 90日}・{@code 3か月}・{@code 90d}・{@code 3m}）の満期日。休みの日は adjust で寄せる。 */
    public static LocalDate billDueDate(LocalDate date, String site, String calendar, int adjust) {
        try {
            return implBillDueDate(date, site, calendar, adjust);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_BILL_DUE_DATE, new Object[] {date, site, calendar, adjust});
        }
    }

    private static LocalDate implBillDueDate(LocalDate date, String site, String calendar, int adjust) {
        TermsUtil.needEnum(adjust, 0, 4);
        String s = TermsUtil.squash(site);
        if (s.isEmpty()) {
            throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
        }
        long[] vj = TermsUtil.digitsAt(s, 0, 6);
        long v = vj[0];
        String rest = s.substring((int) vj[1]);
        boolean days;
        if (rest.equals("日") || rest.equals("d") || rest.equals("日間")) {
            days = true;
        } else if (rest.equals("m") || rest.equals("か月") || rest.equals("ヶ月") || rest.equals("ケ月") || rest.equals("カ月")
                || rest.equals("ヵ月") || rest.equals("箇月") || rest.equals("月")) {
            days = false;
        } else {
            throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
        }
        if (v < 1) {
            throw HikariKitError.invalidMsg("サイトは 1 以上です", DatesTermsErrorCodes.BAD_TERM_LENGTH);
        }
        Cal cal = TermsUtil.parseCalendar(calendar);
        int base = DateCore.ordOf(date);
        int d;
        if (days) {
            if (v > SITE_DAYS_MAX) {
                throw HikariKitError.range("日数は 3650 までです", DatesTermsErrorCodes.TERM_TOO_LONG);
            }
            d = DateCore.chk(base + v);
        } else {
            if (v > SITE_MONTHS_MAX) {
                throw HikariKitError.range("月数は 120 までです", DatesTermsErrorCodes.TERM_TOO_LONG);
            }
            d = TermsUtil.addMonthsOrd(base, v, 0);
        }
        return DateCore.dateOf(TermsUtil.adjustDay(cal, d, adjust));
    }
}
