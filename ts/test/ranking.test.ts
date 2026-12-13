import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Rank, Abc } from 'hikarikit/ranking';
import { HikariKitError } from 'hikarikit/bizcore';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['ranking_abc.tsv', 'ranking_rank.tsv'];

// ts/runner/m_ranking.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
  'ranking.rank.rank': ['list:string enum enum', 'list:string', (a, b, c) => Rank.rank(a, b, c)],
  'ranking.rank.rank_table': ['table enum enum', 'table', (a, b, c) => Rank.rankTable(a, b, c)],
  'ranking.rank.top_n': ['table int enum bool', 'table', (a, b, c, d) => Rank.topN(a, b, c, d)],
  'ranking.rank.percent_rank': ['list:string string int enum', 'string', (a, b, c, d) => Rank.percentRank(a, b, c, d)],
  'ranking.rank.deviation_score': ['list:string int enum', 'list:string', (a, b, c) => Rank.deviationScore(a, b, c)],
  'ranking.abc.classify': ['table string', 'table', (a, b) => Abc.classify(a, b)],
  'ranking.abc.summary': ['table int enum', 'table', (a, b, c) => Abc.summary(a, b, c)],
  'ranking.abc.pareto_count': ['list:string string', 'int', (a, b) => Abc.paretoCount(a, b)],
};

test('ranking: 全関数の正解表' , () => {
  assert.equal(Object.keys(FNS).length, 8);
  const r = checkWire(TABLES, FNS);
  assert.deepEqual(r.list.slice(0, 10), []);
  assert.ok(r.count > 100);
});

test('ranking: 順位', () => {
  assert.deepEqual(Rank.rank(['5', '20', '20', '50'], 1, 0), ['1', '2', '2', '4']);
  assert.deepEqual(Rank.rank(['50', '20', '20', '5'], 0, 2), ['1.0', '2.5', '2.5', '4.0']);
});

test('ranking: abc分析', () => {
  const r = Abc.classify([['a', '500'], ['b', '300'], ['c', '100'], ['d', '60'], ['e', '40']], 'a=70;b=90');
  assert.deepEqual(r.map((x) => x[5]), ['A', 'B', 'B', 'C', 'C']);
  assert.throws(() => Abc.classify([['a', '1']], 'a=70'), (e) => e instanceof HikariKitError && e.code === '!INVALID@b');
});
