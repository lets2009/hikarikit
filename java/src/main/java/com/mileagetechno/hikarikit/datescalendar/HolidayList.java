package com.mileagetechno.hikarikit.datescalendar;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.datescalc.DateCore.HOL_MAX;
import static com.mileagetechno.hikarikit.datescalc.DateCore.HOL_MIN;
import static com.mileagetechno.hikarikit.datescalc.DateCore.LIST_LIMIT;
import static com.mileagetechno.hikarikit.datescalc.DateCore.fmtDate;
import static com.mileagetechno.hikarikit.datescalc.DateCore.fromOrd;
import static com.mileagetechno.hikarikit.datescalc.DateCore.holidayName;
import static com.mileagetechno.hikarikit.datescalc.DateCore.ordOf;
import static com.mileagetechno.hikarikit.datescalc.DateCore.rangeError;
import static com.mileagetechno.hikarikit.datescalc.DateCore.toOrd;

import com.mileagetechno.hikarikit.datescalc.DatesCalcErrorCodes;
import com.mileagetechno.hikarikit.date.DateErrorCodes;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/** 祝日の一覧（関数 id {@code dates.holidays.list_year} ほか）。1955〜2099 年だけ（外は RANGE）。 */
public final class HolidayList {
    private HolidayList() {
    }

    private static List<List<String>> rows(int a, int b) {
        List<List<String>> rows = new ArrayList<List<String>>();
        for (int n = a; n <= b; n++) {
            String h = holidayName(n);
            if (h != null) {
                rows.add(Arrays.asList(fmtDate(n), h));
                if (rows.size() > LIST_LIMIT) {
                    throw rangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.LIST_TOO_LONG);
                }
            }
        }
        return rows;
    }

    /** その年の祝日の表 {@code [[YYYY-MM-DD, 名前], ...]}（振替休日・国民の休日を含む）。 */
    public static List<List<String>> listYear(int year) {
        try {
            return implListYear(year);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_HOLIDAYS_LIST_YEAR, new Object[] {year});
        }
    }

    private static List<List<String>> implListYear(int year) {
        if (year < HOL_MIN || year > HOL_MAX) {
            throw rangeError("祝日は 1955〜2099 年だけです", DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE);
        }
        return rows(toOrd(year, 1, 1), toOrd(year, 12, 31));
    }

    /** 期間（両端を含む）の祝日の表。両端とも 1955〜2099 年の中。 */
    public static List<List<String>> listRange(LocalDate from, LocalDate to) {
        try {
            return implListRange(from, to);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_HOLIDAYS_LIST_RANGE, new Object[] {from, to});
        }
    }

    private static List<List<String>> implListRange(LocalDate from, LocalDate to) {
        int a = ordOf(from);
        int b = ordOf(to);
        for (int n : new int[] {a, b}) {
            int y = fromOrd(n)[0];
            if (y < HOL_MIN || y > HOL_MAX) {
                throw rangeError("祝日は 1955〜2099 年だけです", DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE);
            }
        }
        return rows(a, b);
    }

    /** その日より後の最初の祝日（{@code [YYYY-MM-DD, 名前]}）。2099 年を超えるなら RANGE。 */
    public static List<String> nextHoliday(LocalDate date) {
        try {
            return implNextHoliday(date);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DatesCalendarErrorCodes.LOOK_HOLIDAYS_NEXT_HOLIDAY, new Object[] {date});
        }
    }

    private static List<String> implNextHoliday(LocalDate date) {
        int n = ordOf(date);
        int y = fromOrd(n)[0];
        if (y < HOL_MIN || y > HOL_MAX) {
            throw rangeError("祝日は 1955〜2099 年だけです", DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE);
        }
        int last = toOrd(HOL_MAX, 12, 31);
        for (int c = n + 1; c <= last; c++) {
            String h = holidayName(c);
            if (h != null) {
                return Arrays.asList(fmtDate(c), h);
            }
        }
        throw rangeError("祝日は 1955〜2099 年だけです", DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE);
    }
}
