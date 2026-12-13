import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Cluster, Score, HikariKitDoitsuError } from 'hikarikit/doitsu';
import { Mismatches, readVectors } from './vectors.js';

/** 成功なら結果、HikariKitDoitsuError なら "!INVALID" */
function run(f: () => string): string {
  try {
    return f();
  } catch (e) {
    if (e instanceof HikariKitDoitsuError) {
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

/** 実行役の list（| 区切り。\| \\ を戻す） */
function list(s: string): string[] {
  const out: string[] = [];
  let cur = '';
  for (let i = 0; i < s.length; i++) {
    const c = s[i]!;
    if (c === '\\' && i + 1 < s.length) {
      cur += s[++i];
    } else if (c === '|') {
      out.push(cur);
      cur = '';
    } else {
      cur += c;
    }
  }
  out.push(cur);
  return out;
}

test('score.pair', () => {
  const ng = new Mismatches();
  readVectors('doitsu_score_pair.tsv').forEach((r, n) => {
    const got = run(() => Score.format(Score.pair(list(r[0]!), list(r[1]!), r[2]!)));
    ng.check(r[3]!, got, 'pair 行 ' + (n + 1) + ' spec=' + r[2]);
  });
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('cluster.group', () => {
  const ng = new Mismatches();
  readVectors('doitsu_cluster_group.tsv').forEach((r, n) => {
    const got = run(() => Cluster.group(table(r[0]!), r[1]!).map((x) => Cluster.groupToList(x).join('|')).join(';'));
    ng.check(r[2]!, got, 'group 行 ' + (n + 1) + ' spec=' + r[1]);
  });
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('cluster.pairs', () => {
  const ng = new Mismatches();
  readVectors('doitsu_cluster_pairs.tsv').forEach((r, n) => {
    const got = run(() => Cluster.pairs(table(r[0]!), r[1]!).map((x) => Cluster.pairToList(x).join('|')).join(';'));
    ng.check(r[2]!, got, 'pairs 行 ' + (n + 1) + ' spec=' + r[1]);
  });
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('使用例（取引先マスタ）', () => {
  const master = [
    ['C0001', 'サンプル商事株式会社', 'サンプルショウジ', '03-0000-1234', '000-0001', '架空市中央区1丁目2番3号'],
    ['C0002', '株式会社サンプル商事', 'さんぷるしょうじ', '0300001234', '0000001', '架空市中央区1-2-3サンプルビル'],
    ['C0003', 'サンプル商会', 'サンプルショウカイ', '03-0000-1299', '000-0001', '架空市中央区1-2-9'],
  ];
  const f = 'fields=2:company:50,3:kana:20,4:phone:20,6:address:10';
  assert.equal(Score.format(Score.pair(master[0]!, master[1]!, f)), '95|2:100,3:100,4:100,6:50');
  const g = Cluster.group(master, f + ';threshold=80;block=2:company:2,4:phone:4');
  assert.equal(g[0]!.cluster, 1);
  assert.equal(g[1]!.cluster, 1);
  assert.equal(g[2]!.cluster, 3);
});

test('不正な spec は HikariKitDoitsuError', () => {
  assert.throws(() => Score.pair(['a'], ['a'], 'threshold=80'), (e: unknown) => e instanceof HikariKitDoitsuError);
  assert.throws(() => Cluster.group([['a']], 'fields=2:exact:1'), (e: unknown) => e instanceof HikariKitDoitsuError);
});
