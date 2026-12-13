import assert from 'node:assert/strict';
import { test } from 'node:test';
import { HierCode } from 'hikarikit/hiercode';
import { HikariKitError } from 'hikarikit/bizcore';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['hiercode_basic.tsv', 'hiercode_convert.tsv'];

// ts/runner/m_hiercode.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
  'hiercode.code.validate': ['string string', 'bool', (a, b) => HierCode.validate(a, b)],
  'hiercode.code.level': ['string string', 'int', (a, b) => HierCode.level(a, b)],
  'hiercode.code.segments': ['string string', 'list:string', (a, b) => HierCode.segments(a, b)],
  'hiercode.code.join': ['list:string string', 'string', (a, b) => HierCode.join(a, b)],
  'hiercode.code.parent': ['string string', 'string', (a, b) => HierCode.parent(a, b)],
  'hiercode.code.ancestors': ['string string', 'list:string', (a, b) => HierCode.ancestors(a, b)],
  'hiercode.code.is_ancestor': ['string string string', 'bool', (a, b, c) => HierCode.isAncestor(a, b, c)],
  'hiercode.code.sort': ['list:string string', 'list:string', (a, b) => HierCode.sort(a, b)],
  'hiercode.code.to_table': ['list:string string', 'table', (a, b) => HierCode.toTable(a, b)],
  'hiercode.code.from_table': ['table string', 'table', (a, b) => HierCode.fromTable(a, b)],
  'hiercode.code.next_sibling': ['list:string string string enum', 'string', (a, b, c, d) => HierCode.nextSibling(a, b, c, d)],
};

test('hiercode: 全関数の正解表' , () => {
  assert.equal(Object.keys(FNS).length, 11);
  const r = checkWire(TABLES, FNS);
  assert.deepEqual(r.list.slice(0, 10), []);
  assert.ok(r.count > 100);
});

const SPEC = 'widths=2,2,3;sep=-';

test('hiercode: 分解と結合', () => {
  assert.deepEqual(HierCode.segments('01-02-003', SPEC), ['01', '02', '003']);
  assert.equal(HierCode.join(['01', '02', '003'], SPEC), '01-02-003');
  assert.equal(HierCode.parent('01-02-003', SPEC), '01-02');
  assert.equal(HierCode.parent('01', SPEC), null);
});

test('hiercode: 次の枝番', () => {
  assert.equal(HierCode.nextSibling(['01', '01-01', '01-02'], '01', SPEC, 0), '01-03');
});

test('hiercode: 定義の誤りは場所つき', () => {
  assert.throws(() => HierCode.level('01', 'widths=2,2;pad=2'), (e) => e instanceof HikariKitError && e.code === '!INVALID@pad');
});
