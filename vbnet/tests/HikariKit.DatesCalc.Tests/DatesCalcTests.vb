Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Dates
Imports MileageTechno.HikariKit.DatesCalc
Imports Xunit

Namespace MileageTechno.HikariKit.DatesCalc.Tests

    Public Class DatesCalcTests

        Private Shared ReadOnly Tables As String() = New String() {
            "dates_ext_calc_weekday.tsv",
            "dates_ext_calc_add.tsv",
            "dates_ext_calc_diff.tsv",
            "dates_ext_calc_month.tsv",
            "dates_ext_calc_week.tsv",
            "dates_ext_calc_fiscal.tsv",
            "dates_ext_calc_period.tsv",
            "dates_ext_calc_era.tsv"
        }

        Private Shared Function BuildFns() As SortedDictionary(Of String, Func(Of String(), Object))
            Dim f As New SortedDictionary(Of String, Func(Of String(), Object))(StringComparer.Ordinal)
            f("dates.calc.weekday") = Function(r) DateCalc.Weekday(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.calc.weekday_name") = Function(r) DateCalc.WeekdayName(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.calc.is_weekend") = Function(r) DateCalc.IsWeekend(Vectors.D(r(0)))
            f("dates.calc.next_weekday") = Function(r) DateCalc.NextWeekday(Vectors.D(r(0)), Vectors.I(r(1)), r(2) = "true")
            f("dates.calc.prev_weekday") = Function(r) DateCalc.PrevWeekday(Vectors.D(r(0)), Vectors.I(r(1)), r(2) = "true")
            f("dates.calc.nth_weekday") = Function(r) DateCalc.NthWeekday(Vectors.I(r(0)), Vectors.I(r(1)), Vectors.I(r(2)), Vectors.I(r(3)))
            f("dates.calc.add_days") = Function(r) DateCalc.AddDays(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.calc.add_weeks") = Function(r) DateCalc.AddWeeks(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.calc.add_months") = Function(r) DateCalc.AddMonths(Vectors.D(r(0)), Vectors.I(r(1)), Vectors.I(r(2)))
            f("dates.calc.add_years") = Function(r) DateCalc.AddYears(Vectors.D(r(0)), Vectors.I(r(1)), Vectors.I(r(2)))
            f("dates.calc.add_ymd") = Function(r) DateCalc.AddYmd(Vectors.D(r(0)), Vectors.I(r(1)), Vectors.I(r(2)), Vectors.I(r(3)), Vectors.I(r(4)))
            f("dates.calc.diff_days") = Function(r) DateCalc.DiffDays(Vectors.D(r(0)), Vectors.D(r(1)))
            f("dates.calc.diff_weeks") = Function(r) DateCalc.DiffWeeks(Vectors.D(r(0)), Vectors.D(r(1)))
            f("dates.calc.diff_months") = Function(r) DateCalc.DiffMonths(Vectors.D(r(0)), Vectors.D(r(1)))
            f("dates.calc.diff_years") = Function(r) DateCalc.DiffYears(Vectors.D(r(0)), Vectors.D(r(1)))
            f("dates.calc.diff_ymd") = Function(r) DateCalc.DiffYmd(Vectors.D(r(0)), Vectors.D(r(1)))
            f("dates.calc.first_of_month") = Function(r) DateCalc.FirstOfMonth(Vectors.D(r(0)))
            f("dates.calc.end_of_month") = Function(r) DateCalc.EndOfMonth(Vectors.D(r(0)))
            f("dates.calc.days_in_month") = Function(r) DateCalc.DaysInMonth(Vectors.I(r(0)), Vectors.I(r(1)))
            f("dates.calc.is_leap_year") = Function(r) DateCalc.IsLeapYear(Vectors.I(r(0)))
            f("dates.calc.day_of_year") = Function(r) DateCalc.DayOfYear(Vectors.D(r(0)))
            f("dates.calc.add_year_month") = Function(r) DateCalc.AddYearMonth(r(0), Vectors.I(r(1)))
            f("dates.calc.diff_year_month") = Function(r) DateCalc.DiffYearMonth(r(0), r(1))
            f("dates.calc.list_year_months") = Function(r) DateCalc.ListYearMonths(r(0), r(1))
            f("dates.calc.week_start") = Function(r) DateCalc.WeekStart(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.calc.week_end") = Function(r) DateCalc.WeekEnd(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.calc.iso_week") = Function(r) DateCalc.IsoWeek(Vectors.D(r(0)))
            f("dates.calc.iso_week_year") = Function(r) DateCalc.IsoWeekYear(Vectors.D(r(0)))
            f("dates.calc.week_of_month") = Function(r) DateCalc.WeekOfMonth(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.calc.fiscal_year") = Function(r) DateCalc.FiscalYear(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.calc.fiscal_year_start") = Function(r) DateCalc.FiscalYearStart(Vectors.I(r(0)), Vectors.I(r(1)))
            f("dates.calc.fiscal_year_end") = Function(r) DateCalc.FiscalYearEnd(Vectors.I(r(0)), Vectors.I(r(1)))
            f("dates.calc.fiscal_quarter") = Function(r) DateCalc.FiscalQuarter(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.calc.quarter_start") = Function(r) DateCalc.QuarterStart(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.calc.quarter_end") = Function(r) DateCalc.QuarterEnd(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.calc.fiscal_half") = Function(r) DateCalc.FiscalHalf(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.calc.overlaps") = Function(r) DateCalc.Overlaps(Vectors.D(r(0)), Vectors.D(r(1)), Vectors.D(r(2)), Vectors.D(r(3)))
            f("dates.calc.overlap_days") = Function(r) DateCalc.OverlapDays(Vectors.D(r(0)), Vectors.D(r(1)), Vectors.D(r(2)), Vectors.D(r(3)))
            f("dates.calc.list_days") = Function(r) DateCalc.ListDays(Vectors.D(r(0)), Vectors.D(r(1)), Vectors.I(r(2)))
            f("dates.calc.is_valid_date") = Function(r) DateCalc.IsValidDate(r(0))
            f("dates.wareki.era_of") = Function(r) DateCalc.EraOf(Vectors.D(r(0)))
            f("dates.wareki.era_year") = Function(r) DateCalc.EraYear(Vectors.D(r(0)))
            f("dates.wareki.eras") = Function(r) DateCalc.Eras()
            f("dates.wareki.to_seireki") = Function(r) DateCalc.ToSeireki(r(0), Vectors.I(r(1)))
            f("dates.wareki.year_from_code") = Function(r) DateCalc.YearFromCode(r(0), Vectors.I(r(1)))
            f("dates.wareki.from_code") = Function(r) DateCalc.FromCode(r(0), Vectors.I(r(1)))
            f("dates.wareki.to_code") = Function(r) DateCalc.ToCode(Vectors.D(r(0)), Vectors.I(r(1)))
            f("dates.wareki.code_to_ymd") = Function(r) DateCalc.CodeToYmd(r(0), Vectors.I(r(1)))
            f("dates.wareki.ymd_to_code") = Function(r) DateCalc.YmdToCode(r(0), Vectors.I(r(1)))
            f("dates.wareki.format_with_rule") = Function(r) DateCalc.FormatWithRule(Vectors.D(r(0)), Vectors.I(r(1)), Vectors.I(r(2)))
            f("dates.calc.eto_of_year") = Function(r) DateCalc.EtoOfYear(Vectors.I(r(0)))
            f("dates.calc.eto_of_day") = Function(r) DateCalc.EtoOfDay(Vectors.D(r(0)))
            f("dates.ages.school_grade") = Function(r) DateCalc.SchoolGrade(Vectors.D(r(0)), Vectors.D(r(1)))
            Return f
        End Function

        <Fact>
        Public Sub 全関数の正解表()
            Dim fns As SortedDictionary(Of String, Func(Of String(), Object)) = BuildFns()
            Assert.Equal(53, fns.Count)
            Dim n As Integer = Vectors.Check(Tables, fns)
            Assert.True(n > 3000, "照合した行数: " & n)
        End Sub

        <Fact>
        Public Sub 日付型で受け渡す()
            Assert.Equal(New DateTime(2026, 2, 28), DateCalc.AddMonths(New DateTime(2026, 1, 31), 1))
            Assert.Equal(New DateTime(2026, 3, 3), DateCalc.AddMonths(New DateTime(2026, 1, 31), 1, DateCalc.EndOverflow))
            Assert.Equal("1,1,1", String.Join(",", DateCalc.DiffYmd(New DateTime(2026, 1, 31), New DateTime(2027, 3, 1))))
            Assert.Equal("令和", DateCalc.EraOf(New DateTime(2026, 12, 10, 23, 59, 0)))          ' 時刻は無視
        End Sub

        <Fact>
        Public Sub 範囲とエラーの種類()
            Dim e As HikariKitDateException = Assert.Throws(Of HikariKitDateException)(Sub() DateCalc.AddDays(New DateTime(9999, 12, 31), 1))
            Assert.Equal(HikariKitDateErrorKind.Range, e.Kind)
            e = Assert.Throws(Of HikariKitDateException)(Sub() DateCalc.NthWeekday(2026, 2, 5, 1))
            Assert.Equal(HikariKitDateErrorKind.Invalid, e.Kind)
            e = Assert.Throws(Of HikariKitDateException)(Sub() DateCalc.EraOf(New DateTime(1872, 12, 31)))
            Assert.Equal(HikariKitDateErrorKind.Range, e.Kind)
        End Sub

        <Fact>
        Public Sub 一覧は3700個まで()
            Assert.Equal(3653, DateCalc.ListDays(New DateTime(2026, 1, 1), New DateTime(2036, 1, 1), 127).Count)
            Assert.Throws(Of HikariKitDateException)(Sub() DateCalc.ListDays(New DateTime(2000, 1, 1), New DateTime(2020, 1, 1), 127))
        End Sub

    End Class

End Namespace
