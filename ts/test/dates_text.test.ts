import assert from 'node:assert/strict';
import { test } from 'node:test';
import { HikariKitDateError } from 'hikarikit/dates';
import { DateText as T } from 'hikarikit/dates_text';
import { checkFunctions, dateArg as D } from './vectors.js';
import type { VectorFn } from './vectors.js';

const TABLES = ['dates_ext_text_parse.tsv', 'dates_ext_text_format.tsv'];

const FNS: Record<string, VectorFn> = {
  'dates.text.parse_date': (a) => T.parseDate(a),
  'dates.text.format_date': (a, b) => T.formatDate(D(a), b),
  'dates.text.format_range': (a, b, c) => T.formatRange(D(a), D(b), Number(c)),
  'dates.text.parse_year_month': (a) => T.parseYearMonth(a),
  'dates.text.format_year_month': (a, b) => T.formatYearMonth(a, Number(b)),
};

test('全関数の正解表（dates_text）', () => {
  assert.equal(Object.keys(FNS).length, 5);
  const r = checkFunctions(TABLES, FNS);
  assert.deepEqual(r.list.slice(0, 10), [], r.list.length + ' 件の不一致');
  assert.ok(r.count > 800);
});

test('読み取り', () => {
  assert.equal(T.parseDate('令和8年1月5日（月）'), '2026-01-05');
  assert.equal(T.parseDate('令和元年5月1日'), '2019-05-01');
});

test('誤りの種類', () => {
  const cases: Array<[string, string]> = [['1/5', 'PARSE'], ['2026/2/30', 'INVALID'], ['2026年1月5日(火)', 'INVALID'],
    ['平成32年1月1日', 'INVALID']];
  for (const [text, kind] of cases) {
    assert.throws(() => T.parseDate(text), (e: unknown) => e instanceof HikariKitDateError && e.kind === kind, text);
  }
});

test('書式', () => {
  assert.equal(T.formatDate('2026-12-10', 'ggge年m月d日(aaa)'), '令和8年12月10日(木)');
  assert.equal(T.formatRange('2026-04-01', '2026-04-30', T.RANGE_SEIREKI_SHORT), '2026年4月1日〜30日');
});
