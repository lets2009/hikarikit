import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Binary, Packed, Zoned } from 'hikarikit/decimal_format';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['decimal_format_packed.tsv', 'decimal_format_zoned.tsv', 'decimal_format_binary.tsv'];

// ts/runner/m_decimal_format.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
    'decimal_format.packed.encode': ['long int bool enum enum', 'bytes', (v, d, s, p, o) => Packed.encode(v, d, s, p, o)],
    'decimal_format.packed.decode': ['bytes enum bool', 'long', (b, st, s) => Packed.decode(b, st, s)],
    'decimal_format.packed.is_valid': ['bytes enum bool', 'bool', (b, st, s) => Packed.isValid(b, st, s)],
    'decimal_format.zoned.encode': ['long int bool enum enum enum', 'bytes', (v, d, s, st, p, o) => Zoned.encode(v, d, s, st, p, o)],
    'decimal_format.zoned.decode': ['bytes enum bool', 'long', (b, st, s) => Zoned.decode(b, st, s)],
    'decimal_format.zoned.is_valid': ['bytes enum bool', 'bool', (b, st, s) => Zoned.isValid(b, st, s)],
    'decimal_format.binary.size': ['int enum', 'int', (d, t) => Binary.size(d, t)],
    'decimal_format.binary.encode': ['long int bool enum enum enum', 'bytes', (v, d, s, e, t, o) => Binary.encode(v, d, s, e, t, o)],
    'decimal_format.binary.decode': ['bytes int bool enum enum bool', 'long', (b, d, s, e, t, c) => Binary.decode(b, d, s, e, t, c)],
};

test('decimal_format: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 9);
  const { count, list } = checkWire(TABLES, FNS);
  assert.equal(list.slice(0, 10).join('\n'), '');
  assert.ok(count > 2000);
});
