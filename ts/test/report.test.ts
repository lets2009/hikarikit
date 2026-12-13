import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Break, Page, Format } from 'hikarikit/report';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['report_break.tsv', 'report_format.tsv', 'report_page.tsv'];

// ts/runner/m_report.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
  'report.break.insert_totals': ['table string', 'table', (a, b) => Break.insertTotals(a, b)],
  'report.break.break_levels': ['table string', 'list:int', (a, b) => Break.breakLevels(a, b)],
  'report.break.running_total': ['table string', 'list:string', (a, b) => Break.runningTotal(a, b)],
  'report.page.breaks': ['list:string int string', 'list:int', (a, b, c) => Page.breaks(a, b, c)],
  'report.page.numbers': ['list:string int string', 'list:int', (a, b, c) => Page.numbers(a, b, c)],
  'report.page.carry': ['list:string list:int', 'table', (a, b) => Page.carry(a, b)],
  'report.format.blank_repeats': ['table string', 'table', (a, b) => Format.blankRepeats(a, b)],
  'report.format.display_width': ['string', 'int', (a) => Format.displayWidth(a)],
  'report.format.fit': ['string int enum enum', 'string', (a, b, c, d) => Format.fit(a, b, c, d)],
  'report.format.amount': ['string int enum bool bool', 'string', (a, b, c, d, e) => Format.amount(a, b, c, d, e)],
};

test('report: 全関数の正解表' , () => {
  assert.equal(Object.keys(FNS).length, 10);
  const r = checkWire(TABLES, FNS);
  assert.deepEqual(r.list.slice(0, 10), []);
  assert.ok(r.count > 100);
});

test('report: 小計と合計', () => {
  const rows = [['甲', '1'], ['甲', '2'], ['乙', '3']];
  const r = Break.insertTotals(rows, 'keys=1;sum=2');
  assert.deepEqual(r.map((x) => x[0]), ['D', 'D', 'S1', 'D', 'S1', 'G']);
  assert.equal(r[r.length - 1]![2], '6');
});

test('report: 積み上げの途中が64ビットを超えても出力が入れば返す', () => {
  const m = '999999999999999';
  const rows = [...new Array<string[]>(9300).fill(['a', m]), ...new Array<string[]>(9300).fill(['a', '-' + m])];
  assert.deepEqual(Break.insertTotals(rows, 'sum=2;detail=0'), [['G', '', '0']]);
});

test('report: 表示', () => {
  assert.equal(Format.displayWidth('ｱ日本ABC'), 8);
  assert.equal(Format.amount('-1234', 9, 0, true, false), '   -1,234');
});
