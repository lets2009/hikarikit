package com.mileagetechno.hikarikit.datescalc;

import static com.mileagetechno.hikarikit.datescalc.DateCore.LIST_LIMIT;
import static com.mileagetechno.hikarikit.datescalc.DateCore.WAREKI_MAX_YEAR;
import static com.mileagetechno.hikarikit.datescalc.DateCore.WAREKI_MIN_YEAR;
import static com.mileagetechno.hikarikit.datescalc.DateCore.dateOf;
import static com.mileagetechno.hikarikit.datescalc.DateCore.dim;
import static com.mileagetechno.hikarikit.datescalc.DateCore.fromOrd;
import static com.mileagetechno.hikarikit.datescalc.DateCore.invalid;
import static com.mileagetechno.hikarikit.datescalc.DateCore.isLeap;
import static com.mileagetechno.hikarikit.datescalc.DateCore.isoWd;
import static com.mileagetechno.hikarikit.datescalc.DateCore.needMonth;
import static com.mileagetechno.hikarikit.datescalc.DateCore.needYear;
import static com.mileagetechno.hikarikit.datescalc.DateCore.ordOf;
import static com.mileagetechno.hikarikit.datescalc.DateCore.rangeError;
import static com.mileagetechno.hikarikit.datescalc.DateCore.toOrd;
import static com.mileagetechno.hikarikit.datescalc.DateCore.ymAdd;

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
 * 仕様は docs/dates-ext.md。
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
            throw invalid("月末の扱いは 0・1・2 です");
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
        throw invalid("週の始まりは 0（月曜）か 1（日曜）です");
    }

    private static void needStart(int sm) {
        if (sm < 1 || sm > 12) {
            throw invalid("年度の始まりの月は 1〜12 です");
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
        int w = isoWd(ordOf(date));
        if (style == 0) {
            return w;
        }
        if (style == 1) {
            return w % 7;
        }
        throw invalid("style は 0 か 1 です");
    }

    /** 曜日の名前。style 0 {@code 月}・1 {@code 月曜日}・2 {@code Mon}・3 {@code Monday}。 */
    public static String weekdayName(LocalDate date, int style) {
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
                throw invalid("style は 0〜3 です");
        }
    }

    /** 土曜か日曜か。 */
    public static boolean isWeekend(LocalDate date) {
        return isoWd(ordOf(date)) >= 6;
    }

    /** その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める。 */
    public static LocalDate nextWeekday(LocalDate date, int weekday, boolean include) {
        int n = ordOf(date);
        if (weekday < 1 || weekday > 7) {
            throw invalid("曜日は 1〜7 です");
        }
        int delta = Math.floorMod(weekday - isoWd(n), 7);
        if (delta == 0 && !include) {
            delta = 7;
        }
        return dateOf((long) n + delta);
    }

    /** その日より前の最初の ○曜日。 */
    public static LocalDate prevWeekday(LocalDate date, int weekday, boolean include) {
        int n = ordOf(date);
        if (weekday < 1 || weekday > 7) {
            throw invalid("曜日は 1〜7 です");
        }
        int delta = Math.floorMod(isoWd(n) - weekday, 7);
        if (delta == 0 && !include) {
            delta = 7;
        }
        return dateOf((long) n - delta);
    }

    /** 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID。 */
    public static LocalDate nthWeekday(int year, int month, int n, int weekday) {
        needMonth(month);
        if (weekday < 1 || weekday > 7 || n == 0 || n > 5 || n < -5) {
            throw invalid("n か曜日が範囲外です");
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
            throw invalid("その月に該当の日がありません");
        }
        return dateOf(first + day - 1);
    }

    // ---------------------------------------------------------------- 足し引き
    /** n 日後（負なら前）。 */
    public static LocalDate addDays(LocalDate date, int n) {
        return dateOf((long) ordOf(date) + n);
    }

    /** n 週間後。 */
    public static LocalDate addWeeks(LocalDate date, int n) {
        return dateOf((long) ordOf(date) + 7L * n);
    }

    /** n か月後（endMode: 0 丸める・1 あふれる・2 月末を保つ）。 */
    public static LocalDate addMonths(LocalDate date, int n, int endMode) {
        return dateOf(addMonthsOrd(ordOf(date), n, endMode));
    }

    /** n か月後（月末は丸める）。 */
    public static LocalDate addMonths(LocalDate date, int n) {
        return addMonths(date, n, END_CLAMP);
    }

    /** 年を足す。2/29 だけ leapMode（0: 2/28、1: 3/1）で扱う。 */
    public static LocalDate addYears(LocalDate date, int n, int leapMode) {
        if (leapMode != 0 && leapMode != 1) {
            throw invalid("leap_mode は 0 か 1 です");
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
        long r = addMonthsOrd(ordOf(date), (long) years * 12 + months, endMode);
        return dateOf(r + days);
    }

    // ---------------------------------------------------------------- 差
    /** 日数の差（to - from）。 */
    public static int diffDays(LocalDate from, LocalDate to) {
        int b = ordOf(to);
        int a = ordOf(from);
        return b - a;
    }

    /** 週数の差（0 の方へ切り捨て）。 */
    public static int diffWeeks(LocalDate from, LocalDate to) {
        int b = ordOf(to);
        int a = ordOf(from);
        return (b - a) / 7;
    }

    /** 満の月数（addMonths(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）。 */
    public static int diffMonths(LocalDate from, LocalDate to) {
        int b = ordOf(to);
        int a = ordOf(from);
        return diffMonthsOrd(a, b);
    }

    /** 満の年数（満の月数を 12 で 0 の方へ切り捨て）。 */
    public static int diffYears(LocalDate from, LocalDate to) {
        int b = ordOf(to);
        int a = ordOf(from);
        return diffMonthsOrd(a, b) / 12;
    }

    /** {年, 月, 日} の差。to が from より前なら INVALID。 */
    public static List<Integer> diffYmd(LocalDate from, LocalDate to) {
        int a = ordOf(from);
        int b = ordOf(to);
        if (b < a) {
            throw invalid("終了日が開始日より前です");
        }
        int m = diffMonthsOrd(a, b);
        long base = addMonthsOrd(a, m, 0);
        return Arrays.asList(m / 12, m % 12, (int) (b - base));
    }

    // ---------------------------------------------------------------- 月・年
    /** 月の 1 日。 */
    public static LocalDate firstOfMonth(LocalDate date) {
        int[] v = fromOrd(ordOf(date));
        return dateOf(toOrd(v[0], v[1], 1));
    }

    /** 月末日。 */
    public static LocalDate endOfMonth(LocalDate date) {
        int[] v = fromOrd(ordOf(date));
        return dateOf(toOrd(v[0], v[1], dim(v[0], v[1])));
    }

    /** 月の日数。 */
    public static int daysInMonth(int year, int month) {
        needMonth(month);
        needYear(year);
        return dim(year, month);
    }

    /** うるう年か。 */
    public static boolean isLeapYear(int year) {
        needYear(year);
        return isLeap(year);
    }

    /** 年の何日目か（1〜366）。 */
    public static int dayOfYear(LocalDate date) {
        int n = ordOf(date);
        int y = fromOrd(n)[0];
        return n - toOrd(y, 1, 1) + 1;
    }

    /** 年月（YYYY-MM）に n か月を足す。 */
    public static String addYearMonth(String ym, int n) {
        int[] v = DateCore.parseYm(ym);
        int[] r = ymAdd(v[0], v[1], n);
        return DateCore.fmtYm(r[0], r[1]);
    }

    /** 年月（YYYY-MM）の月数の差（to - from）。 */
    public static int diffYearMonth(String fromYm, String toYm) {
        int[] f = DateCore.parseYm(fromYm);
        int[] t = DateCore.parseYm(toYm);
        return (t[0] * 12 + t[1]) - (f[0] * 12 + f[1]);
    }

    /** 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE。 */
    public static List<String> listYearMonths(String fromYm, String toYm) {
        int[] f = DateCore.parseYm(fromYm);
        int[] t = DateCore.parseYm(toYm);
        int cnt = (t[0] * 12 + t[1]) - (f[0] * 12 + f[1]) + 1;
        List<String> out = new ArrayList<String>();
        if (cnt <= 0) {
            return out;
        }
        if (cnt > LIST_LIMIT) {
            throw rangeError("一覧が 3,700 個を超えます");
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
        int n = ordOf(date);
        return dateOf((long) n - weekOffset(n, start));
    }

    /** 週の最後の日。 */
    public static LocalDate weekEnd(LocalDate date, int start) {
        int n = ordOf(date);
        return dateOf((long) n - weekOffset(n, start) + 6);
    }

    /** ISO 週番号（1〜53）。 */
    public static int isoWeek(LocalDate date) {
        int n = ordOf(date);
        int th = n - isoWd(n) + 4; // その週の木曜日
        int y = fromOrd(th)[0];
        return (th - toOrd(y, 1, 1)) / 7 + 1;
    }

    /** ISO 週番号の年。 */
    public static int isoWeekYear(LocalDate date) {
        int n = ordOf(date);
        int th = n - isoWd(n) + 4;
        return fromOrd(th)[0];
    }

    /** 1 日を含む週を第 1 週として、何週目か。 */
    public static int weekOfMonth(LocalDate date, int start) {
        int[] v = fromOrd(ordOf(date));
        int off = weekOffset(toOrd(v[0], v[1], 1), start);
        return (off + v[2] - 1) / 7 + 1;
    }

    // ---------------------------------------------------------------- 年度・期
    /** 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）。 */
    public static int fiscalYear(LocalDate date, int startMonth) {
        needStart(startMonth);
        int[] v = fromOrd(ordOf(date));
        return v[1] >= startMonth ? v[0] : v[0] - 1;
    }

    /** 年度の最初の日。 */
    public static LocalDate fiscalYearStart(int fiscalYear, int startMonth) {
        needStart(startMonth);
        needYear(fiscalYear);
        return dateOf(toOrd(fiscalYear, startMonth, 1));
    }

    /** 年度の最後の日。 */
    public static LocalDate fiscalYearEnd(int fiscalYear, int startMonth) {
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
        needStart(startMonth);
        return fiscalK(ordOf(date), startMonth)[2] / 3 + 1;
    }

    /** 四半期の最初の日。 */
    public static LocalDate quarterStart(LocalDate date, int startMonth) {
        needStart(startMonth);
        int[] k = fiscalK(ordOf(date), startMonth);
        int[] r = ymAdd(k[0], k[1], -(k[2] % 3));
        return dateOf(toOrd(r[0], r[1], 1));
    }

    /** 四半期の最後の日。 */
    public static LocalDate quarterEnd(LocalDate date, int startMonth) {
        needStart(startMonth);
        int[] k = fiscalK(ordOf(date), startMonth);
        int[] r = ymAdd(k[0], k[1], 3 - (k[2] % 3)); // 次の四半期の最初の月
        return dateOf(toOrd(r[0], r[1], 1) - 1);
    }

    /** 1 上期・2 下期。 */
    public static int fiscalHalf(LocalDate date, int startMonth) {
        needStart(startMonth);
        return fiscalK(ordOf(date), startMonth)[2] < 6 ? 1 : 2;
    }

    // ---------------------------------------------------------------- 期間
    /** 2 つの期間（両端を含む）が重なるか。始めが終わりより後なら INVALID。 */
    public static boolean overlaps(LocalDate aFrom, LocalDate aTo, LocalDate bFrom, LocalDate bTo) {
        int af = ordOf(aFrom);
        int at = ordOf(aTo);
        int bf = ordOf(bFrom);
        int bt = ordOf(bTo);
        if (af > at || bf > bt) {
            throw invalid("期間の始めが終わりより後です");
        }
        return Math.max(af, bf) <= Math.min(at, bt);
    }

    /** 2 つの期間が重なる日数。 */
    public static int overlapDays(LocalDate aFrom, LocalDate aTo, LocalDate bFrom, LocalDate bTo) {
        int af = ordOf(aFrom);
        int at = ordOf(aTo);
        int bf = ordOf(bFrom);
        int bt = ordOf(bTo);
        if (af > at || bf > bt) {
            throw invalid("期間の始めが終わりより後です");
        }
        return Math.max(0, Math.min(at, bt) - Math.max(af, bf) + 1);
    }

    /** 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると RANGE。 */
    public static List<LocalDate> listDays(LocalDate from, LocalDate to, int weekdays) {
        int f = ordOf(from);
        int t = ordOf(to);
        if (weekdays < 1 || weekdays > 127) {
            throw invalid("weekdays は 1〜127 です");
        }
        List<LocalDate> out = new ArrayList<LocalDate>();
        for (int n = f; n <= t; n++) {
            if ((weekdays & (1 << (isoWd(n) - 1))) != 0) {
                out.add(dateOf(n));
                if (out.size() > LIST_LIMIT) {
                    throw rangeError("一覧が 3,700 個を超えます");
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
        return DateCore.eraOfOrd(ordOf(date)).name;
    }

    /** 元号の年（元年は 1）。 */
    public static int eraYear(LocalDate date) {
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
        EraRow e = eraByName(era);
        if (e == null || year < 1) {
            throw invalid("元号か年が不正です");
        }
        long gy = (long) fromOrd(e.first)[0] + year - 1;
        if (e.hasLast() && gy > fromOrd(e.last)[0]) {
            throw invalid("その元号にない年です");
        }
        if (gy < WAREKI_MIN_YEAR || gy > WAREKI_MAX_YEAR) {
            throw rangeError("和暦は 1873〜2099 年だけです");
        }
        return (int) gy;
    }

    /** 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）。 */
    public static String etoOfYear(int year) {
        needYear(year);
        int i = Math.floorMod(year - 4, 60); // 4 年が甲子
        return STEMS.substring(i % 10, i % 10 + 1) + BRANCHES.substring(i % 12, i % 12 + 1);
    }

    /** 日の干支（60 日の周期。2000-01-01 は戊午）。 */
    public static String etoOfDay(LocalDate date) {
        int n = ordOf(date);
        int i = (n + 1721425 + 49) % 60; // 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
        return STEMS.substring(i % 10, i % 10 + 1) + BRANCHES.substring(i % 12, i % 12 + 1);
    }

    /** 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）。 */
    public static int schoolGrade(LocalDate birth, LocalDate on) {
        int b = ordOf(birth);
        int o = ordOf(on);
        if (o < b) {
            throw invalid("基準日が生年月日より前です");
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
