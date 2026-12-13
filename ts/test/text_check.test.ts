import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Clean, Kind } from 'hikarikit/text_check';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['text_check_kind.tsv', 'text_check_clean.tsv'];

// ts/runner/m_text_check.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
    'text_check.kind.is_zenkaku_kana': ['string int', 'bool', (a, b) => Kind.isZenkakuKana(a, b)],
    'text_check.kind.is_hankaku_kana': ['string int', 'bool', (a, b) => Kind.isHankakuKana(a, b)],
    'text_check.kind.is_hiragana': ['string int', 'bool', (a, b) => Kind.isHiragana(a, b)],
    'text_check.kind.is_alnum': ['string enum', 'bool', (a, b) => Kind.isAlnum(a, b)],
    'text_check.kind.is_digits': ['string enum', 'bool', (a, b) => Kind.isDigits(a, b)],
    'text_check.kind.find_platform_dependent': ['string', 'long', (a) => Kind.findPlatformDependent(a)],
    'text_check.kind.jis_level': ['string', 'int', (a) => Kind.jisLevel(a)],
    'text_check.kind.is_jis_x0208': ['string int bool', 'bool', (a, b, c) => Kind.isJisX0208(a, b, c)],
    'text_check.kind.find_nonbmp': ['string', 'long', (a) => Kind.findNonbmp(a)],
    'text_check.kind.count_nonbmp': ['string', 'long', (a) => Kind.countNonbmp(a)],
    'text_check.kind.find_control': ['string int', 'long', (a, b) => Kind.findControl(a, b)],
    'text_check.kind.is_postal_code': ['string enum', 'bool', (a, b) => Kind.isPostalCode(a, b)],
    'text_check.kind.format_postal_code': ['string bool', 'string', (a, b) => Kind.formatPostalCode(a, b)],
    'text_check.kind.is_email': ['string bool', 'bool', (a, b) => Kind.isEmail(a, b)],
    'text_check.kind.is_kana_name': ['string enum enum', 'bool', (a, b, c) => Kind.isKanaName(a, b, c)],
    'text_check.clean.trim': ['string enum enum', 'string', (a, b, c) => Clean.trim(a, b, c)],
    'text_check.clean.squeeze_spaces': ['string enum enum', 'string', (a, b, c) => Clean.squeezeSpaces(a, b, c)],
    'text_check.clean.normalize_newline': ['string enum', 'string', (a, b) => Clean.normalizeNewline(a, b)],
    'text_check.clean.has_bom': ['string', 'bool', (a) => Clean.hasBom(a)],
    'text_check.clean.strip_bom': ['string', 'string', (a) => Clean.stripBom(a)],
    'text_check.clean.add_bom': ['string', 'string', (a) => Clean.addBom(a)],
    'text_check.clean.remove_control': ['string int', 'string', (a, b) => Clean.removeControl(a, b)],
};

test('text_check: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 22);
  const { count, list } = checkWire(TABLES, FNS);
  assert.equal(list.slice(0, 10).join('\n'), '');
  assert.ok(count > 500);
});
