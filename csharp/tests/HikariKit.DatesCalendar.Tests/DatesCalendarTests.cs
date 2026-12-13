using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Dates;
using Xunit;
using static MileageTechno.HikariKit.DatesCalendar.Tests.Vectors;

namespace MileageTechno.HikariKit.DatesCalendar.Tests
{
    public class DatesCalendarTests
    {
        private static readonly string[] Tables =
        {
            "dates_ext_calendar_def.tsv", "dates_ext_calendar_move.tsv", "dates_ext_calendar_count.tsv",
            "dates_ext_holidays.tsv", "dates_ext_hours.tsv",
        };

        private static SortedDictionary<string, Func<string[], object>> Fns()
        {
            var f = new SortedDictionary<string, Func<string[], object>>(StringComparer.Ordinal);
            f["dates.calendar.normalize"] = r => CompanyCalendar.Normalize(r[0]);
            f["dates.calendar.is_business_day"] = r => CompanyCalendar.IsBusinessDay(D(r[0]), r[1]);
            f["dates.calendar.closed_reason"] = r => CompanyCalendar.ClosedReason(D(r[0]), r[1]);
            f["dates.calendar.next_business_day"] = r => CompanyCalendar.NextBusinessDay(D(r[0]), r[1]);
            f["dates.calendar.prev_business_day"] = r => CompanyCalendar.PrevBusinessDay(D(r[0]), r[1]);
            f["dates.calendar.add_business_days"] = r => CompanyCalendar.AddBusinessDays(D(r[0]), I(r[1]), r[2]);
            f["dates.calendar.adjust"] = r => CompanyCalendar.Adjust(D(r[0]), I(r[1]), r[2]);
            f["dates.calendar.count_business_days"] = r => CompanyCalendar.CountBusinessDays(D(r[0]), D(r[1]), r[2]);
            f["dates.calendar.list_business_days"] = r => CompanyCalendar.ListBusinessDays(D(r[0]), D(r[1]), r[2]);
            f["dates.calendar.list_closed_days"] = r => CompanyCalendar.ListClosedDays(D(r[0]), D(r[1]), r[2]);
            f["dates.calendar.business_days_in_month"] = r => CompanyCalendar.BusinessDaysInMonth(I(r[0]), I(r[1]), r[2]);
            f["dates.calendar.nth_business_day"] = r => CompanyCalendar.NthBusinessDay(I(r[0]), I(r[1]), I(r[2]), r[3]);
            f["dates.calendar.last_business_day"] = r => CompanyCalendar.LastBusinessDay(I(r[0]), I(r[1]), r[2]);
            f["dates.calendar.add_business_minutes"] = r => CompanyCalendar.AddBusinessMinutes(r[0], I(r[1]), r[2], r[3]);
            f["dates.calendar.business_minutes_between"] = r => CompanyCalendar.BusinessMinutesBetween(r[0], r[1], r[2], r[3]);
            f["dates.holidays.list_year"] = r => HolidayList.ListYear(I(r[0]));
            f["dates.holidays.list_range"] = r => HolidayList.ListRange(D(r[0]), D(r[1]));
            f["dates.holidays.next_holiday"] = r => new List<string[]> { HolidayList.NextHoliday(D(r[0])) };
            return f;
        }

        [Fact]
        public void 全関数の正解表()
        {
            var fns = Fns();
            Assert.Equal(18, fns.Count);
            int n = Check(Tables, fns);
            Assert.True(n > 1500, "照合した行数: " + n);
        }

        [Fact]
        public void 定義の誤りは場所つき()
        {
            var e = Assert.Throws<HikariKitCalendarException>(() => CompanyCalendar.Normalize("base=std;yearly=12-29..01-03,13-01"));
            Assert.Equal(HikariKitDateErrorKind.Invalid, e.Kind);
            Assert.Equal("yearly:2", e.Where);
            e = Assert.Throws<HikariKitCalendarException>(() => CompanyCalendar.Normalize("foo=1"));
            Assert.Equal("foo", e.Where);
        }

        [Fact]
        public void 日付型で受け渡す()
        {
            Assert.Equal(new DateTime(2026, 12, 30), CompanyCalendar.AddBusinessDays(new DateTime(2026, 12, 25), 3, "base=std"));
            Assert.Null(CompanyCalendar.ClosedReason(new DateTime(2026, 12, 10), "base=std"));
            Assert.Equal("土曜", CompanyCalendar.ClosedReason(new DateTime(2026, 12, 12), "base=std"));
            Assert.Equal(new[] { "2027-01-01", "元日" }, HolidayList.NextHoliday(new DateTime(2026, 12, 9)));
        }
    }
}
