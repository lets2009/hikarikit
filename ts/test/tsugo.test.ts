import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Combination, Match, HikariKitTsugoError } from 'hikarikit/tsugo';
import { Mismatches, readVectors } from './vectors.js';

/** 成功なら結果、HikariKitTsugoError なら "!INVALID" */
function run(f: () => string): string {
  try {
    return f();
  } catch (e) {
    if (e instanceof HikariKitTsugoError) {
      return '!INVALID';
    }
    throw e;
  }
}

/** 実行役の table（行 ; 列 |。セルの中は \; \| \\） */
function table(s: string): string[][] {
  if (s === '') {
    return [];
  }
  const rows: string[][] = [];
  let row: string[] = [];
  let cur = '';
  for (let i = 0; i < s.length; i++) {
    const c = s[i]!;
    if (c === '\\' && i + 1 < s.length) {
      cur += s[++i];
    } else if (c === '|') {
      row.push(cur);
      cur = '';
    } else if (c === ';') {
      row.push(cur);
      rows.push(row);
      row = [];
      cur = '';
    } else {
      cur += c;
    }
  }
  row.push(cur);
  rows.push(row);
  return rows;
}

test('reconcile', () => {
  const ng = new Mismatches();
  readVectors('tsugo_reconcile.tsv').forEach((r, n) => {
    const got = run(() => Match.reconcile(table(r[0]!), table(r[1]!), r[2]!)
      .map((x) => [x.status, x.left, x.right, x.columns].join('|')).join(';'));
    ng.check(r[3]!, got, 'reconcile 行 ' + (n + 1) + ' spec=' + r[2]);
  });
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('summary', () => {
  const ng = new Mismatches();
  for (const r of readVectors('tsugo_summary.tsv')) {
    ng.check(r[1]!, run(() => Match.summary(table(r[0]!).map((x) => ({ status: x[0]! })))), 'summary [' + r[0] + ']');
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('find', () => {
  const ng = new Mismatches();
  for (const r of readVectors('tsugo_find.tsv')) {
    const amounts = r[0] === '' ? [] : r[0]!.split('|').map((x) => BigInt(x));
    ng.check(r[3]!, run(() => Combination.find(amounts, BigInt(r[1]!), r[2]!).join('|')),
      'find [' + r[0] + '] target=' + r[1] + ' spec=' + r[2]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('名寄せ（norm）でそろえてから突き合わせる', () => {
  const a = Match.reconcile([['㈱サンプル商事']], [['（株）サンプル商事']], 'key=1:1;norm=63');
  assert.equal(a[0]!.status, 'MATCH');
  const b = Match.reconcile([['㈱サンプル商事']], [['（株）サンプル商事']], 'key=1:1');
  assert.equal(b[0]!.status, 'LEFT');
});

test('不正な spec は HikariKitTsugoError', () => {
  assert.throws(() => Match.reconcile([['a']], [['a']], 'cmp=1:1:text:0'), (e: unknown) => e instanceof HikariKitTsugoError);
  assert.throws(() => Combination.find([1n], 1n, 'max=0'), (e: unknown) => e instanceof HikariKitTsugoError);
});

test('find の既定', () => {
  assert.deepEqual(Combination.find([3000n, 5000n, 2000n, 7000n], 17000n), [1, 2, 3, 4]);
  assert.deepEqual(Combination.find([], 100n), []);
});
