import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Diff } from 'hikarikit/delta';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['delta_diff.tsv'];

// ts/runner/m_delta.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
    'delta.diff.added': ['table table string', 'table', (a, b, c) => Diff.added(a, b, c)],
    'delta.diff.changed_columns': ['table table string', 'table', (a, b, c) => Diff.changedColumns(a, b, c)],
    'delta.diff.changed_rows': ['table table string', 'table', (a, b, c) => Diff.changedRows(a, b, c)],
    'delta.diff.deleted': ['table table string', 'table', (a, b, c) => Diff.deleted(a, b, c)],
    'delta.diff.diff': ['table table string', 'table', (a, b, c) => Diff.diff(a, b, c)],
    'delta.diff.is_same': ['table table string', 'bool', (a, b, c) => Diff.isSame(a, b, c)],
    'delta.diff.summary': ['table table string', 'list:int', (a, b, c) => Diff.summary(a, b, c)],
};

test('delta: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 7);
  const { count, list } = checkWire(TABLES, FNS);
  assert.equal(list.slice(0, 10).join('\n'), '');
  assert.ok(count > 300);
});
