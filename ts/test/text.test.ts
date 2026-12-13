import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Cp932, Kana, HikariKitTextError, Zengin } from 'hikarikit/text';
import { Mismatches, hex, readVectors } from './vectors.js';

/** 成功なら結果、HikariKitTextError なら "!INVALID@位置" */
function run(f: () => string): string {
  try {
    return f();
  } catch (e) {
    if (e instanceof HikariKitTextError) {
      return '!INVALID@' + e.index;
    }
    throw e;
  }
}

test('全角から半角', () => {
  const ng = new Mismatches();
  for (const r of readVectors('text_hankaku.tsv')) {
    ng.check(r[2]!, Kana.toHankaku(r[0]!, Number(r[1])), 'hankaku [' + r[0] + '] flags=' + r[1]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('半角から全角', () => {
  const ng = new Mismatches();
  for (const r of readVectors('text_zenkaku.tsv')) {
    ng.check(r[2]!, Kana.toZenkaku(r[0]!, Number(r[1])), 'zenkaku [' + r[0] + '] flags=' + r[1]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('ひらがなとカタカナ', () => {
  const ng = new Mismatches();
  for (const r of readVectors('text_kana.tsv')) {
    ng.check(r[1]!, Kana.hiraganaToKatakana(r[0]!), 'hira→kata [' + r[0] + ']');
    ng.check(r[2]!, Kana.katakanaToHiragana(r[0]!), 'kata→hira [' + r[0] + ']');
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('全銀カナ', () => {
  const ng = new Mismatches();
  for (const r of readVectors('text_zengin.tsv')) {
    const ext = r[1] === '1';
    ng.check(r[2]!, run(() => Zengin.toZengin(r[0]!, ext)), 'zengin [' + r[0] + '] ext=' + r[1]);
    ng.check(r[3]!, run(() => hex(Zengin.toZenginBytes(r[0]!, ext))), 'zenginBytes [' + r[0] + ']');
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('口座名義の略語', () => {
  const ng = new Mismatches();
  for (const r of readVectors('text_zengin_name.tsv')) {
    const ext = r[1] === '1';
    ng.check(r[2]!, run(() => Zengin.accountName(r[0]!, ext)), 'accountName [' + r[0] + '] ext=' + r[1]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('CP932', () => {
  const ng = new Mismatches();
  for (const r of readVectors('text_cp932.tsv')) {
    ng.check(r[1]!, String(Cp932.findNonCp932(r[0]!)), 'find [' + r[0] + ']');
    ng.check(r[2]!, Cp932.toCp932Safe(r[0]!), 'safe [' + r[0] + ']');
    ng.check(r[3]!, String(Cp932.findNonCp932(Cp932.toCp932Safe(r[0]!))), 'safe→find [' + r[0] + ']');
    ng.check(String(r[1] === '-1'), String(Cp932.isCp932(r[0]!)), 'is [' + r[0] + ']');
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('CP932 の表の性質', () => {
  // Java 版は MS932 と全件照合しているが、ここでは外部に頼らず、表の既知の性質だけを確かめる
  for (let c = 0xd800; c <= 0xdfff; c++) {
    assert.equal(Cp932.isCp932Char(c), false);
  }
  assert.equal(Cp932.isCp932Char(0x41), true);
  assert.equal(Cp932.isCp932Char(0x3042), true); // あ
  assert.equal(Cp932.isCp932Char(0x301c), false); // 〜
  assert.equal(Cp932.isCp932Char(0xff5e), true); // ～
  assert.equal(Cp932.isCp932Char(0x2212), false); // −
  assert.equal(Cp932.isCp932Char(0x10000), false);
  assert.equal(Cp932.isCp932Char(-1), false);
});

test('その他', () => {
  // タブは TSV に書けないのでここで
  assert.equal(((): number => {
    try {
      Zengin.toZengin('ﾔﾏﾀﾞ \tﾀﾛｳ', false);
    } catch (e) {
      return (e as HikariKitTextError).index;
    }
    return -1;
  })(), 5);
  // サロゲートペアを壊さない・位置はコードポイントで数える
  assert.equal(Kana.toHankaku('𠮷ＡＢＣ', Kana.ALL), '𠮷ABC');
  assert.equal(run(() => Zengin.toZengin('ヤマ𠮷', false)), '!INVALID@2');
  assert.equal(Cp932.findNonCp932('あい𠮷う'), 2);
  // 略語表
  assert.equal(Zengin.findAbbreviation('株式会社')!.kana, 'ｶ');
  assert.equal(Zengin.findAbbreviation('生命保険')!.category, 'BUSINESS');
  assert.equal(Zengin.findAbbreviation('株式'), null);
  assert.equal(Zengin.abbreviations().length, 64);
  // 全銀の結果は必ず 1 バイト文字
  const b = Zengin.toZenginBytes('ヤマダ￥タロウ', true);
  assert.equal(hex(b), 'D4CFC0DE5CC0DBB3');
  assert.equal(Kana.toZenkaku('', Kana.ALL), '');
});
