import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Fixed, Format, Kanji, Parse } from 'hikarikit/numtext';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['numtext_parse.tsv', 'numtext_kanji.tsv', 'numtext_format.tsv'];

// ts/runner/m_numtext.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
    'numtext.parse.amount': ['string enum', 'long', (t, m) => Parse.amount(t, m)],
    'numtext.parse.fixed': ['string int enum', 'long', (t, s, m) => Parse.fixed(t, s, m)],
    'numtext.kanji.parse': ['string', 'long', (t) => Kanji.parse(t)],
    'numtext.kanji.to_positional': ['long', 'string', (n) => Kanji.toPositional(n)],
    'numtext.format.fixed': ['long int bool', 'string', (v, s, c) => Format.fixed(v, s, c)],
    'numtext.format.negative': ['long enum', 'string', (a, s) => Format.negative(a, s)],
    'numtext.format.man_oku': ['long enum', 'string', (a, s) => Format.manOku(a, s)],
    'numtext.format.to_unit': ['long enum int enum', 'long', (a, u, s, m) => Format.toUnit(a, u, s, m)],
    'numtext.format.from_unit': ['long int enum enum', 'long', (v, s, u, m) => Format.fromUnit(v, s, u, m)],
    'numtext.fixed.rescale': ['long int int enum', 'long', (v, f, t, m) => Fixed.rescale(v, f, t, m)],
};

test('numtext: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 10);
  const { count, list } = checkWire(TABLES, FNS);
  assert.equal(list.slice(0, 10).join('\n'), '');
  assert.ok(count > 2000);
});
