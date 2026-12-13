// 共通部品（bizcore）のテスト: 端数処理・muldiv・整数と小数の読み取り・spec・表の形（手本は python/tests/test_bizcore.py）。
import assert from 'node:assert/strict';
import { test } from 'node:test';
import {
  HikariKitError, formatDecimal, fullwidthAsciiToHalf, muldiv, needColumns, parseAsciiInt, parseDecimal, parseSpec, roundDiv,
  specInt, isqrt,
} from 'hikarikit/bizcore';

function code(f: () => unknown): string {
  try {
    f();
  } catch (e) {
    if (e instanceof HikariKitError) return e.code;
    throw e;
  }
  return 'OK';
}

test('端数処理は 0 を中心に対称', () => {
  // (n, d) → 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型・4 五捨六入
  const cases: [number, number, number[]][] = [
    [5, 2, [2, 3, 3, 2, 2]], [7, 2, [3, 4, 4, 4, 3]], [-5, 2, [-2, -3, -3, -2, -2]],
    [-7, 3, [-2, -2, -3, -2, -2]], [6, 3, [2, 2, 2, 2, 2]], [0, 7, [0, 0, 0, 0, 0]],
  ];
  for (const [n, d, want] of cases) {
    assert.deepEqual([0, 1, 2, 3, 4].map((m) => Number(roundDiv(BigInt(n), BigInt(d), m))), want, `${n}/${d}`);
  }
});

test('番号の誤りと割る数', () => {
  assert.equal(code(() => roundDiv(1n, 2n, 5)), '!INVALID');
  assert.equal(code(() => roundDiv(1n, 0n, 0)), '!INVALID');
});

test('muldiv は答えが入れば返す', () => {
  const big = 10n ** 18n;
  assert.equal(muldiv(big, big, big, 0), big); // 途中は 10^36
  assert.equal(muldiv((1n << 63n) - 1n, 3n, 3n, 0), 9223372036854775807n);
  assert.equal(code(() => muldiv(1n << 62n, 4n, 2n, 0)), '!RANGE');
  assert.equal(muldiv(-5n, 3n, 5n, 1), -3n);
  assert.equal(muldiv(1000n, 1n, 3n, 2), 334n);
  assert.equal(isqrt(10n ** 40n + 1n), 10n ** 20n);
});

test('整数は ASCII だけ', () => {
  assert.equal(parseAsciiInt('-12'), -12n);
  for (const bad of ['+1', ' 1', '１', '1_0', '', '-', '1'.repeat(19)]) {
    assert.equal(code(() => parseAsciiInt(bad, null, null, 'x')), '!INVALID@x', bad);
  }
  assert.equal(code(() => parseAsciiInt('11', null, 10, 'x', true)), '!RANGE');
});

test('小数', () => {
  assert.equal(parseDecimal('1.5', 3), 1500n);
  assert.equal(parseDecimal('-0.05', 3, true), -50n);
  for (const bad of ['.5', '5.', '1e3', '１.5', '-1']) assert.equal(code(() => parseDecimal(bad, 3)), '!INVALID', bad);
  assert.equal(code(() => parseDecimal('1.2345', 3)), '!INVALID');
  assert.equal(formatDecimal(-150n, 2), '-1.50');
  assert.equal(formatDecimal(150n, 2, true), '1.5');
  assert.equal(formatDecimal(200n, 2, true), '2');
  assert.equal(formatDecimal(0n, 2), '0.00');
});

test('spec', () => {
  assert.deepEqual([...parseSpec('a=1;;b=;', ['a', 'b'])], [['a', '1'], ['b', '']]);
  assert.equal(code(() => parseSpec('a', ['a'])), '!INVALID@spec');
  assert.equal(code(() => parseSpec('=1', ['a'])), '!INVALID@spec');
  assert.equal(code(() => parseSpec('c=1', ['a'])), '!INVALID@c');
  assert.equal(code(() => parseSpec('a=1;a=2', ['a'])), '!INVALID@a');
  assert.equal(code(() => parseSpec('', ['a'], ['a'])), '!INVALID@a');
  assert.equal(code(() => specInt(new Map([['a', ' 1']]), 'a')), '!INVALID@a');
  assert.equal(specInt(new Map(), 'a', { default: 5n }), 5n);
});

test('表の形と全角', () => {
  assert.deepEqual(needColumns([['1', '2']], 2), [['1', '2']]);
  try {
    needColumns([['1']], 2);
    assert.ok(false);
  } catch (e) {
    assert.equal((e as HikariKitError).kind, 'PROTOCOL');
  }
  assert.equal(fullwidthAsciiToHalf('ＡＢ　１２'), 'AB 12');
});
