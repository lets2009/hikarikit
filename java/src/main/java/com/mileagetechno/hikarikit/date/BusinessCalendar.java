package com.mileagetechno.hikarikit.date;

import com.mileagetechno.hikarikit.ComErrorDetail;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.YearMonth;
import java.time.temporal.ChronoUnit;
import java.util.Collection;
import java.util.Collections;
import java.util.HashSet;
import java.util.Objects;
import java.util.Set;

/**
 * 営業日のカレンダー。変更できない（スレッド安全）。
 *
 * <pre>
 * BusinessCalendar cal = BusinessCalendar.STANDARD;              // 土日祝休み
 * BusinessCalendar company = BusinessCalendar.GOVERNMENT          // ＋年末年始
 *         .withClosedDays(Arrays.asList(LocalDate.of(2026, 8, 13))); // ＋会社の休み
 * LocalDate d = cal.addBusinessDays(LocalDate.of(2026, 12, 25), 3);
 * </pre>
 */
public final class BusinessCalendar {

    /** 土曜 */
    public static final int OFF_SAT = 0x01;
    /** 日曜 */
    public static final int OFF_SUN = 0x02;
    /** 祝日・休日 */
    public static final int OFF_HOLIDAY = 0x04;
    /** 12/29〜1/3（官公庁・多くの会社） */
    public static final int OFF_YEAREND = 0x08;
    /** 12/31〜1/3（銀行） */
    public static final int OFF_BANK = 0x10;

    /** 土日祝休み */
    public static final BusinessCalendar STANDARD = of(OFF_SAT | OFF_SUN | OFF_HOLIDAY);
    /** 土日祝と 12/29〜1/3 が休み */
    public static final BusinessCalendar GOVERNMENT = of(OFF_SAT | OFF_SUN | OFF_HOLIDAY | OFF_YEAREND);
    /** 土日祝と 12/31〜1/3 が休み（銀行） */
    public static final BusinessCalendar BANK = of(OFF_SAT | OFF_SUN | OFF_HOLIDAY | OFF_BANK);

    /** 休みが続きすぎる設定で止まらないための上限 */
    private static final int MAX_CONSECUTIVE_OFF = 366;

    private final int flags;
    private final Set<LocalDate> closedDays;

    private BusinessCalendar(int flags, Set<LocalDate> closedDays) {
        this.flags = flags;
        this.closedDays = closedDays;
    }

    /** OFF_* の組み合わせから作る */
    public static BusinessCalendar of(int flags) {
        return new BusinessCalendar(flags, Collections.<LocalDate>emptySet());
    }

    /** 会社独自の休み（創立記念日・夏季休業など）を足したカレンダーを返す */
    public BusinessCalendar withClosedDays(Collection<LocalDate> days) {
        Set<LocalDate> s = new HashSet<>(closedDays);
        for (LocalDate d : days) {
            s.add(Objects.requireNonNull(d));
        }
        return new BusinessCalendar(flags, Collections.unmodifiableSet(s));
    }

    public int flags() {
        return flags;
    }

    /** 営業日なら true。祝日を見る設定で範囲外の年は {@link HikariKitDateException}（RANGE） */
    public boolean isBusinessDay(LocalDate date) {
        try {
            return implIsBusinessDay(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY, new Object[] {date});
        }
    }

    private boolean implIsBusinessDay(LocalDate date) {
        Objects.requireNonNull(date, "date");
        DayOfWeek w = date.getDayOfWeek();
        int m = date.getMonthValue();
        int d = date.getDayOfMonth();
        if ((flags & OFF_SAT) != 0 && w == DayOfWeek.SATURDAY) {
            return false;
        }
        if ((flags & OFF_SUN) != 0 && w == DayOfWeek.SUNDAY) {
            return false;
        }
        if ((flags & OFF_YEAREND) != 0 && ((m == 12 && d >= 29) || (m == 1 && d <= 3))) {
            return false;
        }
        if ((flags & OFF_BANK) != 0 && ((m == 12 && d == 31) || (m == 1 && d <= 3))) {
            return false;
        }
        if ((flags & OFF_HOLIDAY) != 0 && Holidays.isHoliday(date)) {
            return false;
        }
        return !closedDays.contains(date);
    }

    private LocalDate step(LocalDate d, int step) {
        for (int i = 0; i < MAX_CONSECUTIVE_OFF; i++) {
            d = d.plusDays(step);
            if (d.getYear() < 1 || d.getYear() > 9999) {
                throw new HikariKitDateException(HikariKitDateException.Kind.RANGE, DateErrorCodes.DATE_OUT_OF_RANGE, "日付が範囲外になりました");
            }
            if (isBusinessDay(d)) {
                return d;
            }
        }
        throw new HikariKitDateException(HikariKitDateException.Kind.INVALID, DateErrorCodes.NO_BUSINESS_DAY, "営業日が見つかりません（休みが続きすぎます）");
    }

    /** n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ） */
    public LocalDate addBusinessDays(LocalDate date, int n) {
        try {
            return implAddBusinessDays(date, n);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS, new Object[] {date, n});
        }
    }

    private LocalDate implAddBusinessDays(LocalDate date, int n) {
        Objects.requireNonNull(date, "date");
        int s = n >= 0 ? 1 : -1;
        LocalDate d = date;
        for (long i = 0, cnt = Math.abs((long) n); i < cnt; i++) {
            d = step(d, s);
        }
        return d;
    }

    /** 休みの日を営業日に寄せる。営業日ならそのまま */
    public LocalDate adjust(LocalDate date, Adjust mode) {
        try {
            return implAdjust(date, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_BUSINESS_CALENDAR_ADJUST, new Object[] {date, mode == null ? null : (Object) Integer.valueOf(mode.ordinal())});
        }
    }

    private LocalDate implAdjust(LocalDate date, Adjust mode) {
        Objects.requireNonNull(date, "date");
        Objects.requireNonNull(mode, "mode");
        if (mode == Adjust.NONE || isBusinessDay(date)) {
            return date;
        }
        switch (mode) {
            case FOLLOWING:
                return step(date, 1);
            case PRECEDING:
                return step(date, -1);
            case MODIFIED_FOLLOWING: {
                LocalDate f = step(date, 1);
                return f.getMonthValue() == date.getMonthValue() ? f : step(date, -1);
            }
            default: { // MODIFIED_PRECEDING（NONE は上で返している）
                LocalDate p = step(date, -1);
                return p.getMonthValue() == date.getMonthValue() ? p : step(date, 1);
            }
        }
    }

    /** from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ） */
    public long countBusinessDays(LocalDate from, LocalDate to) {
        try {
            return implCountBusinessDays(from, to);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS, new Object[] {from, to});
        }
    }

    private long implCountBusinessDays(LocalDate from, LocalDate to) {
        Objects.requireNonNull(from, "from");
        Objects.requireNonNull(to, "to");
        int sign = 1;
        if (from.isAfter(to)) {
            LocalDate t = from;
            from = to;
            to = t;
            sign = -1;
        }
        long c = 0;
        long days = ChronoUnit.DAYS.between(from, to);
        LocalDate d = from;
        for (long i = 0; i <= days; i++, d = d.plusDays(1)) {
            if (isBusinessDay(d)) {
                c++;
            }
        }
        return c * sign;
    }

    /**
     * 締め日・支払日の計算（例: 20日締め翌月10日払い）。
     *
     * @param date        取引日（納品日・請求日など）
     * @param closingDay  締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
     * @param monthsAfter 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）
     * @param payDay      支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
     * @param mode        支払日が休みのときの寄せ方
     */
    public LocalDate paymentDate(LocalDate date, int closingDay, int monthsAfter, int payDay, Adjust mode) {
        try {
            return implPaymentDate(date, closingDay, monthsAfter, payDay, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_BUSINESS_CALENDAR_PAYMENT_DATE, new Object[] {date, closingDay, monthsAfter, payDay, mode == null ? null : (Object) Integer.valueOf(mode.ordinal())});
        }
    }

    private LocalDate implPaymentDate(LocalDate date, int closingDay, int monthsAfter, int payDay, Adjust mode) {
        Objects.requireNonNull(date, "date");
        if (closingDay < 0 || (closingDay > 31 && closingDay != 99) || payDay < 0 || (payDay > 31 && payDay != 99) || monthsAfter < 0 || monthsAfter > 120) {
            throw new HikariKitDateException(HikariKitDateException.Kind.INVALID, DateErrorCodes.BAD_PAYMENT_TERMS, "締め日・支払日の指定が不正です");
        }
        YearMonth ym = YearMonth.from(date);
        int close = (closingDay == 0 || closingDay > ym.lengthOfMonth()) ? ym.lengthOfMonth() : closingDay;
        if (date.getDayOfMonth() > close) {
            ym = ym.plusMonths(1);
        }
        ym = ym.plusMonths(monthsAfter);
        if (ym.getYear() > 9999) {
            throw new HikariKitDateException(HikariKitDateException.Kind.RANGE, DateErrorCodes.DATE_OUT_OF_RANGE, "日付が範囲外になりました");
        }
        int pd = (payDay == 0 || payDay > ym.lengthOfMonth()) ? ym.lengthOfMonth() : payDay;
        return adjust(ym.atDay(pd), mode);
    }

    /**
     * その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
     * n=0 や、その月の営業日の数を超える n は {@link HikariKitDateException}（INVALID）。
     */
    public LocalDate nthBusinessDayOfMonth(int year, int month, int n) {
        try {
            return implNthBusinessDayOfMonth(year, month, n);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH, new Object[] {year, month, n});
        }
    }

    private LocalDate implNthBusinessDayOfMonth(int year, int month, int n) {
        if (n == 0 || month < 1 || month > 12) {
            throw new HikariKitDateException(HikariKitDateException.Kind.INVALID, DateErrorCodes.BAD_NTH_OR_MONTH, "n または月が不正です");
        }
        if (year < 1 || year > 9999) {
            throw new HikariKitDateException(HikariKitDateException.Kind.RANGE, DateErrorCodes.YEAR_OUT_OF_RANGE, "年が範囲外です（1〜9999）");
        }
        YearMonth ym = YearMonth.of(year, month);
        int count = 0;
        int target = Math.abs(n);
        for (int i = 1; i <= ym.lengthOfMonth(); i++) {
            LocalDate d = ym.atDay(n > 0 ? i : ym.lengthOfMonth() + 1 - i);
            if (isBusinessDay(d) && ++count == target) {
                return d;
            }
        }
        throw new HikariKitDateException(HikariKitDateException.Kind.INVALID, DateErrorCodes.NOT_ENOUGH_BUSINESS_DAYS,
                year + "年" + month + "月の営業日は " + count + " 日しかありません");
    }

    /** その月の最初の営業日 */
    public LocalDate firstBusinessDayOfMonth(int year, int month) {
        return nthBusinessDayOfMonth(year, month, 1);
    }

    /** その月の最後の営業日（月末の営業日） */
    public LocalDate lastBusinessDayOfMonth(int year, int month) {
        return nthBusinessDayOfMonth(year, month, -1);
    }
}
