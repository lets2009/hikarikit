package com.mileagetechno.hikarikit.datescalc;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.datescalc.DateCore.LIST_LIMIT;
import static com.mileagetechno.hikarikit.datescalc.DateCore.WAREKI_MAX_YEAR;
import static com.mileagetechno.hikarikit.datescalc.DateCore.WAREKI_MIN_YEAR;
import static com.mileagetechno.hikarikit.datescalc.DateCore.dateOf;
import static com.mileagetechno.hikarikit.datescalc.DateCore.dim;
import static com.mileagetechno.hikarikit.datescalc.DateCore.fromOrd;
import static com.mileagetechno.hikarikit.datescalc.DateCore.invalid;
import static com.mileagetechno.hikarikit.datescalc.DateCore.isDig;
import static com.mileagetechno.hikarikit.datescalc.DateCore.isLeap;
import static com.mileagetechno.hikarikit.datescalc.DateCore.isoWd;
import static com.mileagetechno.hikarikit.datescalc.DateCore.needMonth;
import static com.mileagetechno.hikarikit.datescalc.DateCore.needYear;
import static com.mileagetechno.hikarikit.datescalc.DateCore.ordOf;
import static com.mileagetechno.hikarikit.datescalc.DateCore.parseError;
import static com.mileagetechno.hikarikit.datescalc.DateCore.rangeError;
import static com.mileagetechno.hikarikit.datescalc.DateCore.toOrd;
import static com.mileagetechno.hikarikit.datescalc.DateCore.ymAdd;

import com.mileagetechno.hikarikit.date.DateErrorCodes;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.date.HikariKitDateException;
import com.mileagetechno.hikarikit.datescalc.DateCore.EraRow;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/**
 * 日付の計算：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
 * 関数 id は {@code dates.calc.*}・{@code dates.wareki.era_*}・{@code dates.ages.school_grade}。
 *
 * <p>日付は {@link LocalDate} で受け渡す。範囲は 0001-01-01〜9999-12-31（外は RANGE）。
 * 列挙の番号（曜日の番号・月末の扱いなど）の誤りは INVALID。誤りはすべて {@link HikariKitDateException}（kind で種類が分かる）。
 * 仕様は 説明書_日付の拡充モジュール.md。
 */
public final class DateCalc {
    private DateCalc() {
    }

    /** 曜日の番号の付け方: 1=月 … 7=日 */
    public static final int WEEKDAY_ISO = 0;
    /** 曜日の番号の付け方: 0=日 … 6=土 */
    public static final int WEEKDAY_SUN0 = 1;
    /** 曜日の名前: 月 */
    public static final int NAME_SHORT = 0;
    /** 曜日の名前: 月曜日 */
    public static final int NAME_LONG = 1;
    /** 曜日の名前: Mon */
    public static final int NAME_EN3 = 2;
    /** 曜日の名前: Monday */
    public static final int NAME_EN = 3;
    /** 月末の扱い: 丸める（1/31+1か月→2/28） */
    public static final int END_CLAMP = 0;
    /** 月末の扱い: あふれる（1/31+1か月→3/3） */
    public static final int END_OVERFLOW = 1;
    /** 月末の扱い: 月末を保つ（2/28+1か月→3/31） */
    public static final int END_KEEP = 2;
    /** 2/29 の扱い: 2/28 */
    public static final int LEAP_FEB28 = 0;
    /** 2/29 の扱い: 3/1 */
    public static final int LEAP_MAR1 = 1;
    /** 週の始まり: 月曜 */
    public static final int WEEK_MON = 0;
    /** 週の始まり: 日曜 */
    public static final int WEEK_SUN = 1;

    private static final String STEMS = "甲乙丙丁戊己庚辛壬癸";
    private static final String BRANCHES = "子丑寅卯辰巳午未申酉戌亥";

    // ---------------------------------------------------------------- 内部
    /** 通日に月を足す（mode 0 丸める・1 あふれる・2 月末を保つ） */
    static long addMonthsOrd(int n, long k, int mode) {
        if (mode < 0 || mode > 2) {
            throw invalid("月末の扱いは 0・1・2 です", ComErrorCodes.BAD_ENUM);
        }
        int[] v = fromOrd(n);
        int[] ym = ymAdd(v[0], v[1], k);
        int dm = dim(ym[0], ym[1]);
        if (mode == 1 && v[2] > dm) {
            return (long) toOrd(ym[0], ym[1], dm) + (v[2] - dm);
        }
        if (mode == 2 && v[2] == dim(v[0], v[1])) {
            return toOrd(ym[0], ym[1], dm);
        }
        return toOrd(ym[0], ym[1], Math.min(v[2], dm));
    }

    private static int diffMonthsOrd(int a, int b) {
        if (b < a) {
            return -diffMonthsOrd(b, a);
        }
        int[] f = fromOrd(a);
        int[] t = fromOrd(b);
        int m0 = (t[0] * 12 + t[1]) - (f[0] * 12 + f[1]);
        return addMonthsOrd(a, m0, 0) <= b ? m0 : m0 - 1;
    }

    private static int weekOffset(int n, int start) {
        if (start == 0) {
            return isoWd(n) - 1;
        }
        if (start == 1) {
            return isoWd(n) % 7;
        }
        throw invalid("週の始まりは 0（月曜）か 1（日曜）です", ComErrorCodes.BAD_ENUM);
    }

    private static void needStart(int sm) {
        if (sm < 1 || sm > 12) {
            throw invalid("年度の始まりの月は 1〜12 です", DatesCalcErrorCodes.BAD_FISCAL_START_MONTH);
        }
    }

    /** {年, 月, 年度の最初の月から何か月目か（0〜11）} */
    private static int[] fiscalK(int n, int sm) {
        int[] v = fromOrd(n);
        return new int[] {v[0], v[1], Math.floorMod(v[1] - sm, 12)};
    }

    private static EraRow eraByName(String tok) {
        for (EraRow e : DateCore.ERAS) {
            if (tok.equals(e.name) || tok.equals(e.one)) {
                return e;
            }
            if (tok.length() == 1 && tok.charAt(0) < 128) {
                char c = Character.toUpperCase(tok.charAt(0));
                if (c >= 'A' && c <= 'Z' && String.valueOf(c).equals(e.abbr)) {
                    return e;
                }
            }
        }
        return null;
    }

    // ---------------------------------------------------------------- 曜日
    /** 曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土。 */
    public static int weekday(LocalDate date, int style) {
        try {
            return implWeekday(date, style);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_WEEKDAY, new Object[] {date, style});
        }
    }

    private static int implWeekday(LocalDate date, int style) {
        int w = isoWd(ordOf(date));
        if (style == 0) {
            return w;
        }
        if (style == 1) {
            return w % 7;
        }
        throw invalid("style は 0 か 1 です", ComErrorCodes.BAD_ENUM);
    }

    /** 曜日の名前。style 0 {@code 月}・1 {@code 月曜日}・2 {@code Mon}・3 {@code Monday}。 */
    public static String weekdayName(LocalDate date, int style) {
        try {
            return implWeekdayName(date, style);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_WEEKDAY_NAME, new Object[] {date, style});
        }
    }

    private static String implWeekdayName(LocalDate date, int style) {
        int w = isoWd(ordOf(date)) - 1;
        switch (style) {
            case 0:
                return DateCore.WD_KANJI.substring(w, w + 1);
            case 1:
                return DateCore.WD_KANJI.substring(w, w + 1) + "曜日";
            case 2:
                return DateCore.WD_EN3[w];
            case 3:
                return DateCore.WD_EN[w];
            default:
                throw invalid("style は 0〜3 です", ComErrorCodes.BAD_ENUM);
        }
    }

    /** 土曜か日曜か。 */
    public static boolean isWeekend(LocalDate date) {
        try {
            return implIsWeekend(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_IS_WEEKEND, new Object[] {date});
        }
    }

    private static boolean implIsWeekend(LocalDate date) {
        return isoWd(ordOf(date)) >= 6;
    }

    /** その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める。 */
    public static LocalDate nextWeekday(LocalDate date, int weekday, boolean include) {
        try {
            return implNextWeekday(date, weekday, include);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_NEXT_WEEKDAY, new Object[] {date, weekday, include});
        }
    }

    private static LocalDate implNextWeekday(LocalDate date, int weekday, boolean include) {
        int n = ordOf(date);
        if (weekday < 1 || weekday > 7) {
            throw invalid("曜日は 1〜7 です", ComErrorCodes.BAD_ENUM);
        }
        int delta = Math.floorMod(weekday - isoWd(n), 7);
        if (delta == 0 && !include) {
            delta = 7;
        }
        return dateOf((long) n + delta);
    }

    /** その日より前の最初の ○曜日。 */
    public static LocalDate prevWeekday(LocalDate date, int weekday, boolean include) {
        try {
            return implPrevWeekday(date, weekday, include);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_PREV_WEEKDAY, new Object[] {date, weekday, include});
        }
    }

    private static LocalDate implPrevWeekday(LocalDate date, int weekday, boolean include) {
        int n = ordOf(date);
        if (weekday < 1 || weekday > 7) {
            throw invalid("曜日は 1〜7 です", ComErrorCodes.BAD_ENUM);
        }
        int delta = Math.floorMod(isoWd(n) - weekday, 7);
        if (delta == 0 && !include) {
            delta = 7;
        }
        return dateOf((long) n - delta);
    }

    /** 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID。 */
    public static LocalDate nthWeekday(int year, int month, int n, int weekday) {
        try {
            return implNthWeekday(year, month, n, weekday);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_NTH_WEEKDAY, new Object[] {year, month, n, weekday});
        }
    }

    private static LocalDate implNthWeekday(int year, int month, int n, int weekday) {
        needMonth(month);
        if (weekday < 1 || weekday > 7 || n == 0 || n > 5 || n < -5) {
            throw invalid("n か曜日が範囲外です", DatesCalcErrorCodes.BAD_NTH_OR_WEEKDAY);
        }
        needYear(year);
        int first = toOrd(year, month, 1);
        int dm = dim(year, month);
        int day;
        if (n > 0) {
            day = 1 + Math.floorMod(weekday - isoWd(first), 7) + 7 * (n - 1);
        } else {
            day = dm - Math.floorMod(isoWd(first + dm - 1) - weekday, 7) - 7 * (-n - 1);
        }
        if (day < 1 || day > dm) {
            throw invalid("その月に該当の日がありません", DatesCalcErrorCodes.NO_SUCH_WEEKDAY_IN_MONTH);
        }
        return dateOf(first + day - 1);
    }

    // ---------------------------------------------------------------- 足し引き
    /** n 日後（負なら前）。 */
    public static LocalDate addDays(LocalDate date, int n) {
        try {
            return implAddDays(date, n);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ADD_DAYS, new Object[] {date, n});
        }
    }

    private static LocalDate implAddDays(LocalDate date, int n) {
        return dateOf((long) ordOf(date) + n);
    }

    /** n 週間後。 */
    public static LocalDate addWeeks(LocalDate date, int n) {
        try {
            return implAddWeeks(date, n);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ADD_WEEKS, new Object[] {date, n});
        }
    }

    private static LocalDate implAddWeeks(LocalDate date, int n) {
        return dateOf((long) ordOf(date) + 7L * n);
    }

    /** n か月後（endMode: 0 丸める・1 あふれる・2 月末を保つ）。 */
    public static LocalDate addMonths(LocalDate date, int n, int endMode) {
        try {
            return implAddMonths(date, n, endMode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ADD_MONTHS, new Object[] {date, n, endMode});
        }
    }

    private static LocalDate implAddMonths(LocalDate date, int n, int endMode) {
        return dateOf(addMonthsOrd(ordOf(date), n, endMode));
    }

    /** n か月後（月末は丸める）。 */
    public static LocalDate addMonths(LocalDate date, int n) {
        return addMonths(date, n, END_CLAMP);
    }

    /** 年を足す。2/29 だけ leapMode（0: 2/28、1: 3/1）で扱う。 */
    public static LocalDate addYears(LocalDate date, int n, int leapMode) {
        try {
            return implAddYears(date, n, leapMode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ADD_YEARS, new Object[] {date, n, leapMode});
        }
    }

    private static LocalDate implAddYears(LocalDate date, int n, int leapMode) {
        if (leapMode != 0 && leapMode != 1) {
            throw invalid("leap_mode は 0 か 1 です", ComErrorCodes.BAD_ENUM);
        }
        int[] v = fromOrd(ordOf(date));
        long y2 = (long) v[0] + n;
        needYear(y2);
        int y = (int) y2;
        if (v[1] == 2 && v[2] == 29 && !isLeap(y)) {
            return dateOf(leapMode == 0 ? toOrd(y, 2, 28) : toOrd(y, 3, 1));
        }
        return dateOf(toOrd(y, v[1], v[2]));
    }

    /** 年を足す（2/29 は 2/28 に）。 */
    public static LocalDate addYears(LocalDate date, int n) {
        return addYears(date, n, LEAP_FEB28);
    }

    /** 年・月・日を順に足す（年と月は月に直して endMode で足し、そのあと日を足す）。 */
    public static LocalDate addYmd(LocalDate date, int years, int months, int days, int endMode) {
        try {
            return implAddYmd(date, years, months, days, endMode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ADD_YMD, new Object[] {date, years, months, days, endMode});
        }
    }

    private static LocalDate implAddYmd(LocalDate date, int years, int months, int days, int endMode) {
        long r = addMonthsOrd(ordOf(date), (long) years * 12 + months, endMode);
        return dateOf(r + days);
    }

    // ---------------------------------------------------------------- 差
    /** 日数の差（to - from）。 */
    public static int diffDays(LocalDate from, LocalDate to) {
        try {
            return implDiffDays(from, to);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DIFF_DAYS, new Object[] {from, to});
        }
    }

    private static int implDiffDays(LocalDate from, LocalDate to) {
        int b = ordOf(to);
        int a = ordOf(from);
        return b - a;
    }

    /** 週数の差（0 の方へ切り捨て）。 */
    public static int diffWeeks(LocalDate from, LocalDate to) {
        try {
            return implDiffWeeks(from, to);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DIFF_WEEKS, new Object[] {from, to});
        }
    }

    private static int implDiffWeeks(LocalDate from, LocalDate to) {
        int b = ordOf(to);
        int a = ordOf(from);
        return (b - a) / 7;
    }

    /** 満の月数（addMonths(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）。 */
    public static int diffMonths(LocalDate from, LocalDate to) {
        try {
            return implDiffMonths(from, to);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DIFF_MONTHS, new Object[] {from, to});
        }
    }

    private static int implDiffMonths(LocalDate from, LocalDate to) {
        int b = ordOf(to);
        int a = ordOf(from);
        return diffMonthsOrd(a, b);
    }

    /** 満の年数（満の月数を 12 で 0 の方へ切り捨て）。 */
    public static int diffYears(LocalDate from, LocalDate to) {
        try {
            return implDiffYears(from, to);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DIFF_YEARS, new Object[] {from, to});
        }
    }

    private static int implDiffYears(LocalDate from, LocalDate to) {
        int b = ordOf(to);
        int a = ordOf(from);
        return diffMonthsOrd(a, b) / 12;
    }

    /** {年, 月, 日} の差。to が from より前なら INVALID。 */
    public static List<Integer> diffYmd(LocalDate from, LocalDate to) {
        try {
            return implDiffYmd(from, to);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DIFF_YMD, new Object[] {from, to});
        }
    }

    private static List<Integer> implDiffYmd(LocalDate from, LocalDate to) {
        int a = ordOf(from);
        int b = ordOf(to);
        if (b < a) {
            throw invalid("終了日が開始日より前です", DatesCalcErrorCodes.END_BEFORE_START);
        }
        int m = diffMonthsOrd(a, b);
        long base = addMonthsOrd(a, m, 0);
        return Arrays.asList(m / 12, m % 12, (int) (b - base));
    }

    // ---------------------------------------------------------------- 月・年
    /** 月の 1 日。 */
    public static LocalDate firstOfMonth(LocalDate date) {
        try {
            return implFirstOfMonth(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_FIRST_OF_MONTH, new Object[] {date});
        }
    }

    private static LocalDate implFirstOfMonth(LocalDate date) {
        int[] v = fromOrd(ordOf(date));
        return dateOf(toOrd(v[0], v[1], 1));
    }

    /** 月末日。 */
    public static LocalDate endOfMonth(LocalDate date) {
        try {
            return implEndOfMonth(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_END_OF_MONTH, new Object[] {date});
        }
    }

    private static LocalDate implEndOfMonth(LocalDate date) {
        int[] v = fromOrd(ordOf(date));
        return dateOf(toOrd(v[0], v[1], dim(v[0], v[1])));
    }

    /** 月の日数。 */
    public static int daysInMonth(int year, int month) {
        try {
            return implDaysInMonth(year, month);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DAYS_IN_MONTH, new Object[] {year, month});
        }
    }

    private static int implDaysInMonth(int year, int month) {
        needMonth(month);
        needYear(year);
        return dim(year, month);
    }

    /** うるう年か。 */
    public static boolean isLeapYear(int year) {
        try {
            return implIsLeapYear(year);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_IS_LEAP_YEAR, new Object[] {year});
        }
    }

    private static boolean implIsLeapYear(int year) {
        needYear(year);
        return isLeap(year);
    }

    /** 年の何日目か（1〜366）。 */
    public static int dayOfYear(LocalDate date) {
        try {
            return implDayOfYear(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DAY_OF_YEAR, new Object[] {date});
        }
    }

    private static int implDayOfYear(LocalDate date) {
        int n = ordOf(date);
        int y = fromOrd(n)[0];
        return n - toOrd(y, 1, 1) + 1;
    }

    /** 年月（YYYY-MM）に n か月を足す。 */
    public static String addYearMonth(String ym, int n) {
        try {
            return implAddYearMonth(ym, n);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ADD_YEAR_MONTH, new Object[] {ym, n});
        }
    }

    private static String implAddYearMonth(String ym, int n) {
        int[] v = DateCore.parseYm(ym);
        int[] r = ymAdd(v[0], v[1], n);
        return DateCore.fmtYm(r[0], r[1]);
    }

    /** 年月（YYYY-MM）の月数の差（to - from）。 */
    public static int diffYearMonth(String fromYm, String toYm) {
        try {
            return implDiffYearMonth(fromYm, toYm);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_DIFF_YEAR_MONTH, new Object[] {fromYm, toYm});
        }
    }

    private static int implDiffYearMonth(String fromYm, String toYm) {
        int[] f = DateCore.parseYm(fromYm);
        int[] t = DateCore.parseYm(toYm);
        return (t[0] * 12 + t[1]) - (f[0] * 12 + f[1]);
    }

    /** 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE。 */
    public static List<String> listYearMonths(String fromYm, String toYm) {
        try {
            return implListYearMonths(fromYm, toYm);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_LIST_YEAR_MONTHS, new Object[] {fromYm, toYm});
        }
    }

    private static List<String> implListYearMonths(String fromYm, String toYm) {
        int[] f = DateCore.parseYm(fromYm);
        int[] t = DateCore.parseYm(toYm);
        int cnt = (t[0] * 12 + t[1]) - (f[0] * 12 + f[1]) + 1;
        List<String> out = new ArrayList<String>();
        if (cnt <= 0) {
            return out;
        }
        if (cnt > LIST_LIMIT) {
            throw rangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.LIST_TOO_LONG);
        }
        for (int i = 0; i < cnt; i++) {
            int[] r = ymAdd(f[0], f[1], i);
            out.add(DateCore.fmtYm(r[0], r[1]));
        }
        return out;
    }

    // ---------------------------------------------------------------- 週
    /** 週の最初の日（start 0 月曜始まり・1 日曜始まり）。 */
    public static LocalDate weekStart(LocalDate date, int start) {
        try {
            return implWeekStart(date, start);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_WEEK_START, new Object[] {date, start});
        }
    }

    private static LocalDate implWeekStart(LocalDate date, int start) {
        int n = ordOf(date);
        return dateOf((long) n - weekOffset(n, start));
    }

    /** 週の最後の日。 */
    public static LocalDate weekEnd(LocalDate date, int start) {
        try {
            return implWeekEnd(date, start);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_WEEK_END, new Object[] {date, start});
        }
    }

    private static LocalDate implWeekEnd(LocalDate date, int start) {
        int n = ordOf(date);
        return dateOf((long) n - weekOffset(n, start) + 6);
    }

    /** ISO 週番号（1〜53）。 */
    public static int isoWeek(LocalDate date) {
        try {
            return implIsoWeek(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ISO_WEEK, new Object[] {date});
        }
    }

    private static int implIsoWeek(LocalDate date) {
        int n = ordOf(date);
        int th = n - isoWd(n) + 4; // その週の木曜日
        int y = fromOrd(th)[0];
        return (th - toOrd(y, 1, 1)) / 7 + 1;
    }

    /** ISO 週番号の年。 */
    public static int isoWeekYear(LocalDate date) {
        try {
            return implIsoWeekYear(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ISO_WEEK_YEAR, new Object[] {date});
        }
    }

    private static int implIsoWeekYear(LocalDate date) {
        int n = ordOf(date);
        int th = n - isoWd(n) + 4;
        return fromOrd(th)[0];
    }

    /** 1 日を含む週を第 1 週として、何週目か。 */
    public static int weekOfMonth(LocalDate date, int start) {
        try {
            return implWeekOfMonth(date, start);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_WEEK_OF_MONTH, new Object[] {date, start});
        }
    }

    private static int implWeekOfMonth(LocalDate date, int start) {
        int[] v = fromOrd(ordOf(date));
        int off = weekOffset(toOrd(v[0], v[1], 1), start);
        return (off + v[2] - 1) / 7 + 1;
    }

    // ---------------------------------------------------------------- 年度・期
    /** 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）。 */
    public static int fiscalYear(LocalDate date, int startMonth) {
        try {
            return implFiscalYear(date, startMonth);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_FISCAL_YEAR, new Object[] {date, startMonth});
        }
    }

    private static int implFiscalYear(LocalDate date, int startMonth) {
        needStart(startMonth);
        int[] v = fromOrd(ordOf(date));
        return v[1] >= startMonth ? v[0] : v[0] - 1;
    }

    /** 年度の最初の日。 */
    public static LocalDate fiscalYearStart(int fiscalYear, int startMonth) {
        try {
            return implFiscalYearStart(fiscalYear, startMonth);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_FISCAL_YEAR_START, new Object[] {fiscalYear, startMonth});
        }
    }

    private static LocalDate implFiscalYearStart(int fiscalYear, int startMonth) {
        needStart(startMonth);
        needYear(fiscalYear);
        return dateOf(toOrd(fiscalYear, startMonth, 1));
    }

    /** 年度の最後の日。 */
    public static LocalDate fiscalYearEnd(int fiscalYear, int startMonth) {
        try {
            return implFiscalYearEnd(fiscalYear, startMonth);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_FISCAL_YEAR_END, new Object[] {fiscalYear, startMonth});
        }
    }

    private static LocalDate implFiscalYearEnd(int fiscalYear, int startMonth) {
        needStart(startMonth);
        needYear(fiscalYear);
        if (startMonth == 1) {
            return dateOf(toOrd(fiscalYear, 12, 31));
        }
        needYear((long) fiscalYear + 1);
        return dateOf(toOrd(fiscalYear + 1, startMonth, 1) - 1);
    }

    /** 年度の四半期（1〜4）。 */
    public static int fiscalQuarter(LocalDate date, int startMonth) {
        try {
            return implFiscalQuarter(date, startMonth);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_FISCAL_QUARTER, new Object[] {date, startMonth});
        }
    }

    private static int implFiscalQuarter(LocalDate date, int startMonth) {
        needStart(startMonth);
        return fiscalK(ordOf(date), startMonth)[2] / 3 + 1;
    }

    /** 四半期の最初の日。 */
    public static LocalDate quarterStart(LocalDate date, int startMonth) {
        try {
            return implQuarterStart(date, startMonth);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_QUARTER_START, new Object[] {date, startMonth});
        }
    }

    private static LocalDate implQuarterStart(LocalDate date, int startMonth) {
        needStart(startMonth);
        int[] k = fiscalK(ordOf(date), startMonth);
        int[] r = ymAdd(k[0], k[1], -(k[2] % 3));
        return dateOf(toOrd(r[0], r[1], 1));
    }

    /** 四半期の最後の日。 */
    public static LocalDate quarterEnd(LocalDate date, int startMonth) {
        try {
            return implQuarterEnd(date, startMonth);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_QUARTER_END, new Object[] {date, startMonth});
        }
    }

    private static LocalDate implQuarterEnd(LocalDate date, int startMonth) {
        needStart(startMonth);
        int[] k = fiscalK(ordOf(date), startMonth);
        int[] r = ymAdd(k[0], k[1], 3 - (k[2] % 3)); // 次の四半期の最初の月
        return dateOf(toOrd(r[0], r[1], 1) - 1);
    }

    /** 1 上期・2 下期。 */
    public static int fiscalHalf(LocalDate date, int startMonth) {
        try {
            return implFiscalHalf(date, startMonth);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_FISCAL_HALF, new Object[] {date, startMonth});
        }
    }

    private static int implFiscalHalf(LocalDate date, int startMonth) {
        needStart(startMonth);
        return fiscalK(ordOf(date), startMonth)[2] < 6 ? 1 : 2;
    }

    // ---------------------------------------------------------------- 期間
    /** 2 つの期間（両端を含む）が重なるか。始めが終わりより後なら INVALID。 */
    public static boolean overlaps(LocalDate aFrom, LocalDate aTo, LocalDate bFrom, LocalDate bTo) {
        try {
            return implOverlaps(aFrom, aTo, bFrom, bTo);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_OVERLAPS, new Object[] {aFrom, aTo, bFrom, bTo});
        }
    }

    private static boolean implOverlaps(LocalDate aFrom, LocalDate aTo, LocalDate bFrom, LocalDate bTo) {
        int af = ordOf(aFrom);
        int at = ordOf(aTo);
        int bf = ordOf(bFrom);
        int bt = ordOf(bTo);
        if (af > at || bf > bt) {
            throw invalid("期間の始めが終わりより後です", DatesCalcErrorCodes.PERIOD_REVERSED);
        }
        return Math.max(af, bf) <= Math.min(at, bt);
    }

    /** 2 つの期間が重なる日数。 */
    public static int overlapDays(LocalDate aFrom, LocalDate aTo, LocalDate bFrom, LocalDate bTo) {
        try {
            return implOverlapDays(aFrom, aTo, bFrom, bTo);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_OVERLAP_DAYS, new Object[] {aFrom, aTo, bFrom, bTo});
        }
    }

    private static int implOverlapDays(LocalDate aFrom, LocalDate aTo, LocalDate bFrom, LocalDate bTo) {
        int af = ordOf(aFrom);
        int at = ordOf(aTo);
        int bf = ordOf(bFrom);
        int bt = ordOf(bTo);
        if (af > at || bf > bt) {
            throw invalid("期間の始めが終わりより後です", DatesCalcErrorCodes.PERIOD_REVERSED);
        }
        return Math.max(0, Math.min(at, bt) - Math.max(af, bf) + 1);
    }

    /** 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると RANGE。 */
    public static List<LocalDate> listDays(LocalDate from, LocalDate to, int weekdays) {
        try {
            return implListDays(from, to, weekdays);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_LIST_DAYS, new Object[] {from, to, weekdays});
        }
    }

    private static List<LocalDate> implListDays(LocalDate from, LocalDate to, int weekdays) {
        int f = ordOf(from);
        int t = ordOf(to);
        if (weekdays < 1 || weekdays > 127) {
            throw invalid("weekdays は 1〜127 です", DatesCalcErrorCodes.BAD_WEEKDAY_MASK);
        }
        List<LocalDate> out = new ArrayList<LocalDate>();
        for (int n = f; n <= t; n++) {
            if ((weekdays & (1 << (isoWd(n) - 1))) != 0) {
                out.add(dateOf(n));
                if (out.size() > LIST_LIMIT) {
                    throw rangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.LIST_TOO_LONG);
                }
            }
        }
        return out;
    }

    /** {@code YYYY-MM-DD}（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら true。 */
    public static boolean isValidDate(String text) {
        try {
            DateCore.parseIso(text);
            return true;
        } catch (HikariKitDateException e) {
            return false;
        }
    }

    // ---------------------------------------------------------------- 暦の周辺
    /** 元号（令和 など）。1873-01-01〜2099-12-31 の外は RANGE。 */
    public static String eraOf(LocalDate date) {
        try {
            return implEraOf(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_ERA_OF, new Object[] {date});
        }
    }

    private static String implEraOf(LocalDate date) {
        return DateCore.eraOfOrd(ordOf(date)).name;
    }

    /** 元号の年（元年は 1）。 */
    public static int eraYear(LocalDate date) {
        try {
            return implEraYear(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_ERA_YEAR, new Object[] {date});
        }
    }

    private static int implEraYear(LocalDate date) {
        int n = ordOf(date);
        return DateCore.eraYear(n, DateCore.eraOfOrd(n));
    }

    /** 元号の表 {@code [[元号, 略記, 初日, 末日], ...]}（末日の無い令和は空文字）。 */
    public static List<List<String>> eras() {
        List<List<String>> out = new ArrayList<List<String>>();
        for (EraRow e : DateCore.ERAS) {
            out.add(Arrays.asList(e.name, e.abbr, DateCore.fmtDate(e.first), e.hasLast() ? DateCore.fmtDate(e.last) : ""));
        }
        return out;
    }

    /** 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE。 */
    public static int toSeireki(String era, int year) {
        try {
            return implToSeireki(era, year);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_TO_SEIREKI, new Object[] {era, year});
        }
    }

    private static int implToSeireki(String era, int year) {
        EraRow e = eraByName(era);
        if (e == null || year < 1) {
            throw invalid("元号か年が不正です", DatesCalcErrorCodes.BAD_ERA_NAME_OR_YEAR);
        }
        long gy = (long) fromOrd(e.first)[0] + year - 1;
        if (e.hasLast() && gy > fromOrd(e.last)[0]) {
            throw invalid("その元号にない年です", DatesCalcErrorCodes.NO_SUCH_ERA_YEAR);
        }
        if (gy < WAREKI_MIN_YEAR || gy > WAREKI_MAX_YEAR) {
            throw rangeError("和暦は 1873〜2099 年だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE);
        }
        return (int) gy;
    }

    /** 元号の切り替わりのルール: 法律どおり、改元の日に切り替える */
    public static final int ERA_RULE_LAW = 0;
    /** 元号の切り替わりのルール: 年度（4 月 1 日始まり）で切り替える */
    public static final int ERA_RULE_FISCAL = 1;

    /** 半角数字 width けたを確かめ、{元号の番号, 年} を返す（元号の番号は ERAS の並び順 + 1）。 */
    private static int[] splitCode(String text, int width) {
        if (text == null || text.length() != width || !isDig(text)) {
            throw parseError("半角数字 " + width + " けたで書いてください", DatesCalcErrorCodes.CODE_DIGITS);
        }
        int g = Integer.parseInt(text.substring(0, 1));
        int yy = Integer.parseInt(text.substring(1, 3));
        if (g < 1 || g > 5 || yy < 1) {
            throw invalid("元号の番号（1〜5）か年が不正です", DatesCalcErrorCodes.BAD_ERA_NUMBER_OR_YEAR);
        }
        return new int[] {g, yy};
    }

    private static int needRule(int rule) {
        if (rule != 0 && rule != 1) {
            throw invalid("rule は 0（法律どおり）か 1（年度で切り替え）です", ComErrorCodes.BAD_ENUM);
        }
        return rule;
    }

    /** 改元の日 start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）。 */
    private static int fiscalFirstYear(int start) {
        int[] v = fromOrd(start);
        return (v[1] < 4 || (v[1] == 4 && v[2] <= 1)) ? v[0] : v[0] + 1;
    }

    /** 元号 g の、ルールでの {最初の年, 最後の年}（最後が無ければ 0）。 */
    private static int[] eraYears(int g, int rule) {
        EraRow e = DateCore.ERAS[g - 1];
        if (rule == 0) {
            return new int[] {fromOrd(e.first)[0], e.hasLast() ? fromOrd(e.last)[0] : 0};
        }
        return new int[] {fiscalFirstYear(e.first), g == DateCore.ERAS.length ? 0 : fiscalFirstYear(DateCore.ERAS[g].first)};
    }

    private static int codeYear(int g, int yy, int rule) {
        int[] fl = eraYears(g, rule);
        int gy = fromOrd(DateCore.ERAS[g - 1].first)[0] + yy - 1;
        if (gy < fl[0] || (fl[1] != 0 && gy > fl[1])) {
            throw invalid("その元号にない年です", DatesCalcErrorCodes.NO_SUCH_ERA_YEAR);
        }
        if (gy < WAREKI_MIN_YEAR || gy > WAREKI_MAX_YEAR) {
            throw rangeError("和暦は 1873〜2099 年だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE);
        }
        return gy;
    }

    /** 通日 n の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は RANGE。 */
    private static int eraIndex(int n, int rule) {
        DateCore.eraOfOrd(n); // 範囲の確かめ
        int k = n;
        if (rule == 1) {
            int[] v = fromOrd(n);
            k = toOrd(v[1] >= 4 ? v[0] : v[0] - 1, 4, 1); // 年度の初日
        }
        int g = 1;
        for (int i = 0; i < DateCore.ERAS.length; i++) {
            if (k >= DateCore.ERAS[i].first) {
                g = i + 1;
            }
        }
        return g;
    }

    /** {元号の番号, 元号の年} */
    private static int[] eraIndexYear(int n, int rule) {
        int g = eraIndex(n, rule);
        return new int[] {g, fromOrd(n)[0] - fromOrd(DateCore.ERAS[g - 1].first)[0] + 1};
    }

    /**
     * 元号の番号つきの年 {@code GYY}（例 {@code "504"} = 令和 4 年）から西暦の年。
     * 元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。rule は 0 法律どおり・1 年度で切り替え
     * （1 では平成 32 年がある・令和元年は無い）。半角数字 3 けた以外は PARSE、番号が 1〜5 の外・
     * 年が 00・その元号に無い年・rule が 0/1 以外は INVALID、1873〜2099 年の外は RANGE。
     */
    public static int yearFromCode(String text, int rule) {
        try {
            return implYearFromCode(text, rule);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_YEAR_FROM_CODE, new Object[] {text, rule});
        }
    }

    private static int implYearFromCode(String text, int rule) {
        int[] gy = splitCode(text, 3);
        return codeYear(gy[0], gy[1], needRule(rule));
    }

    /** {@link #yearFromCode(String, int)} を法律どおり（rule 0）で。 */
    public static int yearFromCode(String text) {
        return yearFromCode(text, ERA_RULE_LAW);
    }

    /**
     * 元号の番号つきの日付 {@code GYYMMDD}（例 {@code "5040401"} = 令和 4 年 4 月 1 日）を日付にする。
     * 年までは yearFromCode と同じ決まり。存在しない日や、そのルールでその元号にならない日
     * （rule 0 の {@code "4310501"} = 平成 31 年 5 月 1 日 など）は INVALID。
     */
    public static LocalDate fromCode(String text, int rule) {
        try {
            return implFromCode(text, rule);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_FROM_CODE, new Object[] {text, rule});
        }
    }

    private static LocalDate implFromCode(String text, int rule) {
        int[] gy = splitCode(text, 7);
        int r = needRule(rule);
        int y = codeYear(gy[0], gy[1], r);
        int m = Integer.parseInt(text.substring(3, 5));
        int d = Integer.parseInt(text.substring(5, 7));
        if (m < 1 || m > 12 || d < 1 || d > dim(y, m)) {
            throw invalid("存在しない日です", ComErrorCodes.NO_SUCH_DATE);
        }
        int n = toOrd(y, m, d);
        if (eraIndex(n, r) != gy[0]) {
            throw invalid("その元号の期間にない日です", DateErrorCodes.OUTSIDE_ERA);
        }
        return dateOf(n);
    }

    /** {@link #fromCode(String, int)} を法律どおり（rule 0）で。 */
    public static LocalDate fromCode(String text) {
        return fromCode(text, ERA_RULE_LAW);
    }

    /** 日付を元号の番号つきの 7 けた {@code GYYMMDD} にする（例 2022-04-01 → {@code "5040401"}）。1873-01-01〜2099-12-31 の外は RANGE。 */
    public static String toCode(LocalDate date, int rule) {
        try {
            return implToCode(date, rule);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_TO_CODE, new Object[] {date, rule});
        }
    }

    private static String implToCode(LocalDate date, int rule) {
        int n = ordOf(date);
        DateCore.eraOfOrd(n); // 1873〜2099 年の外は RANGE（rule より先）
        int r = needRule(rule);
        int[] gy = eraIndexYear(n, r);
        int[] v = fromOrd(n);
        return gy[0] + DateCore.zpad(gy[1], 2) + DateCore.zpad(v[1], 2) + DateCore.zpad(v[2], 2);
    }

    /** {@link #toCode(LocalDate, int)} を法律どおり（rule 0）で。 */
    public static String toCode(LocalDate date) {
        return toCode(date, ERA_RULE_LAW);
    }

    /** 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。決まりは {@link #fromCode(String, int)} と同じ。 */
    public static String codeToYmd(String text, int rule) {
        try {
            return implCodeToYmd(text, rule);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_CODE_TO_YMD, new Object[] {text, rule});
        }
    }

    private static String implCodeToYmd(String text, int rule) {
        int[] v = fromOrd(ordOf(fromCode(text, rule)));
        return DateCore.zpad(v[0], 4) + DateCore.zpad(v[1], 2) + DateCore.zpad(v[2], 2);
    }

    /** {@link #codeToYmd(String, int)} を法律どおり（rule 0）で。 */
    public static String codeToYmd(String text) {
        return codeToYmd(text, ERA_RULE_LAW);
    }

    /**
     * 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
     * 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
     */
    public static String ymdToCode(String text, int rule) {
        try {
            return implYmdToCode(text, rule);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_YMD_TO_CODE, new Object[] {text, rule});
        }
    }

    private static String implYmdToCode(String text, int rule) {
        if (text == null || text.length() != 8 || !isDig(text)) {
            throw parseError("半角数字 8 けたで書いてください", DatesCalcErrorCodes.CODE_DIGITS);
        }
        int y = Integer.parseInt(text.substring(0, 4));
        int m = Integer.parseInt(text.substring(4, 6));
        int d = Integer.parseInt(text.substring(6, 8));
        if (y < 1 || m < 1 || m > 12 || d < 1 || d > dim(y, m)) {
            throw invalid("存在しない日です", ComErrorCodes.NO_SUCH_DATE);
        }
        return toCode(dateOf(toOrd(y, m, d)), rule);
    }

    /** {@link #ymdToCode(String, int)} を法律どおり（rule 0）で。 */
    public static String ymdToCode(String text) {
        return ymdToCode(text, ERA_RULE_LAW);
    }

    /**
     * 元号の切り替わりのルールを選んで和暦の文字列にする。style は dates.wareki.format と同じ
     * （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。rule 0 は dates.wareki.format と同じ答え。
     * rule 1 では 2020-01-15 が 平成32年1月15日、令和は 2 年 4 月 1 日から。style・rule の範囲外は INVALID。
     */
    public static String formatWithRule(LocalDate date, int style, int rule) {
        try {
            return implFormatWithRule(date, style, rule);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_WAREKI_FORMAT_WITH_RULE, new Object[] {date, style, rule});
        }
    }

    private static String implFormatWithRule(LocalDate date, int style, int rule) {
        int n = ordOf(date);
        DateCore.eraOfOrd(n); // 1873〜2099 年の外は RANGE（style・rule より先）
        if (style < 0 || style > 3) {
            throw invalid("style は 0〜3 です", ComErrorCodes.BAD_ENUM);
        }
        int r = needRule(rule);
        int[] gy = eraIndexYear(n, r);
        int[] v = fromOrd(n);
        EraRow e = DateCore.ERAS[gy[0] - 1];
        int ey = gy[1];
        switch (style) {
            case 0:
                return e.name + (ey == 1 ? "元" : String.valueOf(ey)) + "年" + v[1] + "月" + v[2] + "日";
            case 1:
                return e.name + ey + "年" + v[1] + "月" + v[2] + "日";
            case 2:
                return e.abbr + ey + "." + v[1] + "." + v[2];
            default:
                return e.abbr + DateCore.zpad(ey, 2) + "." + DateCore.zpad(v[1], 2) + "." + DateCore.zpad(v[2], 2);
        }
    }

    /** 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）。 */
    public static String etoOfYear(int year) {
        try {
            return implEtoOfYear(year);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ETO_OF_YEAR, new Object[] {year});
        }
    }

    private static String implEtoOfYear(int year) {
        needYear(year);
        int i = Math.floorMod(year - 4, 60); // 4 年が甲子
        return STEMS.substring(i % 10, i % 10 + 1) + BRANCHES.substring(i % 12, i % 12 + 1);
    }

    /** 日の干支（60 日の周期。2000-01-01 は戊午）。 */
    public static String etoOfDay(LocalDate date) {
        try {
            return implEtoOfDay(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_CALC_ETO_OF_DAY, new Object[] {date});
        }
    }

    private static String implEtoOfDay(LocalDate date) {
        int n = ordOf(date);
        int i = (n + 1721425 + 49) % 60; // 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
        return STEMS.substring(i % 10, i % 10 + 1) + BRANCHES.substring(i % 12, i % 12 + 1);
    }

    /** 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）。 */
    public static int schoolGrade(LocalDate birth, LocalDate on) {
        try {
            return implSchoolGrade(birth, on);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalcErrorCodes.LOOK_AGES_SCHOOL_GRADE, new Object[] {birth, on});
        }
    }

    private static int implSchoolGrade(LocalDate birth, LocalDate on) {
        int b = ordOf(birth);
        int o = ordOf(on);
        if (o < b) {
            throw invalid("基準日が生年月日より前です", DateErrorCodes.BASE_BEFORE_BIRTH);
        }
        int[] bv = fromOrd(b);
        int[] ov = fromOrd(o);
        int schoolYear = ov[1] >= 4 ? ov[0] : ov[0] - 1;
        int entry = (bv[1] * 100 + bv[2] <= 401) ? bv[0] + 6 : bv[0] + 7;
        int g = schoolYear - entry + 1;
        if (g < 1) {
            return 0;
        }
        return g > 12 ? 13 : g;
    }
}
