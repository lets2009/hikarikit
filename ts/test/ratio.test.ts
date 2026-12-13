import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Rate, Series } from 'hikarikit/ratio';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['ratio_rate.tsv', 'ratio_series.tsv'];

// ts/runner/m_ratio.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
  'ratio.rate.percent': ['string string enum int enum', 'string', (a, b, c, d, e) => Rate.percent(a, b, c, d, e)],
  'ratio.rate.share': ['list:string int enum', 'list:string', (a, b, c) => Rate.share(a, b, c)],
  'ratio.rate.share_fit': ['list:string int', 'list:string', (a, b) => Rate.shareFit(a, b)],
  'ratio.rate.growth': ['string string int enum', 'string', (a, b, c, d) => Rate.growth(a, b, c, d)],
  'ratio.rate.achievement': ['string string string int enum', 'string', (a, b, c, d, e) => Rate.achievement(a, b, c, d, e)],
  'ratio.rate.contribution': ['list:string list:string enum int enum', 'list:string', (a, b, c, d, e) => Rate.contribution(a, b, c, d, e)],
  'ratio.rate.series_change': ['table int int enum', 'table', (a, b, c, d) => Rate.seriesChange(a, b, c, d)],
  'ratio.series.moving_average': ['list:string int int int enum', 'list:string', (a, b, c, d, e) => Series.movingAverage(a, b, c, d, e)],
  'ratio.series.cumulative': ['list:string', 'list:string', (a) => Series.cumulative(a)],
  'ratio.series.cumulative_share': ['list:string int enum', 'list:string', (a, b, c) => Series.cumulativeShare(a, b, c)],
  'ratio.series.index': ['list:string int int enum', 'list:string', (a, b, c, d) => Series.index(a, b, c, d)],
};

test('ratio: 全関数の正解表' , () => {
  assert.equal(Object.keys(FNS).length, 11);
  const r = checkWire(TABLES, FNS);
  assert.deepEqual(r.list.slice(0, 10), []);
  assert.ok(r.count > 100);
});

test('ratio: 割合と最大剰余法', () => {
  assert.equal(Rate.percent('1', '3', 0, 2, 1), '33.33');
  assert.equal(Rate.percent('1', '0', 0, 2, 1), null);
  assert.deepEqual(Rate.shareFit(['1', '1', '1'], 2), ['33.34', '33.33', '33.33']);
});

test('ratio: 達成率の上限は比べるだけ', () => {
  assert.equal(Rate.achievement('150', '100', '100', 1, 1), '100.0');
  assert.equal(Rate.achievement('999999.999999999', '1000000', '1000000000', 9, 1), '100.000000000');
  assert.equal(Rate.achievement('999999.999999999', '1000000', '999999999999999', 9, 1), '100.000000000');
});

test('ratio: 移動平均', () => {
  assert.deepEqual(Series.movingAverage(['1', '2', '3', '4'], 3, 0, 1, 1), ['', '', '2.0', '3.0']);
});
