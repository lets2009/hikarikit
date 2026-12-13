import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Nayose, HikariKitNayoseError } from 'hikarikit/nayose';
import { Mismatches, readVectors } from './vectors.js';

/** 成功なら結果、HikariKitNayoseError なら "!INVALID" */
function run(f: () => string): string {
  try {
    return f();
  } catch (e) {
    if (e instanceof HikariKitNayoseError) {
      return '!INVALID';
    }
    throw e;
  }
}

test('定数', () => {
  assert.equal(Nayose.STANDARD, 63);
  assert.equal(Nayose.LOOSE, 255);
  assert.equal(Nayose.WIDTH | Nayose.COMPAT | Nayose.KANJI | Nayose.SPACE | Nayose.CASE | Nayose.HYPHEN, Nayose.STANDARD);
  assert.equal(Nayose.STANDARD | Nayose.SYMBOL | Nayose.KANA_LOOSE, Nayose.LOOSE);
});

test('テキストのそろえ', () => {
  const ng = new Mismatches();
  for (const file of ['nayose_text.tsv', 'nayose_text_table.tsv']) {
    for (const r of readVectors(file)) {
      ng.check(r[2]!, run(() => Nayose.normalizeText(r[0]!, Number(r[1]))), file + ' [' + r[0] + '] flags=' + r[1]);
    }
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('標準の漢字', () => {
  const ng = new Mismatches();
  for (const r of readVectors('nayose_kanji.tsv')) {
    ng.check(r[1]!, Nayose.standardKanji(r[0]!), 'kanji [' + r[0] + ']');
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('会社名', () => {
  const ng = new Mismatches();
  for (const r of readVectors('nayose_company.tsv')) {
    ng.check(r[3]!, run(() => Nayose.normalizeCompany(r[0]!, Number(r[1]), Number(r[2]))), 'company [' + r[0] + '] flags=' + r[1] + ' mode=' + r[2]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('法人格の分解', () => {
  const ng = new Mismatches();
  for (const r of readVectors('nayose_company_parts.tsv')) {
    const p = Nayose.companyParts(r[0]!);
    ng.check(r[1] + '\t' + r[2] + '\t' + r[3], p.type + '\t' + p.position + '\t' + p.body, 'parts [' + r[0] + ']');
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('氏名', () => {
  const ng = new Mismatches();
  for (const r of readVectors('nayose_person.tsv')) {
    ng.check(r[2]!, run(() => Nayose.normalizePerson(r[0]!, Number(r[1]))), 'person [' + r[0] + '] flags=' + r[1]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('読みのカナ', () => {
  const ng = new Mismatches();
  for (const r of readVectors('nayose_kana.tsv')) {
    ng.check(r[2]!, run(() => Nayose.normalizeKana(r[0]!, Number(r[1]))), 'kana [' + r[0] + '] flags=' + r[1]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('住所', () => {
  const ng = new Mismatches();
  for (const r of readVectors('nayose_address.tsv')) {
    ng.check(r[2]!, run(() => Nayose.normalizeAddress(r[0]!, Number(r[1]))), 'address [' + r[0] + '] flags=' + r[1]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('範囲外はエラー', () => {
  assert.throws(() => Nayose.normalizeText('a', -1), (e: unknown) => e instanceof HikariKitNayoseError);
  assert.throws(() => Nayose.normalizeText('a', 256), (e: unknown) => e instanceof HikariKitNayoseError);
  assert.throws(() => Nayose.normalizeCompany('a', 0, 3), (e: unknown) => e instanceof HikariKitNayoseError);
  assert.throws(() => Nayose.normalizeCompany('a', 0, -1), (e: unknown) => e instanceof HikariKitNayoseError);
  assert.equal(Nayose.normalizeText('', 255), '');
});

test('タブと改行も空白として取り除く', () => {
  assert.equal(Nayose.normalizeText('山田\t太郎\n花子', Nayose.SPACE), '山田太郎花子');
  assert.equal(Nayose.normalizePerson('\t山田 太郎\r\n', 0), '山田 太郎');
});

test('4 バイトの文字は 1 文字', () => {
  assert.equal(Nayose.standardKanji('𠮷野家'), '吉野家');
  assert.equal(Nayose.normalizeText('𠮷ＡＢ', Nayose.STANDARD), '吉AB');
});
