using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Dates;
using Xunit;
using static MileageTechno.HikariKit.DatesCalc.Tests.Vectors;

namespace MileageTechno.HikariKit.DatesCalc.Tests
{
    public class DatesCalcTests
    {
        private static readonly string[] Tables =
        {
            "dates_ext_calc_weekday.tsv", "dates_ext_calc_add.tsv", "dates_ext_calc_diff.tsv", "dates_ext_calc_month.tsv",
            "dates_ext_calc_week.tsv", "dates_ext_calc_fiscal.tsv", "dates_ext_calc_period.tsv", "dates_ext_calc_era.tsv",
        };

        private static SortedDictionary<string, Func<string[], object>> Fns()
        {
            var f = new SortedDictionary<string, Func<string[], object>>(StringComparer.Ordinal);
            f["dates.calc.weekday"] = r => DateCalc.Weekday(D(r[0]), I(r[1]));
            f["dates.calc.weekday_name"] = r => DateCalc.WeekdayName(D(r[0]), I(r[1]));
            f["dates.calc.is_weekend"] = r => DateCalc.IsWeekend(D(r[0]));
            f["dates.calc.next_weekday"] = r => DateCalc.NextWeekday(D(r[0]), I(r[1]), r[2] == "true");
            f["dates.calc.prev_weekday"] = r => DateCalc.PrevWeekday(D(r[0]), I(r[1]), r[2] == "true");
            f["dates.calc.nth_weekday"] = r => DateCalc.NthWeekday(I(r[0]), I(r[1]), I(r[2]), I(r[3]));
            f["dates.calc.add_days"] = r => DateCalc.AddDays(D(r[0]), I(r[1]));
            f["dates.calc.add_weeks"] = r => DateCalc.AddWeeks(D(r[0]), I(r[1]));
            f["dates.calc.add_months"] = r => DateCalc.AddMonths(D(r[0]), I(r[1]), I(r[2]));
            f["dates.calc.add_years"] = r => DateCalc.AddYears(D(r[0]), I(r[1]), I(r[2]));
            f["dates.calc.add_ymd"] = r => DateCalc.AddYmd(D(r[0]), I(r[1]), I(r[2]), I(r[3]), I(r[4]));
            f["dates.calc.diff_days"] = r => DateCalc.DiffDays(D(r[0]), D(r[1]));
            f["dates.calc.diff_weeks"] = r => DateCalc.DiffWeeks(D(r[0]), D(r[1]));
            f["dates.calc.diff_months"] = r => DateCalc.DiffMonths(D(r[0]), D(r[1]));
            f["dates.calc.diff_years"] = r => DateCalc.DiffYears(D(r[0]), D(r[1]));
            f["dates.calc.diff_ymd"] = r => DateCalc.DiffYmd(D(r[0]), D(r[1]));
            f["dates.calc.first_of_month"] = r => DateCalc.FirstOfMonth(D(r[0]));
            f["dates.calc.end_of_month"] = r => DateCalc.EndOfMonth(D(r[0]));
            f["dates.calc.days_in_month"] = r => DateCalc.DaysInMonth(I(r[0]), I(r[1]));
            f["dates.calc.is_leap_year"] = r => DateCalc.IsLeapYear(I(r[0]));
            f["dates.calc.day_of_year"] = r => DateCalc.DayOfYear(D(r[0]));
            f["dates.calc.add_year_month"] = r => DateCalc.AddYearMonth(r[0], I(r[1]));
            f["dates.calc.diff_year_month"] = r => DateCalc.DiffYearMonth(r[0], r[1]);
            f["dates.calc.list_year_months"] = r => DateCalc.ListYearMonths(r[0], r[1]);
            f["dates.calc.week_start"] = r => DateCalc.WeekStart(D(r[0]), I(r[1]));
            f["dates.calc.week_end"] = r => DateCalc.WeekEnd(D(r[0]), I(r[1]));
            f["dates.calc.iso_week"] = r => DateCalc.IsoWeek(D(r[0]));
            f["dates.calc.iso_week_year"] = r => DateCalc.IsoWeekYear(D(r[0]));
            f["dates.calc.week_of_month"] = r => DateCalc.WeekOfMonth(D(r[0]), I(r[1]));
            f["dates.calc.fiscal_year"] = r => DateCalc.FiscalYear(D(r[0]), I(r[1]));
            f["dates.calc.fiscal_year_start"] = r => DateCalc.FiscalYearStart(I(r[0]), I(r[1]));
            f["dates.calc.fiscal_year_end"] = r => DateCalc.FiscalYearEnd(I(r[0]), I(r[1]));
            f["dates.calc.fiscal_quarter"] = r => DateCalc.FiscalQuarter(D(r[0]), I(r[1]));
            f["dates.calc.quarter_start"] = r => DateCalc.QuarterStart(D(r[0]), I(r[1]));
            f["dates.calc.quarter_end"] = r => DateCalc.QuarterEnd(D(r[0]), I(r[1]));
            f["dates.calc.fiscal_half"] = r => DateCalc.FiscalHalf(D(r[0]), I(r[1]));
            f["dates.calc.overlaps"] = r => DateCalc.Overlaps(D(r[0]), D(r[1]), D(r[2]), D(r[3]));
            f["dates.calc.overlap_days"] = r => DateCalc.OverlapDays(D(r[0]), D(r[1]), D(r[2]), D(r[3]));
            f["dates.calc.list_days"] = r => DateCalc.ListDays(D(r[0]), D(r[1]), I(r[2]));
            f["dates.calc.is_valid_date"] = r => DateCalc.IsValidDate(r[0]);
            f["dates.wareki.era_of"] = r => DateCalc.EraOf(D(r[0]));
            f["dates.wareki.era_year"] = r => DateCalc.EraYear(D(r[0]));
            f["dates.wareki.eras"] = r => DateCalc.Eras();
            f["dates.wareki.to_seireki"] = r => DateCalc.ToSeireki(r[0], I(r[1]));
            f["dates.wareki.year_from_code"] = r => DateCalc.YearFromCode(r[0], I(r[1]));
            f["dates.wareki.from_code"] = r => DateCalc.FromCode(r[0], I(r[1]));
            f["dates.wareki.to_code"] = r => DateCalc.ToCode(D(r[0]), I(r[1]));
            f["dates.wareki.code_to_ymd"] = r => DateCalc.CodeToYmd(r[0], I(r[1]));
            f["dates.wareki.ymd_to_code"] = r => DateCalc.YmdToCode(r[0], I(r[1]));
            f["dates.wareki.format_with_rule"] = r => DateCalc.FormatWithRule(D(r[0]), I(r[1]), I(r[2]));
            f["dates.calc.eto_of_year"] = r => DateCalc.EtoOfYear(I(r[0]));
            f["dates.calc.eto_of_day"] = r => DateCalc.EtoOfDay(D(r[0]));
            f["dates.ages.school_grade"] = r => DateCalc.SchoolGrade(D(r[0]), D(r[1]));
            return f;
        }

        [Fact]
        public void 全関数の正解表()
        {
            var fns = Fns();
            Assert.Equal(53, fns.Count);
            int n = Check(Tables, fns);
            Assert.True(n > 3000, "照合した行数: " + n);
        }

        [Fact]
        public void 日付型で受け渡す()
        {
            Assert.Equal(new DateTime(2026, 2, 28), DateCalc.AddMonths(new DateTime(2026, 1, 31), 1));
            Assert.Equal(new DateTime(2026, 3, 3), DateCalc.AddMonths(new DateTime(2026, 1, 31), 1, DateCalc.EndOverflow));
            Assert.Equal(new[] { 1, 1, 1 }, DateCalc.DiffYmd(new DateTime(2026, 1, 31), new DateTime(2027, 3, 1)));
            Assert.Equal("令和", DateCalc.EraOf(new DateTime(2026, 12, 10, 23, 59, 0)));          // 時刻は無視
        }

        [Fact]
        public void 範囲とエラーの種類()
        {
            var e = Assert.Throws<HikariKitDateException>(() => DateCalc.AddDays(new DateTime(9999, 12, 31), 1));
            Assert.Equal(HikariKitDateErrorKind.Range, e.Kind);
            e = Assert.Throws<HikariKitDateException>(() => DateCalc.NthWeekday(2026, 2, 5, 1));
            Assert.Equal(HikariKitDateErrorKind.Invalid, e.Kind);
            e = Assert.Throws<HikariKitDateException>(() => DateCalc.EraOf(new DateTime(1872, 12, 31)));
            Assert.Equal(HikariKitDateErrorKind.Range, e.Kind);
        }

        [Fact]
        public void 一覧は3700個まで()
        {
            Assert.Equal(3653, DateCalc.ListDays(new DateTime(2026, 1, 1), new DateTime(2036, 1, 1), 127).Count);
            Assert.Throws<HikariKitDateException>(() => DateCalc.ListDays(new DateTime(2000, 1, 1), new DateTime(2020, 1, 1), 127));
        }
    }
}
