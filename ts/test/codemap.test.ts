import assert from 'node:assert/strict';
import { test } from 'node:test';
import { CodeMap } from 'hikarikit/codemap';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['codemap_apply.tsv', 'codemap_check.tsv'];

// ts/runner/m_codemap.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
    'codemap.map.apply': ['string table string', 'string', (a, b, c) => CodeMap.apply(a, b, c)],
    'codemap.map.apply_all': ['list:string table string', 'list:string', (a, b, c) => CodeMap.applyAll(a, b, c)],
    'codemap.map.apply_column': ['table int table string', 'table', (a, b, c, d) => CodeMap.applyColumn(a, b, c, d)],
    'codemap.map.check': ['table string', 'table', (a, b) => CodeMap.check(a, b)],
    'codemap.map.compose': ['table table string', 'table', (a, b, c) => CodeMap.compose(a, b, c)],
    'codemap.map.find_cycles': ['table string', 'table', (a, b) => CodeMap.findCycles(a, b)],
    'codemap.map.invert': ['table string', 'table', (a, b) => CodeMap.invert(a, b)],
    'codemap.map.many_to_one': ['table string', 'table', (a, b) => CodeMap.manyToOne(a, b)],
    'codemap.map.normalize_key': ['string int', 'string', (a, b) => CodeMap.normalizeKey(a, b)],
    'codemap.map.one_to_many': ['table string', 'table', (a, b) => CodeMap.oneToMany(a, b)],
    'codemap.map.unmapped': ['list:string table string', 'list:string', (a, b, c) => CodeMap.unmapped(a, b, c)],
    'codemap.map.unused': ['list:string table string', 'list:string', (a, b, c) => CodeMap.unused(a, b, c)],
};

test('codemap: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 12);
  const { count, list } = checkWire(TABLES, FNS);
  assert.equal(list.slice(0, 10).join('\n'), '');
  assert.ok(count > 700);
});
