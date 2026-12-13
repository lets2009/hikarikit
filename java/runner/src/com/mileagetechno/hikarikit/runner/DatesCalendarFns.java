package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.d;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.datescalendar.CompanyCalendar;
import com.mileagetechno.hikarikit.datescalendar.HikariKitCalendarException;
import com.mileagetechno.hikarikit.datescalendar.HolidayList;
import java.util.Collections;

/** dates_calendar モジュール（hikarikit.datescalendar）の関数。 */
public final class DatesCalendarFns {
    private DatesCalendarFns() {
    }

    public static void register(Reg r) {
        // 場所つきの誤り（!INVALID@yearly:2。場所が空文字でも @ は付ける。null なら付けない）を先に見る
        r.addErrMapFirst(e -> {
            if (e instanceof HikariKitCalendarException && ((HikariKitCalendarException) e).getWhere() != null) {
                HikariKitCalendarException c = (HikariKitCalendarException) e;
                return "!" + c.getKind().name() + "@" + c.getWhere();
            }
            return null;
        });
        r.add("dates.calendar.normalize", "string", "string", a -> CompanyCalendar.normalize(s(a, 0)));
        r.add("dates.calendar.is_business_day", "date string", "bool", a -> CompanyCalendar.isBusinessDay(d(a, 0), s(a, 1)));
        r.add("dates.calendar.closed_reason", "date string", "string", a -> CompanyCalendar.closedReason(d(a, 0), s(a, 1)));
        r.add("dates.calendar.next_business_day", "date string", "date",
                a -> CompanyCalendar.nextBusinessDay(d(a, 0), s(a, 1)));
        r.add("dates.calendar.prev_business_day", "date string", "date",
                a -> CompanyCalendar.prevBusinessDay(d(a, 0), s(a, 1)));
        r.add("dates.calendar.add_business_days", "date int string", "date",
                a -> CompanyCalendar.addBusinessDays(d(a, 0), i(a, 1), s(a, 2)));
        r.add("dates.calendar.adjust", "date enum string", "date", a -> CompanyCalendar.adjust(d(a, 0), i(a, 1), s(a, 2)));
        r.add("dates.calendar.count_business_days", "date date string", "int",
                a -> CompanyCalendar.countBusinessDays(d(a, 0), d(a, 1), s(a, 2)));
        r.add("dates.calendar.list_business_days", "date date string", "list:date",
                a -> CompanyCalendar.listBusinessDays(d(a, 0), d(a, 1), s(a, 2)));
        r.add("dates.calendar.list_closed_days", "date date string", "table",
                a -> CompanyCalendar.listClosedDays(d(a, 0), d(a, 1), s(a, 2)));
        r.add("dates.calendar.business_days_in_month", "int int string", "int",
                a -> CompanyCalendar.businessDaysInMonth(i(a, 0), i(a, 1), s(a, 2)));
        r.add("dates.calendar.nth_business_day", "int int int string", "date",
                a -> CompanyCalendar.nthBusinessDay(i(a, 0), i(a, 1), i(a, 2), s(a, 3)));
        r.add("dates.calendar.last_business_day", "int int string", "date",
                a -> CompanyCalendar.lastBusinessDay(i(a, 0), i(a, 1), s(a, 2)));
        r.add("dates.calendar.add_business_minutes", "string int string string", "string",
                a -> CompanyCalendar.addBusinessMinutes(s(a, 0), i(a, 1), s(a, 2), s(a, 3)));
        r.add("dates.calendar.business_minutes_between", "string string string string", "int",
                a -> CompanyCalendar.businessMinutesBetween(s(a, 0), s(a, 1), s(a, 2), s(a, 3)));
        r.add("dates.holidays.list_year", "int", "table", a -> HolidayList.listYear(i(a, 0)));
        r.add("dates.holidays.list_range", "date date", "table", a -> HolidayList.listRange(d(a, 0), d(a, 1)));
        r.add("dates.holidays.next_holiday", "date", "table",
                a -> Collections.singletonList(HolidayList.nextHoliday(d(a, 0))));
    }
}
