package com.mileagetechno.hikarikit.datesterms;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import com.mileagetechno.hikarikit.datescalc.DateCore;
import com.mileagetechno.hikarikit.datescalc.DatesCalcErrorCodes;
import com.mileagetechno.hikarikit.datescalendar.CompanyCalendar.Cal;
import java.time.LocalDate;

/** 日割りの計算。金額は円の整数、期間は同じ月の中の 2 日（両端を含む）。端数処理 mode: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。 */
public final class Prorate {
    private Prorate() {
    }

    /** 日割りの金額の上限 */
    private static final long AMOUNT_MAX = 1000000000000L;

    /** 引数の検査 → {年, 月, 開始の日, 終了の日} */
    private static int[] prorateArgs(long amount, int a, int b) {
        if (amount < 0) {
            throw HikariKitError.invalidMsg("金額が負です", DatesTermsErrorCodes.NEGATIVE_AMOUNT);
        }
        if (amount > AMOUNT_MAX) {
            throw HikariKitError.range("金額は 10^12 までです", DatesTermsErrorCodes.AMOUNT_TOO_LARGE);
        }
        if (a > b) {
            throw HikariKitError.invalidMsg("開始が終了より後です", DatesCalcErrorCodes.END_BEFORE_START);
        }
        int[] fa = DateCore.fromOrd(a);
        int[] fb = DateCore.fromOrd(b);
        if (fa[0] != fb[0] || fa[1] != fb[1]) {
            throw HikariKitError.invalidMsg("開始と終了は同じ月です", DatesTermsErrorCodes.NOT_SAME_MONTH);
        }
        return new int[] {fa[0], fa[1], fa[2], fb[2]};
    }

    /**
     * 月額 amount を fromDate〜toDate の日数で日割りする。basis: 0 その月の日数で割る・1 30 日で割る（30 日を超えない）。
     * 月の初日から末日までなら amount そのまま。
     */
    public static long prorate(long amount, LocalDate fromDate, LocalDate toDate, int basis, int mode) {
        try {
            return implProrate(amount, fromDate, toDate, basis, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_PRORATE, new Object[] {amount, fromDate, toDate, basis, mode});
        }
    }

    private static long implProrate(long amount, LocalDate fromDate, LocalDate toDate, int basis, int mode) {
        TermsUtil.needEnum(basis, 0, 1);
        TermsUtil.needEnum(mode, 0, 3);
        int a = DateCore.ordOf(fromDate);
        int b = DateCore.ordOf(toDate);
        int[] v = prorateArgs(amount, a, b);
        int dm = DateCore.dim(v[0], v[1]);
        if (v[2] == 1 && v[3] == dm) {
            return amount;
        }
        long days = (long) b - a + 1;
        if (basis == 0) {
            return Num.roundDiv(amount * days, (long) dm, mode);
        }
        return Num.roundDiv(amount * Math.min(days, 30L), 30L, mode);
    }

    /** 月額 amount を営業日の数で日割りする（その月の営業日のうち fromDate〜toDate にある日数 ÷ その月の営業日数）。 */
    public static long prorateBusiness(long amount, LocalDate fromDate, LocalDate toDate, String calendar, int mode) {
        try {
            return implProrateBusiness(amount, fromDate, toDate, calendar, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesTermsErrorCodes.LOOK_TERMS_PRORATE_BUSINESS, new Object[] {amount, fromDate, toDate, calendar, mode});
        }
    }

    private static long implProrateBusiness(long amount, LocalDate fromDate, LocalDate toDate, String calendar, int mode) {
        TermsUtil.needEnum(mode, 0, 3);
        int a = DateCore.ordOf(fromDate);
        int b = DateCore.ordOf(toDate);
        int[] v = prorateArgs(amount, a, b);
        Cal cal = TermsUtil.parseCalendar(calendar);
        int first = DateCore.toOrd(v[0], v[1], 1);
        int last = DateCore.toOrd(v[0], v[1], DateCore.dim(v[0], v[1]));
        long den = 0;
        for (int n = first; n <= last; n++) {
            if (TermsUtil.isBd(cal, n)) {
                den++;
            }
        }
        if (den == 0) {
            throw HikariKitError.invalidMsg("その月に営業日がありません", DatesTermsErrorCodes.NO_BUSINESS_DAY_IN_MONTH);
        }
        long num = 0;
        for (int n = a; n <= b; n++) {
            if (TermsUtil.isBd(cal, n)) {
                num++;
            }
        }
        return Num.roundDiv(amount * num, den, mode);
    }
}
