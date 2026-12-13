package com.mileagetechno.hikarikit.datescalendar;

import static com.mileagetechno.hikarikit.ExtVectors.check;
import static com.mileagetechno.hikarikit.ExtVectors.date;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.mileagetechno.hikarikit.ExtVectors.Call;
import com.mileagetechno.hikarikit.date.HikariKitDateException;
import java.time.LocalDate;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashMap;
import java.util.Map;
import org.junit.jupiter.api.Test;

/** 会社のカレンダー・祝日の一覧・営業時間のテスト（全言語共通の正解表 dates_ext_calendar_*・holidays・hours を全件照合）。 */
class DatesCalendarVectorsTest {
    private static int i(String s) {
        return Integer.parseInt(s);
    }

    @Test
    void 全関数の正解表() throws Exception {
        Map<String, Call> f = new HashMap<>();
        f.put("dates.calendar.normalize", (a, b, c, d, e) -> CompanyCalendar.normalize(a));
        f.put("dates.calendar.is_business_day", (a, b, c, d, e) -> CompanyCalendar.isBusinessDay(date(a), b));
        f.put("dates.calendar.closed_reason", (a, b, c, d, e) -> CompanyCalendar.closedReason(date(a), b));
        f.put("dates.calendar.next_business_day", (a, b, c, d, e) -> CompanyCalendar.nextBusinessDay(date(a), b));
        f.put("dates.calendar.prev_business_day", (a, b, c, d, e) -> CompanyCalendar.prevBusinessDay(date(a), b));
        f.put("dates.calendar.add_business_days", (a, b, c, d, e) -> CompanyCalendar.addBusinessDays(date(a), i(b), c));
        f.put("dates.calendar.adjust", (a, b, c, d, e) -> CompanyCalendar.adjust(date(a), i(b), c));
        f.put("dates.calendar.count_business_days", (a, b, c, d, e) -> CompanyCalendar.countBusinessDays(date(a), date(b), c));
        f.put("dates.calendar.list_business_days", (a, b, c, d, e) -> CompanyCalendar.listBusinessDays(date(a), date(b), c));
        f.put("dates.calendar.list_closed_days", (a, b, c, d, e) -> CompanyCalendar.listClosedDays(date(a), date(b), c));
        f.put("dates.calendar.business_days_in_month", (a, b, c, d, e) -> CompanyCalendar.businessDaysInMonth(i(a), i(b), c));
        f.put("dates.calendar.nth_business_day", (a, b, c, d, e) -> CompanyCalendar.nthBusinessDay(i(a), i(b), i(c), d));
        f.put("dates.calendar.last_business_day", (a, b, c, d, e) -> CompanyCalendar.lastBusinessDay(i(a), i(b), c));
        f.put("dates.calendar.add_business_minutes", (a, b, c, d, e) -> CompanyCalendar.addBusinessMinutes(a, i(b), c, d));
        f.put("dates.calendar.business_minutes_between", (a, b, c, d, e) -> CompanyCalendar.businessMinutesBetween(a, b, c, d));
        f.put("dates.holidays.list_year", (a, b, c, d, e) -> HolidayList.listYear(i(a)));
        f.put("dates.holidays.list_range", (a, b, c, d, e) -> HolidayList.listRange(date(a), date(b)));
        f.put("dates.holidays.next_holiday", (a, b, c, d, e) -> Collections.singletonList(HolidayList.nextHoliday(date(a))));
        assertEquals(18, f.size());
        int n = check(f, "dates_ext_calendar_def.tsv", "dates_ext_calendar_move.tsv", "dates_ext_calendar_count.tsv",
                "dates_ext_holidays.tsv", "dates_ext_hours.tsv");
        assertTrue(n > 1500, "照合した行数: " + n);
        System.out.println("dates_calendar: 18 関数・" + n + " 行を照合");
    }

    @Test
    void 定義の誤りは場所つき() {
        HikariKitCalendarException e = assertThrows(HikariKitCalendarException.class,
                () -> CompanyCalendar.normalize("base=std;yearly=12-29..01-03,13-01"));
        assertEquals(HikariKitDateException.Kind.INVALID, e.getKind());
        assertEquals("yearly:2", e.getWhere());
        e = assertThrows(HikariKitCalendarException.class, () -> CompanyCalendar.normalize("foo=1"));
        assertEquals("foo", e.getWhere());
        e = assertThrows(HikariKitCalendarException.class, () -> CompanyCalendar.addBusinessMinutes("2026-12-10 09:00", -1, "09:00-18:00", "base=std"));
        assertNull(e.getWhere());
    }

    @Test
    void 日付型で受け渡す() {
        assertEquals(LocalDate.of(2026, 12, 30), CompanyCalendar.addBusinessDays(LocalDate.of(2026, 12, 25), 3, "base=std"));
        assertNull(CompanyCalendar.closedReason(LocalDate.of(2026, 12, 10), "base=std"));
        assertEquals("土曜", CompanyCalendar.closedReason(LocalDate.of(2026, 12, 12), "base=std"));
        assertEquals(Arrays.asList("2027-01-01", "元日"), HolidayList.nextHoliday(LocalDate.of(2026, 12, 9)));
    }
}
