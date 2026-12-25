import assert from 'node:assert/strict';
import { test } from 'node:test';
import { HikariKitDateError } from 'hikarikit/dates';
import { DateCalc as C } from 'hikarikit/dates_calc';
import { checkFunctions, dateArg as D } from './vectors.js';
import type { VectorFn } from './vectors.js';

const TABLES = ['weekday', 'add', 'diff', 'month', 'week', 'fiscal', 'period', 'era'].map((n) => `dates_ext_calc_${n}.tsv`);

const FNS: Record<string, VectorFn> = {
  'dates.calc.weekday': (a, b) => C.weekday(D(a), Number(b)),
  'dates.calc.weekday_name': (a, b) => C.weekdayName(D(a), Number(b)),
  'dates.calc.is_weekend': (a) => C.isWeekend(D(a)),
  'dates.calc.next_weekday': (a, b, c) => C.nextWeekday(D(a), Number(b), c === 'true'),
  'dates.calc.prev_weekday': (a, b, c) => C.prevWeekday(D(a), Number(b), c === 'true'),
  'dates.calc.nth_weekday': (a, b, c, d) => C.nthWeekday(Number(a), Number(b), Number(c), Number(d)),
  'dates.calc.add_days': (a, b) => C.addDays(D(a), Number(b)),
  'dates.calc.add_weeks': (a, b) => C.addWeeks(D(a), Number(b)),
  'dates.calc.add_months': (a, b, c) => C.addMonths(D(a), Number(b), Number(c)),
  'dates.calc.add_years': (a, b, c) => C.addYears(D(a), Number(b), Number(c)),
  'dates.calc.add_ymd': (a, b, c, d, e) => C.addYmd(D(a), Number(b), Number(c), Number(d), Number(e)),
  'dates.calc.diff_days': (a, b) => C.diffDays(D(a), D(b)),
  'dates.calc.diff_weeks': (a, b) => C.diffWeeks(D(a), D(b)),
  'dates.calc.diff_months': (a, b) => C.diffMonths(D(a), D(b)),
  'dates.calc.diff_years': (a, b) => C.diffYears(D(a), D(b)),
  'dates.calc.diff_ymd': (a, b) => C.diffYmd(D(a), D(b)),
  'dates.calc.first_of_month': (a) => C.firstOfMonth(D(a)),
  'dates.calc.end_of_month': (a) => C.endOfMonth(D(a)),
  'dates.calc.days_in_month': (a, b) => C.daysInMonth(Number(a), Number(b)),
  'dates.calc.is_leap_year': (a) => C.isLeapYear(Number(a)),
  'dates.calc.day_of_year': (a) => C.dayOfYear(D(a)),
  'dates.calc.add_year_month': (a, b) => C.addYearMonth(a, Number(b)),
  'dates.calc.diff_year_month': (a, b) => C.diffYearMonth(a, b),
  'dates.calc.list_year_months': (a, b) => C.listYearMonths(a, b),
  'dates.calc.week_start': (a, b) => C.weekStart(D(a), Number(b)),
  'dates.calc.week_end': (a, b) => C.weekEnd(D(a), Number(b)),
  'dates.calc.iso_week': (a) => C.isoWeek(D(a)),
  'dates.calc.iso_week_year': (a) => C.isoWeekYear(D(a)),
  'dates.calc.week_of_month': (a, b) => C.weekOfMonth(D(a), Number(b)),
  'dates.calc.fiscal_year': (a, b) => C.fiscalYear(D(a), Number(b)),
  'dates.calc.fiscal_year_start': (a, b) => C.fiscalYearStart(Number(a), Number(b)),
  'dates.calc.fiscal_year_end': (a, b) => C.fiscalYearEnd(Number(a), Number(b)),
  'dates.calc.fiscal_quarter': (a, b) => C.fiscalQuarter(D(a), Number(b)),
  'dates.calc.quarter_start': (a, b) => C.quarterStart(D(a), Number(b)),
  'dates.calc.quarter_end': (a, b) => C.quarterEnd(D(a), Number(b)),
  'dates.calc.fiscal_half': (a, b) => C.fiscalHalf(D(a), Number(b)),
  'dates.calc.overlaps': (a, b, c, d) => C.overlaps(D(a), D(b), D(c), D(d)),
  'dates.calc.overlap_days': (a, b, c, d) => C.overlapDays(D(a), D(b), D(c), D(d)),
  'dates.calc.list_days': (a, b, c) => C.listDays(D(a), D(b), Number(c)),
  'dates.calc.is_valid_date': (a) => C.isValidDate(a),
  'dates.wareki.era_of': (a) => C.eraOf(D(a)),
  'dates.wareki.era_year': (a) => C.eraYear(D(a)),
  'dates.wareki.eras': () => C.eras(),
  'dates.wareki.to_seireki': (a, b) => C.toSeireki(a, Number(b)),
  'dates.wareki.year_from_code': (a, b) => C.yearFromCode(a, Number(b)),
  'dates.wareki.from_code': (a, b) => C.fromCode(a, Number(b)),
  'dates.wareki.to_code': (a, b) => C.toCode(D(a), Number(b)),
  'dates.wareki.code_to_ymd': (a, b) => C.codeToYmd(a, Number(b)),
  'dates.wareki.ymd_to_code': (a, b) => C.ymdToCode(a, Number(b)),
  'dates.wareki.format_with_rule': (a, b, c) => C.formatWithRule(D(a), Number(b), Number(c)),
  'dates.calc.eto_of_year': (a) => C.etoOfYear(Number(a)),
  'dates.calc.eto_of_day': (a) => C.etoOfDay(D(a)),
  'dates.ages.school_grade': (a, b) => C.schoolGrade(D(a), D(b)),
};

test('全関数の正解表（dates_calc）', () => {
  assert.equal(Object.keys(FNS).length, 53);
  const r = checkFunctions(TABLES, FNS);
  assert.deepEqual(r.list.slice(0, 10), [], r.list.length + ' 件の不一致');
  assert.ok(r.count > 3000);
});

function kindOf(f: () => unknown): string {
  try {
    f();
  } catch (e) {
    if (e instanceof HikariKitDateError) {
      return e.kind;
    }
    throw e;
  }
  return 'OK';
}

test('日付の渡し方と戻り値', () => {
  assert.equal(C.addMonths('2026-01-31', 1), '2026-02-28');
  assert.equal(C.addMonths({ year: 2026, month: 1, day: 31 }, 1, C.END_OVERFLOW), '2026-03-03');
  assert.deepEqual(C.diffYmd('2026-01-31', '2027-03-01'), [1, 1, 1]);
  assert.equal(C.eraOf('2026-12-10'), '令和');
});

test('範囲とエラーの種類', () => {
  assert.equal(kindOf(() => C.addDays('9999-12-31', 1)), 'RANGE');
  assert.equal(kindOf(() => C.nthWeekday(2026, 2, 5, 1)), 'INVALID');
  assert.equal(kindOf(() => C.eraOf('1872-12-31')), 'RANGE');
  assert.equal(kindOf(() => C.addDays('2026-02-30', 1)), 'INVALID');
});

test('一覧は 3700 個まで', () => {
  assert.equal(C.listDays('2026-01-01', '2036-01-01', 127).length, 3653);
  assert.equal(kindOf(() => C.listDays('2000-01-01', '2020-01-01', 127)), 'RANGE');
});
