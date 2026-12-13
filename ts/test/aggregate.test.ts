import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Period, Age, Histogram, Cross, Group } from 'hikarikit/aggregate';
import { HikariKitError } from 'hikarikit/bizcore';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['aggregate_age.tsv', 'aggregate_cross.tsv', 'aggregate_histogram.tsv', 'aggregate_period.tsv'];

// ts/runner/m_aggregate.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
  'aggregate.period.period_of': ['string enum string', 'string', (a, b, c) => Period.periodOf(a, b, c)],
  'aggregate.period.list_periods': ['string string enum string', 'list:string', (a, b, c, d) => Period.listPeriods(a, b, c, d)],
  'aggregate.period.by_period': ['table enum string', 'table', (a, b, c) => Period.byPeriod(a, b, c)],
  'aggregate.age.age_band': ['int int int', 'string', (a, b, c) => Age.ageBand(a, b, c)],
  'aggregate.age.by_age_band': ['list:string string int int', 'table', (a, b, c, d) => Age.byAgeBand(a, b, c, d)],
  'aggregate.histogram.bins': ['list:string string', 'table', (a, b) => Histogram.bins(a, b)],
  'aggregate.histogram.class_of': ['string string string int', 'list:string', (a, b, c, d) => Histogram.classOf(a, b, c, d)],
  'aggregate.cross.crosstab': ['table string', 'table', (a, b) => Cross.crosstab(a, b)],
  'aggregate.group.group_by': ['table string', 'table', (a, b) => Group.groupBy(a, b)],
};

test('aggregate: 全関数の正解表' , () => {
  assert.equal(Object.keys(FNS).length, 9);
  const r = checkWire(TABLES, FNS);
  assert.deepEqual(r.list.slice(0, 10), []);
  assert.ok(r.count > 100);
});

test('aggregate: 期間の名前', () => {
  assert.equal(Period.periodOf('2026-10-20', 3, 'start=4'), '2026-Q3');
  assert.equal(Period.periodOf('2026-12-20', 7, 'closing=20'), '2026-12');
  assert.equal(Period.periodOf('2026-12-21', 7, 'closing=20'), '2027-01');
  assert.equal(Period.periodOf('2026-12-21', 7, 'closing=20;naming=1'), '2026-12');
});

test('aggregate: 年齢階級と度数分布', () => {
  assert.equal(Age.ageBand(37, 5, 65), '35-39');
  assert.equal(Age.ageBand(70, 5, 65), '65+');
  assert.deepEqual(Histogram.bins(['1', '5', '11', '12', '25'], 'width=10'), [['0', '10', '2'], ['10', '20', '2'], ['20', '30', '1']]);
});

test('aggregate: 月度の指定の誤り', () => {
  assert.throws(() => Period.periodOf('2026-12-20', 7, 'closing=29;naming=1'), (e) => e instanceof HikariKitError && e.code === '!INVALID@naming');
});
