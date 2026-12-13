import assert from 'node:assert/strict';
import { test } from 'node:test';
import { CompanyCalendar as K, HikariKitCalendarError, HolidayList as H } from 'hikarikit/dates_calendar';
import { checkFunctions, dateArg as D } from './vectors.js';
import type { VectorFn } from './vectors.js';

const TABLES = ['dates_ext_calendar_def.tsv', 'dates_ext_calendar_move.tsv', 'dates_ext_calendar_count.tsv',
  'dates_ext_holidays.tsv', 'dates_ext_hours.tsv'];

const FNS: Record<string, VectorFn> = {
  'dates.calendar.normalize': (a) => K.normalize(a),
  'dates.calendar.is_business_day': (a, b) => K.isBusinessDay(D(a), b),
  'dates.calendar.closed_reason': (a, b) => K.closedReason(D(a), b),
  'dates.calendar.next_business_day': (a, b) => K.nextBusinessDay(D(a), b),
  'dates.calendar.prev_business_day': (a, b) => K.prevBusinessDay(D(a), b),
  'dates.calendar.add_business_days': (a, b, c) => K.addBusinessDays(D(a), Number(b), c),
  'dates.calendar.adjust': (a, b, c) => K.adjust(D(a), Number(b), c),
  'dates.calendar.count_business_days': (a, b, c) => K.countBusinessDays(D(a), D(b), c),
  'dates.calendar.list_business_days': (a, b, c) => K.listBusinessDays(D(a), D(b), c),
  'dates.calendar.list_closed_days': (a, b, c) => K.listClosedDays(D(a), D(b), c),
  'dates.calendar.business_days_in_month': (a, b, c) => K.businessDaysInMonth(Number(a), Number(b), c),
  'dates.calendar.nth_business_day': (a, b, c, d) => K.nthBusinessDay(Number(a), Number(b), Number(c), d),
  'dates.calendar.last_business_day': (a, b, c) => K.lastBusinessDay(Number(a), Number(b), c),
  'dates.calendar.add_business_minutes': (a, b, c, d) => K.addBusinessMinutes(a, Number(b), c, d),
  'dates.calendar.business_minutes_between': (a, b, c, d) => K.businessMinutesBetween(a, b, c, d),
  'dates.holidays.list_year': (a) => H.listYear(Number(a)),
  'dates.holidays.list_range': (a, b) => H.listRange(D(a), D(b)),
  'dates.holidays.next_holiday': (a) => [H.nextHoliday(D(a))],
};

test('全関数の正解表（dates_calendar）', () => {
  assert.equal(Object.keys(FNS).length, 18);
  const r = checkFunctions(TABLES, FNS);
  assert.deepEqual(r.list.slice(0, 10), [], r.list.length + ' 件の不一致');
  assert.ok(r.count > 1500);
});

test('定義の誤りは場所つき', () => {
  assert.throws(() => K.normalize('base=std;yearly=12-29..01-03,13-01'),
    (e: unknown) => e instanceof HikariKitCalendarError && e.kind === 'INVALID' && e.where === 'yearly:2');
  assert.throws(() => K.normalize('foo=1'), (e: unknown) => e instanceof HikariKitCalendarError && e.where === 'foo');
});

test('日付の渡し方と戻り値', () => {
  assert.equal(K.addBusinessDays('2026-12-25', 3, 'base=std'), '2026-12-30');
  assert.equal(K.closedReason('2026-12-10', 'base=std'), null);
  assert.equal(K.closedReason('2026-12-12', 'base=std'), '土曜');
  assert.deepEqual(H.nextHoliday('2026-12-09'), ['2027-01-01', '元日']);
});
