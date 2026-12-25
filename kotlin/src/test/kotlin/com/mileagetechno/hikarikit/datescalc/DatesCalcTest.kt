package com.mileagetechno.hikarikit.datescalc

import com.mileagetechno.hikarikit.Vectors
import com.mileagetechno.hikarikit.date.HikariKitDateException
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test
import java.time.LocalDate

/** 日付の計算モジュールのテスト（全言語共通の正解表 dates_ext_calc_*.tsv を、全関数・全件で照合）。 */
class DatesCalcTest {
    private fun fns(): Map<String, Vectors.Call> {
        val f = HashMap<String, Vectors.Call>()
        f["dates.calc.weekday"] = Vectors.Call { a, b, c, d, e -> DateCalc.weekday(Vectors.date(a), b.toInt()) }
        f["dates.calc.weekday_name"] = Vectors.Call { a, b, c, d, e -> DateCalc.weekdayName(Vectors.date(a), b.toInt()) }
        f["dates.calc.is_weekend"] = Vectors.Call { a, b, c, d, e -> DateCalc.isWeekend(Vectors.date(a)) }
        f["dates.calc.next_weekday"] = Vectors.Call { a, b, c, d, e -> DateCalc.nextWeekday(Vectors.date(a), b.toInt(), c == "true") }
        f["dates.calc.prev_weekday"] = Vectors.Call { a, b, c, d, e -> DateCalc.prevWeekday(Vectors.date(a), b.toInt(), c == "true") }
        f["dates.calc.nth_weekday"] = Vectors.Call { a, b, c, d, e -> DateCalc.nthWeekday(a.toInt(), b.toInt(), c.toInt(), d.toInt()) }
        f["dates.calc.add_days"] = Vectors.Call { a, b, c, d, e -> DateCalc.addDays(Vectors.date(a), b.toInt()) }
        f["dates.calc.add_weeks"] = Vectors.Call { a, b, c, d, e -> DateCalc.addWeeks(Vectors.date(a), b.toInt()) }
        f["dates.calc.add_months"] = Vectors.Call { a, b, c, d, e -> DateCalc.addMonths(Vectors.date(a), b.toInt(), c.toInt()) }
        f["dates.calc.add_years"] = Vectors.Call { a, b, c, d, e -> DateCalc.addYears(Vectors.date(a), b.toInt(), c.toInt()) }
        f["dates.calc.add_ymd"] = Vectors.Call { a, b, c, d, e -> DateCalc.addYmd(Vectors.date(a), b.toInt(), c.toInt(), d.toInt(), e.toInt()) }
        f["dates.calc.diff_days"] = Vectors.Call { a, b, c, d, e -> DateCalc.diffDays(Vectors.date(a), Vectors.date(b)) }
        f["dates.calc.diff_weeks"] = Vectors.Call { a, b, c, d, e -> DateCalc.diffWeeks(Vectors.date(a), Vectors.date(b)) }
        f["dates.calc.diff_months"] = Vectors.Call { a, b, c, d, e -> DateCalc.diffMonths(Vectors.date(a), Vectors.date(b)) }
        f["dates.calc.diff_years"] = Vectors.Call { a, b, c, d, e -> DateCalc.diffYears(Vectors.date(a), Vectors.date(b)) }
        f["dates.calc.diff_ymd"] = Vectors.Call { a, b, c, d, e -> DateCalc.diffYmd(Vectors.date(a), Vectors.date(b)) }
        f["dates.calc.first_of_month"] = Vectors.Call { a, b, c, d, e -> DateCalc.firstOfMonth(Vectors.date(a)) }
        f["dates.calc.end_of_month"] = Vectors.Call { a, b, c, d, e -> DateCalc.endOfMonth(Vectors.date(a)) }
        f["dates.calc.days_in_month"] = Vectors.Call { a, b, c, d, e -> DateCalc.daysInMonth(a.toInt(), b.toInt()) }
        f["dates.calc.is_leap_year"] = Vectors.Call { a, b, c, d, e -> DateCalc.isLeapYear(a.toInt()) }
        f["dates.calc.day_of_year"] = Vectors.Call { a, b, c, d, e -> DateCalc.dayOfYear(Vectors.date(a)) }
        f["dates.calc.add_year_month"] = Vectors.Call { a, b, c, d, e -> DateCalc.addYearMonth(a, b.toInt()) }
        f["dates.calc.diff_year_month"] = Vectors.Call { a, b, c, d, e -> DateCalc.diffYearMonth(a, b) }
        f["dates.calc.list_year_months"] = Vectors.Call { a, b, c, d, e -> DateCalc.listYearMonths(a, b) }
        f["dates.calc.week_start"] = Vectors.Call { a, b, c, d, e -> DateCalc.weekStart(Vectors.date(a), b.toInt()) }
        f["dates.calc.week_end"] = Vectors.Call { a, b, c, d, e -> DateCalc.weekEnd(Vectors.date(a), b.toInt()) }
        f["dates.calc.iso_week"] = Vectors.Call { a, b, c, d, e -> DateCalc.isoWeek(Vectors.date(a)) }
        f["dates.calc.iso_week_year"] = Vectors.Call { a, b, c, d, e -> DateCalc.isoWeekYear(Vectors.date(a)) }
        f["dates.calc.week_of_month"] = Vectors.Call { a, b, c, d, e -> DateCalc.weekOfMonth(Vectors.date(a), b.toInt()) }
        f["dates.calc.fiscal_year"] = Vectors.Call { a, b, c, d, e -> DateCalc.fiscalYear(Vectors.date(a), b.toInt()) }
        f["dates.calc.fiscal_year_start"] = Vectors.Call { a, b, c, d, e -> DateCalc.fiscalYearStart(a.toInt(), b.toInt()) }
        f["dates.calc.fiscal_year_end"] = Vectors.Call { a, b, c, d, e -> DateCalc.fiscalYearEnd(a.toInt(), b.toInt()) }
        f["dates.calc.fiscal_quarter"] = Vectors.Call { a, b, c, d, e -> DateCalc.fiscalQuarter(Vectors.date(a), b.toInt()) }
        f["dates.calc.quarter_start"] = Vectors.Call { a, b, c, d, e -> DateCalc.quarterStart(Vectors.date(a), b.toInt()) }
        f["dates.calc.quarter_end"] = Vectors.Call { a, b, c, d, e -> DateCalc.quarterEnd(Vectors.date(a), b.toInt()) }
        f["dates.calc.fiscal_half"] = Vectors.Call { a, b, c, d, e -> DateCalc.fiscalHalf(Vectors.date(a), b.toInt()) }
        f["dates.calc.overlaps"] = Vectors.Call { a, b, c, d, e -> DateCalc.overlaps(Vectors.date(a), Vectors.date(b), Vectors.date(c), Vectors.date(d)) }
        f["dates.calc.overlap_days"] = Vectors.Call { a, b, c, d, e -> DateCalc.overlapDays(Vectors.date(a), Vectors.date(b), Vectors.date(c), Vectors.date(d)) }
        f["dates.calc.list_days"] = Vectors.Call { a, b, c, d, e -> DateCalc.listDays(Vectors.date(a), Vectors.date(b), c.toInt()) }
        f["dates.calc.is_valid_date"] = Vectors.Call { a, b, c, d, e -> DateCalc.isValidDate(a) }
        f["dates.wareki.era_of"] = Vectors.Call { a, b, c, d, e -> DateCalc.eraOf(Vectors.date(a)) }
        f["dates.wareki.era_year"] = Vectors.Call { a, b, c, d, e -> DateCalc.eraYear(Vectors.date(a)) }
        f["dates.wareki.eras"] = Vectors.Call { a, b, c, d, e -> DateCalc.eras() }
        f["dates.wareki.to_seireki"] = Vectors.Call { a, b, c, d, e -> DateCalc.toSeireki(a, b.toInt()) }
        f["dates.wareki.year_from_code"] = Vectors.Call { a, b, c, d, e -> DateCalc.yearFromCode(a, b.toInt()) }
        f["dates.wareki.from_code"] = Vectors.Call { a, b, c, d, e -> DateCalc.fromCode(a, b.toInt()) }
        f["dates.wareki.to_code"] = Vectors.Call { a, b, c, d, e -> DateCalc.toCode(Vectors.date(a), b.toInt()) }
        f["dates.wareki.code_to_ymd"] = Vectors.Call { a, b, c, d, e -> DateCalc.codeToYmd(a, b.toInt()) }
        f["dates.wareki.ymd_to_code"] = Vectors.Call { a, b, c, d, e -> DateCalc.ymdToCode(a, b.toInt()) }
        f["dates.wareki.format_with_rule"] = Vectors.Call { a, b, c, d, e -> DateCalc.formatWithRule(Vectors.date(a), b.toInt(), c.toInt()) }
        f["dates.calc.eto_of_year"] = Vectors.Call { a, b, c, d, e -> DateCalc.etoOfYear(a.toInt()) }
        f["dates.calc.eto_of_day"] = Vectors.Call { a, b, c, d, e -> DateCalc.etoOfDay(Vectors.date(a)) }
        f["dates.ages.school_grade"] = Vectors.Call { a, b, c, d, e -> DateCalc.schoolGrade(Vectors.date(a), Vectors.date(b)) }
        return f
    }

    @Test
    fun 全関数の正解表() {
        val f = fns()
        assertEquals(53, f.size)
        val n = Vectors.checkExt(
            f, "dates_ext_calc_weekday.tsv", "dates_ext_calc_add.tsv", "dates_ext_calc_diff.tsv",
            "dates_ext_calc_month.tsv", "dates_ext_calc_week.tsv", "dates_ext_calc_fiscal.tsv",
            "dates_ext_calc_period.tsv", "dates_ext_calc_era.tsv",
        )
        assertTrue(n > 3000, "照合した行数: $n")
        println("dates_calc: 53 関数・$n 行を照合")
    }

    @Test
    fun 日付型で受け渡す() {
        assertEquals(LocalDate.of(2026, 2, 28), DateCalc.addMonths(LocalDate.of(2026, 1, 31), 1))
        assertEquals(LocalDate.of(2026, 3, 3), DateCalc.addMonths(LocalDate.of(2026, 1, 31), 1, DateCalc.END_OVERFLOW))
        assertEquals(listOf(1, 1, 1), DateCalc.diffYmd(LocalDate.of(2026, 1, 31), LocalDate.of(2027, 3, 1)))
        assertEquals("令和", DateCalc.eraOf(LocalDate.of(2026, 12, 10)))
    }

    @Test
    fun 範囲とエラーの種類() {
        var e = assertThrows(HikariKitDateException::class.java) { DateCalc.addDays(LocalDate.of(9999, 12, 31), 1) }
        assertEquals(HikariKitDateException.Kind.RANGE, e.kind)
        e = assertThrows(HikariKitDateException::class.java) { DateCalc.nthWeekday(2026, 2, 5, 1) }
        assertEquals(HikariKitDateException.Kind.INVALID, e.kind)
        e = assertThrows(HikariKitDateException::class.java) { DateCalc.eraOf(LocalDate.of(1872, 12, 31)) }
        assertEquals(HikariKitDateException.Kind.RANGE, e.kind)
        // 0001〜9999 年の外の LocalDate は RANGE
        e = assertThrows(HikariKitDateException::class.java) { DateCalc.isWeekend(LocalDate.of(10000, 1, 1)) }
        assertEquals(HikariKitDateException.Kind.RANGE, e.kind)
    }

    @Test
    fun 一覧は3700個まで() {
        assertEquals(3653, DateCalc.listDays(LocalDate.of(2026, 1, 1), LocalDate.of(2036, 1, 1), 127).size)
        assertThrows(HikariKitDateException::class.java) { DateCalc.listDays(LocalDate.of(2000, 1, 1), LocalDate.of(2020, 1, 1), 127) }
    }
}
