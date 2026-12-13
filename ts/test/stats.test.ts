import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Stats } from 'hikarikit/stats';
import { HikariKitError } from 'hikarikit/bizcore';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['stats_basic.tsv', 'stats_dispersion.tsv', 'stats_quantile.tsv'];

// ts/runner/m_stats.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
  'stats.basic.count': ['list:string', 'int', (a) => Stats.count(a)],
  'stats.basic.sum': ['list:string', 'string', (a) => Stats.sum(a)],
  'stats.basic.min': ['list:string', 'string', (a) => Stats.min(a)],
  'stats.basic.max': ['list:string', 'string', (a) => Stats.max(a)],
  'stats.basic.range': ['list:string', 'string', (a) => Stats.range(a)],
  'stats.basic.mean': ['list:string int enum', 'string', (a, b, c) => Stats.mean(a, b, c)],
  'stats.basic.median': ['list:string int enum', 'string', (a, b, c) => Stats.median(a, b, c)],
  'stats.basic.mode': ['list:string enum', 'string', (a, b) => Stats.mode(a, b)],
  'stats.basic.modes': ['list:string', 'list:string', (a) => Stats.modes(a)],
  'stats.basic.quantile': ['list:string string enum int enum', 'string', (a, b, c, d, e) => Stats.quantile(a, b, c, d, e)],
  'stats.basic.iqr': ['list:string enum int enum', 'string', (a, b, c, d) => Stats.iqr(a, b, c, d)],
  'stats.basic.variance': ['list:string enum int enum', 'string', (a, b, c, d) => Stats.variance(a, b, c, d)],
  'stats.basic.stddev': ['list:string enum int enum', 'string', (a, b, c, d) => Stats.stddev(a, b, c, d)],
  'stats.basic.covariance': ['list:string list:string enum int enum', 'string', (a, b, c, d, e) => Stats.covariance(a, b, c, d, e)],
  'stats.basic.weighted_mean': ['list:string list:string int enum', 'string', (a, b, c, d) => Stats.weightedMean(a, b, c, d)],
  'stats.basic.sqrt': ['string int enum', 'string', (a, b, c) => Stats.sqrt(a, b, c)],
  'stats.basic.round': ['string int enum', 'string', (a, b, c) => Stats.round(a, b, c)],
};

test('stats: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 17);
  const r = checkWire(TABLES, FNS);
  assert.deepEqual(r.list.slice(0, 10), []);
  assert.ok(r.count > 100);
});

test('stats: 平均と標準偏差', () => {
  const v = ['2', '4', '4', '4', '5', '5', '7', '9'];
  assert.equal(Stats.mean(v, 2, 1), '5.00');
  assert.equal(Stats.stddev(v, 0, 2, 1), '2.00');
});

test('stats: 途中が 64 ビットを超えても答えが入れば返す', () => {
  const m = '999999999999999';
  const many = (x: string, n: number): string[] => new Array<string>(n).fill(x);
  assert.equal(Stats.sum([...many(m, 9300), ...many('-' + m, 9300), '7']), '7'); // 途中の和は 9.3×10^18
  assert.equal(Stats.variance(['0', '999999.999999999'], 0, 2, 1), '250000000000.00'); // n×Σ は 2×10^30
  assert.throws(() => Stats.sum(many(m, 9300)), (e) => e instanceof HikariKitError && e.code === '!RANGE'); // 答えが入らない
});

test('stats: 値なしは null', () => {
  assert.equal(Stats.min([]), null);
  assert.equal(Stats.mean([], 2, 1), null);
  assert.equal(Stats.mode(['1', '2', '3'], 0), null);
});
