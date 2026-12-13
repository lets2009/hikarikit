package com.mileagetechno.hikarikit.datescalendar

import com.mileagetechno.hikarikit.Vectors
import com.mileagetechno.hikarikit.date.HikariKitDateException
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test
import java.time.LocalDate

/** 会社のカレンダー・祝日の一覧・営業時間のテスト（全言語共通の正解表 dates_ext_calendar_*・holidays・hours を全件照合）。 */
class DatesCalendarTest {
    @Test
    fun 全関数の正解表() {
        val f = HashMap<String, Vectors.Call>()
        f["dates.calendar.normalize"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.normalize(a) }
        f["dates.calendar.is_business_day"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.isBusinessDay(Vectors.date(a), b) }
        f["dates.calendar.closed_reason"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.closedReason(Vectors.date(a), b) }
        f["dates.calendar.next_business_day"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.nextBusinessDay(Vectors.date(a), b) }
        f["dates.calendar.prev_business_day"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.prevBusinessDay(Vectors.date(a), b) }
        f["dates.calendar.add_business_days"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.addBusinessDays(Vectors.date(a), b.toInt(), c) }
        f["dates.calendar.adjust"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.adjust(Vectors.date(a), b.toInt(), c) }
        f["dates.calendar.count_business_days"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.countBusinessDays(Vectors.date(a), Vectors.date(b), c) }
        f["dates.calendar.list_business_days"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.listBusinessDays(Vectors.date(a), Vectors.date(b), c) }
        f["dates.calendar.list_closed_days"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.listClosedDays(Vectors.date(a), Vectors.date(b), c) }
        f["dates.calendar.business_days_in_month"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.businessDaysInMonth(a.toInt(), b.toInt(), c) }
        f["dates.calendar.nth_business_day"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.nthBusinessDay(a.toInt(), b.toInt(), c.toInt(), d) }
        f["dates.calendar.last_business_day"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.lastBusinessDay(a.toInt(), b.toInt(), c) }
        f["dates.calendar.add_business_minutes"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.addBusinessMinutes(a, b.toInt(), c, d) }
        f["dates.calendar.business_minutes_between"] = Vectors.Call { a, b, c, d, e -> CompanyCalendar.businessMinutesBetween(a, b, c, d) }
        f["dates.holidays.list_year"] = Vectors.Call { a, b, c, d, e -> HolidayList.listYear(a.toInt()) }
        f["dates.holidays.list_range"] = Vectors.Call { a, b, c, d, e -> HolidayList.listRange(Vectors.date(a), Vectors.date(b)) }
        f["dates.holidays.next_holiday"] = Vectors.Call { a, b, c, d, e -> listOf(HolidayList.nextHoliday(Vectors.date(a))) }
        assertEquals(18, f.size)
        val n = Vectors.checkExt(
            f, "dates_ext_calendar_def.tsv", "dates_ext_calendar_move.tsv", "dates_ext_calendar_count.tsv",
            "dates_ext_holidays.tsv", "dates_ext_hours.tsv",
        )
        assertTrue(n > 1500, "照合した行数: $n")
        println("dates_calendar: 18 関数・$n 行を照合")
    }

    @Test
    fun 定義の誤りは場所つき() {
        var e = assertThrows(HikariKitCalendarException::class.java) {
            CompanyCalendar.normalize("base=std;yearly=12-29..01-03,13-01")
        }
        assertEquals(HikariKitDateException.Kind.INVALID, e.kind)
        assertEquals("yearly:2", e.where)
        e = assertThrows(HikariKitCalendarException::class.java) { CompanyCalendar.normalize("foo=1") }
        assertEquals("foo", e.where)
        e = assertThrows(HikariKitCalendarException::class.java) {
            CompanyCalendar.addBusinessMinutes("2026-12-10 09:00", -1, "09:00-18:00", "base=std")
        }
        assertNull(e.where)
    }

    @Test
    fun 日付型で受け渡す() {
        assertEquals(LocalDate.of(2026, 12, 30), CompanyCalendar.addBusinessDays(LocalDate.of(2026, 12, 25), 3, "base=std"))
        assertNull(CompanyCalendar.closedReason(LocalDate.of(2026, 12, 10), "base=std"))
        assertEquals("土曜", CompanyCalendar.closedReason(LocalDate.of(2026, 12, 12), "base=std"))
        assertEquals(listOf("2027-01-01", "元日"), HolidayList.nextHoliday(LocalDate.of(2026, 12, 9)))
    }
}
