import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Bom, Convert, Cp932, Custom, Ebcdic, Utf16, Utf8 } from 'hikarikit/encoding';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['encoding_utf.tsv', 'encoding_cp932.tsv', 'encoding_ebcdic.tsv', 'encoding_custom.tsv'];

// ts/runner/m_encoding.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
    'encoding.convert.apply_replace_table': ['string string', 'string', (a, b) => Convert.applyReplaceTable(a, b)],
    'encoding.utf8.encode': ['string', 'bytes', (a) => Utf8.encode(a)],
    'encoding.utf8.decode': ['bytes', 'string', (a) => Utf8.decode(a)],
    'encoding.utf8.is_valid': ['bytes', 'bool', (a) => Utf8.isValid(a)],
    'encoding.utf16.encode': ['string enum bool', 'bytes', (a, b, c) => Utf16.encode(a, b, c)],
    'encoding.utf16.decode': ['bytes enum', 'string', (a, b) => Utf16.decode(a, b)],
    'encoding.bom.detect': ['bytes', 'string', (a) => Bom.detect(a)],
    'encoding.bom.strip': ['bytes', 'bytes', (a) => Bom.strip(a)],
    'encoding.cp932.encode': ['string enum string', 'bytes', (a, b, c) => Cp932.encode(a, b, c)],
    'encoding.cp932.find_unconvertible': ['string string', 'long', (a, b) => Cp932.findUnconvertible(a, b)],
    'encoding.cp932.decode': ['bytes enum', 'string', (a, b) => Cp932.decode(a, b)],
    'encoding.ebcdic.encode': ['string enum enum', 'bytes', (a, b, c) => Ebcdic.encode(a, b, c)],
    'encoding.ebcdic.decode': ['bytes enum enum', 'string', (a, b, c) => Ebcdic.decode(a, b, c)],
    'encoding.ebcdic.find_unconvertible': ['string enum', 'long', (a, b) => Ebcdic.findUnconvertible(a, b)],
    'encoding.ebcdic.is_valid': ['bytes enum', 'bool', (a, b) => Ebcdic.isValid(a, b)],
    'encoding.custom.check_table': ['string', 'long', (a) => Custom.checkTable(a)],
    'encoding.custom.encode': ['string string enum', 'bytes', (a, b, c) => Custom.encode(a, b, c)],
    'encoding.custom.decode': ['bytes string enum', 'string', (a, b, c) => Custom.decode(a, b, c)],
};

test('encoding: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 18);
  const { count, list } = checkWire(TABLES, FNS);
  assert.equal(list.slice(0, 10).join('\n'), '');
  assert.ok(count > 500);
});
