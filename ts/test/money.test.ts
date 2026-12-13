import assert from 'node:assert/strict';
import { test } from 'node:test';
import { KanjiNumbers, ROUNDINGS, Tax, HikariKitMoneyError, roundingOfCode } from 'hikarikit/money';
import type { Line } from 'hikarikit/money';
import { Mismatches, readVectors } from './vectors.js';

/** 成功なら結果の文字列、HikariKitMoneyError なら "!INVALID" */
function run(f: () => unknown): string {
  try {
    return String(f());
  } catch (e) {
    if (e instanceof HikariKitMoneyError) {
      return '!INVALID';
    }
    throw e;
  }
}

test('端数処理', () => {
  const ng = new Mismatches();
  for (const r of readVectors('money_round.tsv')) {
    ROUNDINGS.forEach((mode, m) => {
      ng.check(r[2 + m]!, run(() => Tax.round(BigInt(r[0]!), BigInt(r[1]!), mode)), 'round ' + r[0] + '/' + r[1] + ' ' + mode);
    });
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('外税', () => {
  const ng = new Mismatches();
  for (const r of readVectors('money_tax.tsv')) {
    ROUNDINGS.forEach((mode, m) => {
      const net = BigInt(r[0]!);
      const rate = Number(r[1]);
      ng.check(r[2 + m]!, run(() => Tax.taxOfNet(net, rate, mode)), 'tax ' + net + ' ' + rate + '% ' + mode);
      if (!r[2 + m]!.startsWith('!')) {
        ng.check(String(net + BigInt(r[2 + m]!)), run(() => Tax.grossOfNet(net, rate, mode)), 'gross ' + net);
      }
    });
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('内税', () => {
  const ng = new Mismatches();
  for (const r of readVectors('money_tax_included.tsv')) {
    ROUNDINGS.forEach((mode, m) => {
      const gross = BigInt(r[0]!);
      const rate = Number(r[1]);
      ng.check(r[2 + m]!, run(() => Tax.taxInGross(gross, rate, mode)), 'taxIn ' + gross + ' ' + rate + '% ' + mode);
      if (!r[2 + m]!.startsWith('!')) {
        ng.check(String(gross - BigInt(r[2 + m]!)), run(() => Tax.netOfGross(gross, rate, mode)), 'net ' + gross);
      }
    });
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('インボイス', () => {
  const ng = new Mismatches();
  for (const r of readVectors('money_invoice.tsv')) {
    const lines: Line[] = [];
    for (const p of r[0]!.split(';')) {
      if (p !== '') {
        const x = p.split(':');
        lines.push({ rate: Number(x[0]), amount: BigInt(x[1]!) });
      }
    }
    const inclusive = r[1] === '1';
    const mode = roundingOfCode(Number(r[2]));
    ng.check(r[3]!, run(() => Tax.invoice(lines, inclusive, mode)
      .map((t) => t.rate + ':' + t.net + ':' + t.tax + ':' + t.gross).join(';')),
    'invoice [' + r[0] + '] inclusive=' + r[1] + ' mode=' + r[2]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('漢数字と大字・3 桁区切り', () => {
  const ng = new Mismatches();
  for (const r of readVectors('money_kanji.tsv')) {
    const n = BigInt(r[0]!);
    ng.check(r[1]!, run(() => KanjiNumbers.toKanji(n)), 'kanji ' + n);
    ng.check(r[2]!, run(() => KanjiNumbers.toDaiji(n)), 'daiji ' + n);
    ng.check(r[3]!, run(() => KanjiNumbers.receiptAmount(n)), 'receipt ' + n);
  }
  for (const r of readVectors('money_commas.tsv')) {
    ng.check(r[1]!, run(() => KanjiNumbers.withCommas(BigInt(r[0]!))), 'commas ' + r[0]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('その他（エラーの種類・2^53 を超える金額）', () => {
  const kindOf = (f: () => unknown): string => {
    try {
      f();
    } catch (e) {
      return e instanceof HikariKitMoneyError ? e.kind : 'other';
    }
    return 'none';
  };
  assert.equal(kindOf(() => roundingOfCode(4)), 'INVALID');
  assert.equal(kindOf(() => Tax.round(1n, 0n, 'DOWN')), 'INVALID');
  assert.equal(kindOf(() => Tax.taxOfNet(1_000_000_000_000_000n, 10, 'DOWN')), 'RANGE');
  assert.equal(kindOf(() => Tax.taxOfNet(100n, 101, 'DOWN')), 'INVALID');
  assert.equal(kindOf(() => KanjiNumbers.toKanji(-1n)), 'RANGE');
  assert.equal(Tax.round(-3n, 2n, 'HALF_UP'), -2n);
  // 2^53 を超えても正確（number なら崩れる大きさ）
  assert.equal(Tax.round(9_007_199_254_740_993n, 2n, 'HALF_UP'), 4_503_599_627_370_497n);
  assert.equal(Tax.taxOfNet(999_999_999_999_999n, 10, 'DOWN'), 99_999_999_999_999n);
  assert.equal(KanjiNumbers.withCommas(9_007_199_254_740_993n), '9,007,199,254,740,993');
});
