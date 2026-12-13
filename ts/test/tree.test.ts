import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Tree } from 'hikarikit/tree';
import { HikariKitError } from 'hikarikit/bizcore';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['tree_diag.tsv', 'tree_order.tsv', 'tree_query.tsv'];

// ts/runner/m_tree.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
  'tree.tree.check': ['table', 'table', (a) => Tree.check(a)],
  'tree.tree.has_cycle': ['table', 'bool', (a) => Tree.hasCycle(a)],
  'tree.tree.cycle_members': ['table', 'list:string', (a) => Tree.cycleMembers(a)],
  'tree.tree.roots': ['table', 'list:string', (a) => Tree.roots(a)],
  'tree.tree.orphans': ['table', 'list:string', (a) => Tree.orphans(a)],
  'tree.tree.children': ['table string', 'list:string', (a, b) => Tree.children(a, b)],
  'tree.tree.descendants': ['table string bool', 'list:string', (a, b, c) => Tree.descendants(a, b, c)],
  'tree.tree.ancestors': ['table string', 'list:string', (a, b) => Tree.ancestors(a, b)],
  'tree.tree.path': ['table string string', 'string', (a, b, c) => Tree.path(a, b, c)],
  'tree.tree.depth': ['table string enum', 'int', (a, b, c) => Tree.depth(a, b, c)],
  'tree.tree.is_leaf': ['table string', 'bool', (a, b) => Tree.isLeaf(a, b)],
  'tree.tree.leaves': ['table', 'list:string', (a) => Tree.leaves(a)],
  'tree.tree.subtree_size': ['table string', 'int', (a, b) => Tree.subtreeSize(a, b)],
  'tree.tree.is_descendant': ['table string string', 'bool', (a, b, c) => Tree.isDescendant(a, b, c)],
  'tree.tree.lowest_common_ancestor': ['table string string', 'string', (a, b, c) => Tree.lowestCommonAncestor(a, b, c)],
  'tree.tree.would_cycle': ['table string string', 'bool', (a, b, c) => Tree.wouldCycle(a, b, c)],
  'tree.tree.dfs_order': ['table enum', 'table', (a, b) => Tree.dfsOrder(a, b)],
  'tree.tree.rollup': ['table enum', 'table', (a, b) => Tree.rollup(a, b)],
};

test('tree: 全関数の正解表' , () => {
  assert.equal(Object.keys(FNS).length, 18);
  const r = checkWire(TABLES, FNS);
  assert.deepEqual(r.list.slice(0, 10), []);
  assert.ok(r.count > 100);
});

const T = [['a', ''], ['b', 'a'], ['c', 'a'], ['d', 'b']];

test('tree: 子孫と深さ', () => {
  assert.deepEqual(Tree.descendants(T, 'a', false), ['b', 'd', 'c']);
  assert.equal(Tree.depth(T, 'd', 1), 3);
  assert.equal(Tree.lowestCommonAncestor(T, 'd', 'c'), 'a');
});

test('tree: 循環と診断', () => {
  assert.equal(Tree.hasCycle([['a', 'b'], ['b', 'a']]), true);
  assert.deepEqual(Tree.check([['a', ''], ['c', 'zzz']]), [['ORPHAN', 'c', 'zzz']]);
  assert.throws(() => Tree.roots([['a', 'b'], ['b', 'a']]), (e) => e instanceof HikariKitError);
});

test('tree: 深い階層でも落ちない', () => {
  const rows: string[][] = [['n0', '']];
  for (let i = 1; i < 50000; i++) rows.push(['n' + i, 'n' + (i - 1)]);
  assert.equal(Tree.depth(rows, 'n49999', 1), 50000);
  assert.equal(Tree.subtreeSize(rows, 'n0'), 50000);
});
