// tree.tree: 親子の表。表は `子|親|…`（親が空なら根。3 列目は path なら表示名・rollup なら値）。手本は Python 版 hikarikit/tree/tree.py。
import { invalid, rangeError } from '../bizcore/index.js';
import { ck, fmtDec, needRows, parseDec, rescale } from '../bizcore/scaled.js';
import { load } from './load.js';
import type { Loaded } from './load.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

const OUTLINE_CHARS = 10000000; // dfs_order の番号の長さの合計の上限

/** Python の文字列の順（コードポイント順）で比べる */
function cmpCp(a: string, b: string): number {
  let i = 0;
  let j = 0;
  while (i < a.length && j < b.length) {
    const x = a.codePointAt(i)!;
    const y = b.codePointAt(j)!;
    if (x !== y) return x < y ? -1 : 1;
    i += x > 0xffff ? 2 : 1;
    j += y > 0xffff ? 2 : 1;
  }
  if (i < a.length) return 1;
  if (j < b.length) return -1;
  return 0;
}

function sortedKids(t: Loaded, sort: number): [readonly string[], Map<string, string[]>] {
  if (sort === 0) return [t.roots, t.kids];
  const kids = new Map<string, string[]>();
  for (const [k, v] of t.kids) kids.set(k, [...v].sort(cmpCp));
  return [[...t.roots].sort(cmpCp), kids];
}

/** [id, 深さ（根が 1）, 番号 '1.2.3' か null] を深さ優先（先に親）で返す。nums=false なら番号は作らない。 */
function preorder(t: Loaded, sort = 0, nums = false): [string, number, string | null][] {
  const [roots, kids] = sortedKids(t, sort);
  const out: [string, number, string | null][] = [];
  const stack: [string, number, string | null][] = [];
  let used = 0;
  for (let i = roots.length - 1; i >= 0; i--) {
    stack.push([roots[i]!, 1, nums ? String(i + 1) : null]);
  }
  while (stack.length > 0) {
    const [k, dep, num] = stack.pop()!;
    out.push([k, dep, num]);
    const ch = kids.get(k)!;
    for (let i = ch.length - 1; i >= 0; i--) {
      let nn: string | null = null;
      if (nums) {
        nn = num + '.' + String(i + 1);
        used += nn.length;
        if (used > OUTLINE_CHARS) throw rangeError('番号が長すぎます', ec.OUTLINE_TOO_LONG);
      }
      stack.push([ch[i]!, dep + 1, nn]);
    }
  }
  return out;
}

function need(t: Loaded, k: string): void {
  if (!t.row.has(k)) throw invalid(null, '表に無い id です', ec.UNKNOWN_ID);
}

function tree(table: readonly (readonly string[])[]): Loaded {
  return load(needRows(table));
}

/** k の子孫（k を含まない）を深さ優先で。 */
function descend(t: Loaded, k: string): string[] {
  const out: string[] = [];
  const stack: string[] = [];
  const k0 = t.kids.get(k)!;
  for (let i = k0.length - 1; i >= 0; i--) stack.push(k0[i]!);
  while (stack.length > 0) {
    const u = stack.pop()!;
    out.push(u);
    const ch = t.kids.get(u)!;
    for (let i = ch.length - 1; i >= 0; i--) stack.push(ch[i]!);
  }
  return out;
}

function up(t: Loaded, k: string): string[] {
  const out: string[] = [];
  let p = t.par.get(k)!;
  while (p !== null) {
    out.push(p);
    p = t.par.get(p)!;
  }
  return out;
}

function need01(v: number): number {
  if (v < 0 || v > 1) throw invalid(null, '0 か 1 です', com.BAD_ENUM);
  return v;
}

/** 親子の表（tree.tree.*）。 */
export class Tree {
  static check(table: string[][]): string[][] {
    try {
      const t = load(needRows(table), true);
      const out: string[][] = [];
      for (const k of t.ids) {
        if (t.dups.has(k)) out.push(['DUPLICATE', k, String(t.dups.get(k))]);
      }
      for (const k of t.orphans) out.push(['ORPHAN', k, t.rawpar.get(k)!]);
      for (const k of t.ids) {
        if (t.cyc.has(k)) out.push(['CYCLE', k, '']);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_CHECK, [table]);
    }
  }

  static hasCycle(table: string[][]): boolean {
    try {
      return load(needRows(table), true).cyc.size > 0;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_HAS_CYCLE, [table]);
    }
  }

  static cycleMembers(table: string[][]): string[] {
    try {
      const t = load(needRows(table), true);
      return t.ids.filter((k) => t.cyc.has(k));
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_CYCLE_MEMBERS, [table]);
    }
  }

  static roots(table: string[][]): string[] {
    try {
      return [...tree(table).roots];
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_ROOTS, [table]);
    }
  }

  static orphans(table: string[][]): string[] {
    try {
      return [...tree(table).orphans];
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_ORPHANS, [table]);
    }
  }

  static children(table: string[][], id: string): string[] {
    try {
      const t = tree(table);
      need(t, id);
      return [...t.kids.get(id)!];
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_CHILDREN, [table, id]);
    }
  }

  static descendants(table: string[][], id: string, includeSelf: boolean): string[] {
    try {
      const t = tree(table);
      need(t, id);
      return (includeSelf ? [id] : []).concat(descend(t, id));
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_DESCENDANTS, [table, id, includeSelf]);
    }
  }

  static ancestors(table: string[][], id: string): string[] {
    try {
      const t = tree(table);
      need(t, id);
      return up(t, id);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_ANCESTORS, [table, id]);
    }
  }

  static path(table: string[][], id: string, sep: string): string {
    try {
      const t = tree(table);
      need(t, id);
      const label = (k: string): string => {
        const r = t.row.get(k)!;
        return r.length >= 3 && r[2] !== '' ? r[2]! : k;
      };
      const chain = [id, ...up(t, id)];
      chain.reverse();
      return chain.map(label).join(sep);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_PATH, [table, id, sep]);
    }
  }

  static depth(table: string[][], id: string, base: number): number {
    try {
      const t = tree(table);
      const b = need01(base);
      need(t, id);
      return up(t, id).length + b;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_DEPTH, [table, id, base]);
    }
  }

  static isLeaf(table: string[][], id: string): boolean {
    try {
      const t = tree(table);
      need(t, id);
      return t.kids.get(id)!.length === 0;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_IS_LEAF, [table, id]);
    }
  }

  static leaves(table: string[][]): string[] {
    try {
      const t = tree(table);
      return preorder(t)
        .filter(([k]) => t.kids.get(k)!.length === 0)
        .map(([k]) => k);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_LEAVES, [table]);
    }
  }

  static subtreeSize(table: string[][], id: string): number {
    try {
      const t = tree(table);
      need(t, id);
      return 1 + descend(t, id).length;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_SUBTREE_SIZE, [table, id]);
    }
  }

  static isDescendant(table: string[][], id: string, ancestor: string): boolean {
    try {
      const t = tree(table);
      need(t, id);
      need(t, ancestor);
      return up(t, id).includes(ancestor);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_IS_DESCENDANT, [table, id, ancestor]);
    }
  }

  static lowestCommonAncestor(table: string[][], a: string, b: string): string | null {
    try {
      const t = tree(table);
      need(t, a);
      need(t, b);
      const sa = new Set([a, ...up(t, a)]);
      for (const k of [b, ...up(t, b)]) {
        if (sa.has(k)) return k;
      }
      return null;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_LOWEST_COMMON_ANCESTOR, [table, a, b]);
    }
  }

  static wouldCycle(table: string[][], id: string, newParent: string): boolean {
    try {
      const t = tree(table);
      need(t, id);
      if (newParent === '') return false;
      need(t, newParent);
      return newParent === id || up(t, newParent).includes(id);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_WOULD_CYCLE, [table, id, newParent]);
    }
  }

  static dfsOrder(table: string[][], sort: number): string[][] {
    try {
      const t = tree(table);
      const s = need01(sort);
      return preorder(t, s, true).map(([k, dep, num]) => [num as string, k, String(dep)]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_DFS_ORDER, [table, sort]);
    }
  }

  static rollup(table: string[][], agg: number): string[][] {
    try {
      const rows = needRows(table);
      if (agg < 0 || agg > 3) throw invalid(null, '集計は 0〜3 です', com.BAD_ENUM);
      const t = load(rows);
      const vals = new Map<string, bigint>();
      const ps: [string, bigint, number][] = [];
      for (const k of t.ids) {
        const r = t.row.get(k)!;
        if (r.length >= 3 && r[2] !== '') {
          const [m, sc] = parseDec(r[2]!);
          ps.push([k, m, sc]);
        }
      }
      let s = 0;
      for (const [, , sc] of ps) if (sc > s) s = sc;
      for (const [k, m, sc] of ps) vals.set(k, rescale(m, sc, s));
      const order = preorder(t);
      // 子の合計を親へ（先祖が先に出る順の逆）
      const cnt = new Map<string, number>();
      const tot = new Map<string, bigint>();
      const mx = new Map<string, bigint | null>();
      const mn = new Map<string, bigint | null>();
      for (const k of t.ids) {
        cnt.set(k, vals.has(k) ? 1 : 0);
        tot.set(k, vals.get(k) ?? 0n);
        mx.set(k, vals.get(k) ?? null);
        mn.set(k, vals.get(k) ?? null);
      }
      for (let i = order.length - 1; i >= 0; i--) {
        const k = order[i]![0];
        const p = t.par.get(k)!;
        if (p === null) continue;
        cnt.set(p, cnt.get(p)! + cnt.get(k)!);
        tot.set(p, tot.get(p)! + tot.get(k)!);
        const mxk = mx.get(k)!;
        const mxp = mx.get(p)!;
        if (mxk !== null && (mxp === null || mxk > mxp)) mx.set(p, mxk);
        const mnk = mn.get(k)!;
        const mnp = mn.get(p)!;
        if (mnk !== null && (mnp === null || mnk < mnp)) mn.set(p, mnk);
      }
      const out: string[][] = [];
      for (const [k] of order) {
        const own = vals.has(k) ? fmtDec(vals.get(k)!, s) : '';
        let tv: string;
        if (agg === 0) tv = fmtDec(ck(tot.get(k)!), s);
        else if (agg === 1) tv = String(cnt.get(k)!);
        else if (agg === 2) tv = mx.get(k)! !== null ? fmtDec(mx.get(k)!, s) : '';
        else tv = mn.get(k)! !== null ? fmtDec(mn.get(k)!, s) : '';
        out.push([k, own, tv]);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TREE_ROLLUP, [table, agg]);
    }
  }
}
