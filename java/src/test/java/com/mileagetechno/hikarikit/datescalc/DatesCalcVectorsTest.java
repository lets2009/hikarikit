package com.mileagetechno.hikarikit.datescalc;

import static com.mileagetechno.hikarikit.ExtVectors.check;
import static com.mileagetechno.hikarikit.ExtVectors.date;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.mileagetechno.hikarikit.ExtVectors.Call;
import com.mileagetechno.hikarikit.date.HikariKitDateException;
import java.time.LocalDate;
import java.util.Arrays;
import java.util.HashMap;
import java.util.Map;
import org.junit.jupiter.api.Test;

/** 日付の計算モジュールのテスト（全言語共通の正解表 dates_ext_calc_*.tsv を、全関数・全件で照合）。 */
class DatesCalcVectorsTest {
    private static int i(String s) {
        return Integer.parseInt(s);
    }

    private static Map<String, Call> fns() {
        Map<String, Call> f = new HashMap<>();
        f.put("dates.calc.weekday", (a, b, c, d, e) -> DateCalc.weekday(date(a), i(b)));
        f.put("dates.calc.weekday_name", (a, b, c, d, e) -> DateCalc.weekdayName(date(a), i(b)));
        f.put("dates.calc.is_weekend", (a, b, c, d, e) -> DateCalc.isWeekend(date(a)));
        f.put("dates.calc.next_weekday", (a, b, c, d, e) -> DateCalc.nextWeekday(date(a), i(b), c.equals("true")));
        f.put("dates.calc.prev_weekday", (a, b, c, d, e) -> DateCalc.prevWeekday(date(a), i(b), c.equals("true")));
        f.put("dates.calc.nth_weekday", (a, b, c, d, e) -> DateCalc.nthWeekday(i(a), i(b), i(c), i(d)));
        f.put("dates.calc.add_days", (a, b, c, d, e) -> DateCalc.addDays(date(a), i(b)));
        f.put("dates.calc.add_weeks", (a, b, c, d, e) -> DateCalc.addWeeks(date(a), i(b)));
        f.put("dates.calc.add_months", (a, b, c, d, e) -> DateCalc.addMonths(date(a), i(b), i(c)));
        f.put("dates.calc.add_years", (a, b, c, d, e) -> DateCalc.addYears(date(a), i(b), i(c)));
        f.put("dates.calc.add_ymd", (a, b, c, d, e) -> DateCalc.addYmd(date(a), i(b), i(c), i(d), i(e)));
        f.put("dates.calc.diff_days", (a, b, c, d, e) -> DateCalc.diffDays(date(a), date(b)));
        f.put("dates.calc.diff_weeks", (a, b, c, d, e) -> DateCalc.diffWeeks(date(a), date(b)));
        f.put("dates.calc.diff_months", (a, b, c, d, e) -> DateCalc.diffMonths(date(a), date(b)));
        f.put("dates.calc.diff_years", (a, b, c, d, e) -> DateCalc.diffYears(date(a), date(b)));
        f.put("dates.calc.diff_ymd", (a, b, c, d, e) -> DateCalc.diffYmd(date(a), date(b)));
        f.put("dates.calc.first_of_month", (a, b, c, d, e) -> DateCalc.firstOfMonth(date(a)));
        f.put("dates.calc.end_of_month", (a, b, c, d, e) -> DateCalc.endOfMonth(date(a)));
        f.put("dates.calc.days_in_month", (a, b, c, d, e) -> DateCalc.daysInMonth(i(a), i(b)));
        f.put("dates.calc.is_leap_year", (a, b, c, d, e) -> DateCalc.isLeapYear(i(a)));
        f.put("dates.calc.day_of_year", (a, b, c, d, e) -> DateCalc.dayOfYear(date(a)));
        f.put("dates.calc.add_year_month", (a, b, c, d, e) -> DateCalc.addYearMonth(a, i(b)));
        f.put("dates.calc.diff_year_month", (a, b, c, d, e) -> DateCalc.diffYearMonth(a, b));
        f.put("dates.calc.list_year_months", (a, b, c, d, e) -> DateCalc.listYearMonths(a, b));
        f.put("dates.calc.week_start", (a, b, c, d, e) -> DateCalc.weekStart(date(a), i(b)));
        f.put("dates.calc.week_end", (a, b, c, d, e) -> DateCalc.weekEnd(date(a), i(b)));
        f.put("dates.calc.iso_week", (a, b, c, d, e) -> DateCalc.isoWeek(date(a)));
        f.put("dates.calc.iso_week_year", (a, b, c, d, e) -> DateCalc.isoWeekYear(date(a)));
        f.put("dates.calc.week_of_month", (a, b, c, d, e) -> DateCalc.weekOfMonth(date(a), i(b)));
        f.put("dates.calc.fiscal_year", (a, b, c, d, e) -> DateCalc.fiscalYear(date(a), i(b)));
        f.put("dates.calc.fiscal_year_start", (a, b, c, d, e) -> DateCalc.fiscalYearStart(i(a), i(b)));
        f.put("dates.calc.fiscal_year_end", (a, b, c, d, e) -> DateCalc.fiscalYearEnd(i(a), i(b)));
        f.put("dates.calc.fiscal_quarter", (a, b, c, d, e) -> DateCalc.fiscalQuarter(date(a), i(b)));
        f.put("dates.calc.quarter_start", (a, b, c, d, e) -> DateCalc.quarterStart(date(a), i(b)));
        f.put("dates.calc.quarter_end", (a, b, c, d, e) -> DateCalc.quarterEnd(date(a), i(b)));
        f.put("dates.calc.fiscal_half", (a, b, c, d, e) -> DateCalc.fiscalHalf(date(a), i(b)));
        f.put("dates.calc.overlaps", (a, b, c, d, e) -> DateCalc.overlaps(date(a), date(b), date(c), date(d)));
        f.put("dates.calc.overlap_days", (a, b, c, d, e) -> DateCalc.overlapDays(date(a), date(b), date(c), date(d)));
        f.put("dates.calc.list_days", (a, b, c, d, e) -> DateCalc.listDays(date(a), date(b), i(c)));
        f.put("dates.calc.is_valid_date", (a, b, c, d, e) -> DateCalc.isValidDate(a));
        f.put("dates.wareki.era_of", (a, b, c, d, e) -> DateCalc.eraOf(date(a)));
        f.put("dates.wareki.era_year", (a, b, c, d, e) -> DateCalc.eraYear(date(a)));
        f.put("dates.wareki.eras", (a, b, c, d, e) -> DateCalc.eras());
        f.put("dates.wareki.to_seireki", (a, b, c, d, e) -> DateCalc.toSeireki(a, i(b)));
        f.put("dates.wareki.year_from_code", (a, b, c, d, e) -> DateCalc.yearFromCode(a, i(b)));
        f.put("dates.wareki.from_code", (a, b, c, d, e) -> DateCalc.fromCode(a, i(b)));
        f.put("dates.wareki.to_code", (a, b, c, d, e) -> DateCalc.toCode(date(a), i(b)));
        f.put("dates.wareki.code_to_ymd", (a, b, c, d, e) -> DateCalc.codeToYmd(a, i(b)));
        f.put("dates.wareki.ymd_to_code", (a, b, c, d, e) -> DateCalc.ymdToCode(a, i(b)));
        f.put("dates.wareki.format_with_rule", (a, b, c, d, e) -> DateCalc.formatWithRule(date(a), i(b), i(c)));
        f.put("dates.calc.eto_of_year", (a, b, c, d, e) -> DateCalc.etoOfYear(i(a)));
        f.put("dates.calc.eto_of_day", (a, b, c, d, e) -> DateCalc.etoOfDay(date(a)));
        f.put("dates.ages.school_grade", (a, b, c, d, e) -> DateCalc.schoolGrade(date(a), date(b)));
        return f;
    }

    @Test
    void 全関数の正解表() throws Exception {
        Map<String, Call> f = fns();
        assertEquals(53, f.size());
        int n = check(f, "dates_ext_calc_weekday.tsv", "dates_ext_calc_add.tsv", "dates_ext_calc_diff.tsv",
                "dates_ext_calc_month.tsv", "dates_ext_calc_week.tsv", "dates_ext_calc_fiscal.tsv",
                "dates_ext_calc_period.tsv", "dates_ext_calc_era.tsv");
        assertTrue(n > 3000, "照合した行数: " + n);
        System.out.println("dates_calc: 53 関数・" + n + " 行を照合");
    }

    @Test
    void 日付型で受け渡す() {
        assertEquals(LocalDate.of(2026, 2, 28), DateCalc.addMonths(LocalDate.of(2026, 1, 31), 1));
        assertEquals(LocalDate.of(2026, 3, 3), DateCalc.addMonths(LocalDate.of(2026, 1, 31), 1, DateCalc.END_OVERFLOW));
        assertEquals(Arrays.asList(1, 1, 1), DateCalc.diffYmd(LocalDate.of(2026, 1, 31), LocalDate.of(2027, 3, 1)));
        assertEquals("令和", DateCalc.eraOf(LocalDate.of(2026, 12, 10)));
    }

    @Test
    void 範囲とエラーの種類() {
        HikariKitDateException e = assertThrows(HikariKitDateException.class,
                () -> DateCalc.addDays(LocalDate.of(9999, 12, 31), 1));
        assertEquals(HikariKitDateException.Kind.RANGE, e.getKind());
        e = assertThrows(HikariKitDateException.class, () -> DateCalc.nthWeekday(2026, 2, 5, 1));
        assertEquals(HikariKitDateException.Kind.INVALID, e.getKind());
        e = assertThrows(HikariKitDateException.class, () -> DateCalc.eraOf(LocalDate.of(1872, 12, 31)));
        assertEquals(HikariKitDateException.Kind.RANGE, e.getKind());
        // 0001〜9999 年の外の LocalDate は RANGE
        e = assertThrows(HikariKitDateException.class, () -> DateCalc.isWeekend(LocalDate.of(10000, 1, 1)));
        assertEquals(HikariKitDateException.Kind.RANGE, e.getKind());
    }

    @Test
    void 一覧は3700個まで() {
        assertEquals(3653, DateCalc.listDays(LocalDate.of(2026, 1, 1), LocalDate.of(2036, 1, 1), 127).size());
        assertThrows(HikariKitDateException.class,
                () -> DateCalc.listDays(LocalDate.of(2000, 1, 1), LocalDate.of(2020, 1, 1), 127));
    }
}
