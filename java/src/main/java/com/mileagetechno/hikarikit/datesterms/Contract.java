package com.mileagetechno.hikarikit.datesterms;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.datesterms.TermsUtil.RENEW_LIMIT;
import static com.mileagetechno.hikarikit.datesterms.TermsUtil.TERM_DAYS_MAX;
import static com.mileagetechno.hikarikit.datesterms.TermsUtil.TERM_MONTHS_MAX;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.datescalc.DateCore;
import com.mileagetechno.hikarikit.datescalendar.CompanyCalendar.Cal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/**
 * 契約の期間・更新・通知（関数 id {@code dates.terms.*} のうち契約）。期間 term は {@code 1年}・{@code 6か月}・{@code 90日}・
 * {@code 2週間}・{@code 1年6か月} など。firstDay（初日の扱い）: 0 開始日を初日に入れる・1 入れない（翌日から数える）。
 */
public final class Contract {
    private Contract() {
    }

    private static final String KA = "かヶケカヵ箇";

    /** 期間の読み取り結果（月か日・数） */
    static final class Period {
        final boolean months;
        final long n;

        Period(boolean months, long n) {
            this.months = months;
            this.n = n;
        }
    }

    /**
     * {@code 90日}・{@code 90d}・{@code 3か月}・{@code 3m}・{@code 1年}・{@code 1年6か月}・{@code 2週間}・{@code 1週間3日} など。
     * 月の仲間（年・月）と日の仲間（週・日）を混ぜると PARSE。0 は INVALID。
     */
    static Period parsePeriod(String text) {
        String s = TermsUtil.squash(text);
        if (s.isEmpty()) {
            throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
        }
        int i = 0;
        boolean hasM = false;
        boolean hasD = false;
        long months = 0;
        long days = 0;
        int lastM = -1;
        int lastD = -1;
        while (i < s.length()) {
            if (!TermsUtil.isDigitAt(s, i)) {
                throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
            }
            long[] vj = TermsUtil.digitsAt(s, i, 7);
            long v = vj[0];
            int j = (int) vj[1];
            if (j >= s.length()) {
                throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
            }
            boolean grpM;
            int rank;
            long mult;
            char c = s.charAt(j);
            if (c == '年' || c == 'y') {
                grpM = true;
                rank = 0;
                mult = 12;
                j += 1;
            } else if (KA.indexOf(c) >= 0 && s.startsWith("月", j + 1)) {
                grpM = true;
                rank = 1;
                mult = 1;
                j += 2;
            } else if (c == '月' || c == 'm') {
                grpM = true;
                rank = 1;
                mult = 1;
                j += 1;
            } else if (s.startsWith("週間", j)) {
                grpM = false;
                rank = 0;
                mult = 7;
                j += 2;
            } else if (c == '週' || c == 'w') {
                grpM = false;
                rank = 0;
                mult = 7;
                j += 1;
            } else if (c == '日' || c == 'd') {
                grpM = false;
                rank = 1;
                mult = 1;
                j += 1;
            } else {
                throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
            }
            if (rank <= (grpM ? lastM : lastD)) {
                throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
            }
            if (grpM) {
                lastM = rank;
            } else {
                lastD = rank;
            }
            if (j < s.length() && s.charAt(j) == '間' && !(rank == 0 && !grpM)) {
                j += 1;
            }
            if (grpM) {
                hasM = true;
                months += v * mult;
            } else {
                hasD = true;
                days += v * mult;
            }
            i = j;
        }
        if (hasM && hasD) {
            throw HikariKitError.parse("読み取れません", null, DatesTermsErrorCodes.UNREADABLE);
        }
        if (hasM) {
            if (months == 0) {
                throw HikariKitError.invalidMsg("期間が 0 です", DatesTermsErrorCodes.BAD_TERM_LENGTH);
            }
            if (months > TERM_MONTHS_MAX) {
                throw HikariKitError.range("期間が長すぎます", DatesTermsErrorCodes.TERM_TOO_LONG);
            }
            return new Period(true, months);
        }
        if (days == 0) {
            throw HikariKitError.invalidMsg("期間が 0 です", DatesTermsErrorCodes.BAD_TERM_LENGTH);
        }
        if (days > TERM_DAYS_MAX) {
            throw HikariKitError.range("期間が長すぎます", DatesTermsErrorCodes.TERM_TOO_LONG);
        }
        return new Period(false, days);
    }

    /**
     * base 日（通日）を起算日として n か月（months）・n 日の期間が満了する日（通日）。
     * 民法 143 条: 月は応当日の前日、応当日がなければその月の末日。
     */
    static int periodEnd(int base, Period p) {
        return periodEnd(base, p.months, p.n);
    }

    /**
     * 期間の満了日（通日）。months が true なら n か月、false なら n 日（内部用。勤怠の年次有給休暇の付与日が使う）。
     * 民法 143 条: 月は応当日の前日、応当日がなければその月の末日。
     */
    public static int periodEnd(int base, boolean months, long n) {
        Period p = new Period(months, n);
        if (!p.months) {
            return DateCore.chk((long) base + p.n - 1);
        }
        int[] v = DateCore.fromOrd(base);
        int[] y2 = DateCore.ymAdd(v[0], v[1], p.n);
        if (v[2] <= DateCore.dim(y2[0], y2[1])) {
            return DateCore.toOrd(y2[0], y2[1], v[2]) - 1;
        }
        return DateCore.toOrd(y2[0], y2[1], DateCore.dim(y2[0], y2[1]));
    }

    private static void needFirstDay(int firstDay) {
        TermsUtil.needEnum(firstDay, 0, 1);
    }

    /** 期間の起算日（初日を入れるなら開始日、入れないなら翌日） */
    private static int firstBase(int start, int firstDay) {
        return firstDay == 0 ? start : DateCore.chk((long) start + 1);
    }

    /** 開始日 start から期間 term の契約が満了する日。 */
    public static LocalDate contractEnd(LocalDate start, String term, int firstDay) {
        try {
            return implContractEnd(start, term, firstDay);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_CONTRACT_END, new Object[] {start, term, firstDay});
        }
    }

    private static LocalDate implContractEnd(LocalDate start, String term, int firstDay) {
        needFirstDay(firstDay);
        Period p = parsePeriod(term);
        return DateCore.dateOf(periodEnd(firstBase(DateCore.ordOf(start), firstDay), p));
    }

    /** 引渡日 delivery の翌日から数えた保証期間の満了日。 */
    public static LocalDate warrantyEnd(LocalDate delivery, String term) {
        try {
            return implWarrantyEnd(delivery, term);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_WARRANTY_END, new Object[] {delivery, term});
        }
    }

    private static LocalDate implWarrantyEnd(LocalDate delivery, String term) {
        Period p = parsePeriod(term);
        return DateCore.dateOf(periodEnd(DateCore.chk((long) DateCore.ordOf(delivery) + 1), p));
    }

    /** 更新ごとの期間 term で n 回更新した後の満了日（n=0 は最初の期間の満了日。10,000 回まで）。 */
    public static LocalDate renewalEnd(LocalDate start, String term, int n, int firstDay) {
        try {
            return implRenewalEnd(start, term, n, firstDay);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_RENEWAL_END, new Object[] {start, term, n, firstDay});
        }
    }

    private static LocalDate implRenewalEnd(LocalDate start, String term, int n, int firstDay) {
        needFirstDay(firstDay);
        Period p = parsePeriod(term);
        if (n < 0) {
            throw HikariKitError.invalidMsg("更新の回数が負です", DatesTermsErrorCodes.BAD_COUNT);
        }
        if (n > RENEW_LIMIT) {
            throw HikariKitError.range("更新の回数は 10000 までです", DatesTermsErrorCodes.TOO_MANY_RENEWALS);
        }
        int e = periodEnd(firstBase(DateCore.ordOf(start), firstDay), p);
        for (int i = 0; i < n; i++) {
            e = periodEnd(DateCore.chk((long) e + 1), p);
        }
        return DateCore.dateOf(e);
    }

    /** 日 on を含む期間 [初日, 満了日]（開始日 start から更新を繰り返したもの）。on が start より前なら INVALID。 */
    public static List<LocalDate> currentTerm(LocalDate start, String term, LocalDate on, int firstDay) {
        try {
            return implCurrentTerm(start, term, on, firstDay);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_CURRENT_TERM, new Object[] {start, term, on, firstDay});
        }
    }

    private static List<LocalDate> implCurrentTerm(LocalDate start, String term, LocalDate on, int firstDay) {
        needFirstDay(firstDay);
        Period p = parsePeriod(term);
        int s = DateCore.ordOf(start);
        int o = DateCore.ordOf(on);
        int base = firstBase(s, firstDay);
        if (o < s) {
            throw HikariKitError.invalidMsg("調べる日が開始日より前です", DatesTermsErrorCodes.ON_BEFORE_START);
        }
        int frm = s;
        int e = periodEnd(base, p);
        int cnt = 0;
        while (e < o) {
            frm = DateCore.chk((long) e + 1);
            e = periodEnd(frm, p);
            cnt++;
            if (cnt > RENEW_LIMIT) {
                throw HikariKitError.range("更新の回数が 10000 を超えます", DatesTermsErrorCodes.TOO_MANY_RENEWALS);
            }
        }
        List<LocalDate> out = new ArrayList<LocalDate>();
        out.add(DateCore.dateOf(frm));
        out.add(DateCore.dateOf(e));
        return out;
    }

    /**
     * 基準の日 base（満了日など）から notice（{@code 60日}・{@code 3か月}）さかのぼった通知の期限。
     * endMode は月の戻し方（0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ）、休みの日は adjust で寄せる。
     */
    public static LocalDate noticeDeadline(LocalDate base, String notice, int endMode, String calendar, int adjust) {
        try {
            return implNoticeDeadline(base, notice, endMode, calendar, adjust);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_NOTICE_DEADLINE, new Object[] {base, notice, endMode, calendar, adjust});
        }
    }

    private static LocalDate implNoticeDeadline(LocalDate base, String notice, int endMode, String calendar, int adjust) {
        TermsUtil.needEnum(endMode, 0, 2);
        TermsUtil.needEnum(adjust, 0, 4);
        Period p = parsePeriod(notice);
        Cal cal = TermsUtil.parseCalendar(calendar);
        int b = DateCore.ordOf(base);
        int d = !p.months ? DateCore.chk((long) b - p.n) : TermsUtil.addMonthsOrd(b, -p.n, endMode);
        return DateCore.dateOf(TermsUtil.adjustDay(cal, d, adjust));
    }
}
