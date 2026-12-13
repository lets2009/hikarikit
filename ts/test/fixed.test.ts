import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Pad, FixedRecord, Width } from 'hikarikit/fixed';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['fixed_width.tsv', 'fixed_pad.tsv', 'fixed_record.tsv'];

// ts/runner/m_fixed.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
    'fixed.width.byte_length': ['string enum', 'long', (a, b) => Width.byteLength(a, b)],
    'fixed.width.fits': ['string long enum', 'bool', (a, b, c) => Width.fits(a, b, c)],
    'fixed.width.truncate': ['string long enum', 'string', (a, b, c) => Width.truncate(a, b, c)],
    'fixed.pad.ljust': ['string long string enum enum', 'string', (a, b, c, d, e) => Pad.ljust(a, b, c, d, e)],
    'fixed.pad.rjust': ['string long string enum enum', 'string', (a, b, c, d, e) => Pad.rjust(a, b, c, d, e)],
    'fixed.pad.zero_pad': ['long long enum', 'string', (a, b, c) => Pad.zeroPad(a, b, c)],
    'fixed.record.record_length': ['string', 'long', (a) => FixedRecord.recordLength(a)],
    'fixed.record.split': ['string string', 'table', (a, b) => FixedRecord.split(a, b)],
    'fixed.record.split_hex': ['bytes string', 'table', (a, b) => FixedRecord.splitHex(a, b)],
    'fixed.record.join_hex': ['string table', 'bytes', (a, b) => FixedRecord.joinHex(a, b)],
    'fixed.record.join': ['string table', 'string', (a, b) => FixedRecord.join(a, b)],
};

test('fixed: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 11);
  const { count, list } = checkWire(TABLES, FNS);
  assert.equal(list.slice(0, 10).join('\n'), '');
  assert.ok(count > 500);
});
