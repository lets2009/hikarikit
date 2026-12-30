// コード変換表モジュール（旧コード→新コードの変換と変換表の検査）。移行・変換モジュール（migrate）の部品を使う。
// 適用（ゆれの吸収・見つからないとき・1 対多の扱い）、検査（空・重複・1 対多・循環・連鎖）、ひっくり返す・つなぐ（仕様は 説明書_データ移行モジュール.md）。
import { invalid, rangeError } from '../bizcore/index.js';
import { MAX_LIST, at, cell, checkTable, cmpStr, foldKey, isCatch, needCol, optInt, parseOpts, sortedStr, strip } from '../migrate/core.js';
import type { Caught } from '../migrate/core.js';
import * as ec from './error_codes.js';
import * as com from '../com_error_codes.js';
import { lookAt } from '../com_error_detail.js';

const REASONS_MAP: Record<number, string> = {
  1: '旧コードが空です', 2: '新コードが空です', 3: '同じ行が重複しています',
  4: '同じ旧コードに別の新コードがあります（1対多）', 5: '旧コードと新コードが同じです',
  6: '循環しています', 7: '連鎖しています（新コードがさらに別のコードに変わります）',
};

interface MapOpts {
  missing: number;
  dup: number;
  fold: number;
  header: number;
  blank: number;
  unmatched: number;
  default: string | null;
}

function mapOpts(options: string, allowed: readonly string[]): MapOpts {
  const o = parseOpts(options, allowed);
  const r: MapOpts = {
    missing: optInt(o, 'missing', 0, 3, 0), dup: optInt(o, 'dup', 0, 2, 0),
    fold: optInt(o, 'fold', 0, 7, 0), header: optInt(o, 'header', 0, 1, 0),
    blank: optInt(o, 'blank', 0, 1, 0), unmatched: optInt(o, 'unmatched', 0, 2, 0),
    default: o.get('default') ?? null,
  };
  if (r.missing === 3 && r.default === null) throw invalid('default', 'default が指定されていません', ec.MISSING_DEFAULT);
  return r;
}

type Entry = [number, string, string];

function loadMap(table: readonly (readonly string[])[], header: number, label = 'map'): Entry[] {
  checkTable(table);
  const out: Entry[] = [];
  table.forEach((r, idx) => {
    const i = idx + 1;
    if (header && i === 1) return;
    if (r.length < 2) throw invalid(`${label}:${i}`, '変換表の行が 2 列ありません', ec.SHORT_MAP_ROW);
    out.push([i, r[0]!, r[1]!]);
  });
  return out;
}

function indexOf(entries: readonly Entry[], fold: number): Map<string, string[]> {
  const idx = new Map<string, string[]>();
  for (const [, old, nw] of entries) {
    const k = foldKey(old, fold);
    const l = idx.get(k);
    if (l === undefined) idx.set(k, [nw]);
    else l.push(nw);
  }
  return idx;
}

function lookup(code: string, idx: Map<string, string[]>, o: MapOpts): string {
  if (o.blank && strip(code) === '') return code;
  const key = foldKey(code, o.fold);
  const news = idx.get(key);
  if (news === undefined) {
    const m = o.missing;
    if (m === 0) throw invalid(null, '変換表にないコードです', ec.CODE_NOT_FOUND);
    if (m === 1) return code;
    if (m === 2) return '';
    return o.default as string;
  }
  if (new Set(news).size > 1) {
    if (o.dup === 0) throw invalid(null, '同じコードに別のコードが対応しています', ec.CONFLICTING_MAPPING);
    return o.dup === 1 ? news[0]! : news[news.length - 1]!;
  }
  return news[0]!;
}

/** 辺 旧→新（空・自分自身は除く）。[行, 旧キー, 新キー] の並び */
function graph(entries: readonly Entry[], fold: number): Array<[number, string, string]> {
  const out: Array<[number, string, string]> = [];
  for (const [i, old, nw] of entries) {
    const a = foldKey(old, fold);
    const b = foldKey(nw, fold);
    if (strip(old) !== '' && strip(nw) !== '' && a !== b) out.push([i, a, b]);
  }
  return out;
}

/** 強連結成分（Tarjan・再帰なし）。ノード → 成分番号 と 成分ごとの要素数 */
function scc(edges: readonly [number, string, string][]): [Map<string, number>, Map<number, number>] {
  const adj = new Map<string, string[]>();
  for (const [, a, b] of edges) {
    const l = adj.get(a);
    if (l === undefined) adj.set(a, [b]);
    else l.push(b);
    if (!adj.has(b)) adj.set(b, []);
  }
  const index = new Map<string, number>();
  const low = new Map<string, number>();
  const onst = new Set<string>();
  const comp = new Map<string, number>();
  const stack: string[] = [];
  let counter = 0;
  let ncomp = 0;
  const sizes = new Map<number, number>();
  for (const root of sortedStr(adj.keys())) {
    if (index.has(root)) continue;
    const work: Array<[string, number]> = [[root, 0]];
    index.set(root, counter);
    low.set(root, counter);
    counter += 1;
    stack.push(root);
    onst.add(root);
    while (work.length > 0) {
      const [v, pi] = work[work.length - 1]!;
      const nb = adj.get(v)!;
      if (pi < nb.length) {
        work[work.length - 1] = [v, pi + 1];
        const w = nb[pi]!;
        if (!index.has(w)) {
          index.set(w, counter);
          low.set(w, counter);
          counter += 1;
          stack.push(w);
          onst.add(w);
          work.push([w, 0]);
        } else if (onst.has(w)) {
          low.set(v, Math.min(low.get(v)!, index.get(w)!));
        }
      } else {
        work.pop();
        if (work.length > 0) {
          const u = work[work.length - 1]![0];
          low.set(u, Math.min(low.get(u)!, low.get(v)!));
        }
        if (low.get(v) === index.get(v)) {
          let n = 0;
          for (;;) {
            const w = stack.pop()!;
            onst.delete(w);
            comp.set(w, ncomp);
            n += 1;
            if (w === v) break;
          }
          sizes.set(ncomp, n);
          ncomp += 1;
        }
      }
    }
  }
  return [comp, sizes];
}

const MAP_ALL = ['missing', 'default', 'dup', 'fold', 'header', 'blank'];

/** コード変換表（旧コード→新コード）の適用・検査・組み替え（関数 id `codemap.map.*`）。表は「旧|新」の 2 列の行（足りない行は !INVALID@map:行） */
export class CodeMap {
  /** 変換表のキーのゆれをそろえる */
  static normalizeKey(code: string, fold: number): string {
    try {
      if (fold < 0 || fold > 7) throw invalid(null, '区分の番号が表にありません', com.BAD_ENUM);
      return foldKey(code, fold);
    } catch (err) {
      throw lookAt(err, ec.LOOK_MAP_NORMALIZE_KEY, [code, fold]);
    }
  }

  /** 旧コードを新コードに変える（見つからないときの扱いを選ぶ） */
  static apply(code: string, mp: readonly (readonly string[])[], options: string): string {
    try {
      const o = mapOpts(options, MAP_ALL);
      return lookup(code, indexOf(loadMap(mp, o.header), o.fold), o);
    } catch (err) {
      throw lookAt(err, ec.LOOK_MAP_APPLY, [code, mp, options]);
    }
  }

  /** コードの一覧をまとめて変える */
  static applyAll(codes: readonly string[], mp: readonly (readonly string[])[], options: string): string[] {
    try {
      const o = mapOpts(options, MAP_ALL);
      if (codes.length > MAX_LIST) throw rangeError('コードの一覧が多すぎます', ec.LIST_TOO_LONG);
      const idx = indexOf(loadMap(mp, o.header), o.fold);
      const out: string[] = [];
      codes.forEach((c, k) => {
        try {
          out.push(lookup(c, idx, o));
        } catch (e) {
          /* node:coverage ignore next 4 */
          if (isCatch(e)) throw at(e as Caught, String(k + 1));
          throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
        }
      });
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_MAP_APPLY_ALL, [codes, mp, options]);
    }
  }

  /** 表の 1 列のコードを変える */
  static applyColumn(table: readonly (readonly string[])[], col: number, mp: readonly (readonly string[])[], options: string): string[][] {
    try {
      const o = mapOpts(options, MAP_ALL);
      needCol(col);
      // 変換表には header を付けない（header オプションはデータ表の見出し行）
      const idx = indexOf(loadMap(mp, 0), o.fold);
      checkTable(table);
      const out: string[][] = [];
      table.forEach((row0, k) => {
        const ri = k + 1;
        const row = [...row0];
        if (!(o.header && ri === 1)) {
          let v: string;
          try {
            v = lookup(cell(row, col), idx, o);
          } catch (e) {
            /* node:coverage ignore next 4 */
            if (isCatch(e)) throw at(e as Caught, `${ri}:${col}`);
            throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
          }
          while (row.length < col) row.push('');
          row[col - 1] = v;
        }
        out.push(row);
      });
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_MAP_APPLY_COLUMN, [table, col, mp, options]);
    }
  }

  /** 変換表の誤りを調べる（空・重複・1 対多・旧=新・循環・連鎖） */
  static check(mp: readonly (readonly string[])[], options: string): string[][] {
    try {
      const o = mapOpts(options, ['fold', 'header']);
      const ent = loadMap(mp, o.header);
      const fold = o.fold;
      const problems: Array<[number, number, string, string]> = [];
      const seen = new Map<string, number>();
      const newsOf = new Map<string, Set<string>>();
      for (const [, old, nw] of ent) {
        const k = foldKey(old, fold);
        let s = newsOf.get(k);
        if (s === undefined) {
          s = new Set();
          newsOf.set(k, s);
        }
        s.add(foldKey(nw, fold));
      }
      const edges = graph(ent, fold);
      const [comp, sizes] = scc(edges);
      const outgoing = new Set<string>();
      for (const [, a] of edges) outgoing.add(a);
      for (const [i, old, nw] of ent) {
        const ko = foldKey(old, fold);
        const kn = foldKey(nw, fold);
        const blankO = strip(old) === '';
        const blankN = strip(nw) === '';
        if (blankO) problems.push([i, 1, old, nw]);
        if (blankN) problems.push([i, 2, old, nw]);
        if (!blankO) {
          const key = JSON.stringify([ko, kn]);
          if (seen.has(key)) problems.push([i, 3, old, nw]);
          if (!seen.has(key)) seen.set(key, i);
          if (newsOf.get(ko)!.size > 1) problems.push([i, 4, old, nw]);
        }
        if (!blankO && !blankN && ko === kn) problems.push([i, 5, old, nw]);
        if (!blankO && !blankN && ko !== kn) {
          if (sizes.get(comp.get(ko)!)! >= 2 && comp.get(ko) === comp.get(kn)) problems.push([i, 6, old, nw]);
          else if (outgoing.has(kn)) problems.push([i, 7, old, nw]);
        }
      }
      problems.sort((p, q) => p[0] - q[0] || p[1] - q[1]);
      return problems.map(([i, c, old, nw]) => [String(i), old, nw, String(c), REASONS_MAP[c]!]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_MAP_CHECK, [mp, options]);
    }
  }

  /** 変換表の循環を見つける */
  static findCycles(mp: readonly (readonly string[])[], options: string): string[][] {
    try {
      const o = mapOpts(options, ['fold', 'header']);
      const edges = graph(loadMap(mp, o.header), o.fold);
      const [comp, sizes] = scc(edges);
      const groups = new Map<number, string[]>();
      for (const [node, c] of comp) {
        if (sizes.get(c)! >= 2) {
          const l = groups.get(c);
          if (l === undefined) groups.set(c, [node]);
          else l.push(node);
        }
      }
      const ordered = [...groups.values()].map((v) => sortedStr(v)).sort((a, b) => cmpStr(a[0]!, b[0]!));
      const out: string[][] = [];
      ordered.forEach((mem, n) => {
        for (const m of mem) out.push([String(n + 1), m]);
      });
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_MAP_FIND_CYCLES, [mp, options]);
    }
  }

  /** 多対 1（別の旧コードが同じ新コードになる）を見つける */
  static manyToOne(mp: readonly (readonly string[])[], options: string): string[][] {
    try {
      const o = mapOpts(options, ['fold', 'header']);
      const byNew = new Map<string, Set<string>>();
      for (const [, old, nw] of loadMap(mp, o.header)) {
        let s = byNew.get(nw);
        if (s === undefined) {
          s = new Set();
          byNew.set(nw, s);
        }
        s.add(foldKey(old, o.fold));
      }
      const out: string[][] = [];
      for (const n of sortedStr(byNew.keys())) {
        const s = byNew.get(n)!;
        if (s.size >= 2) for (const old of sortedStr(s)) out.push([n, old]);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_MAP_MANY_TO_ONE, [mp, options]);
    }
  }

  /** 1 対多（同じ旧コードに別の新コードがある）を見つける */
  static oneToMany(mp: readonly (readonly string[])[], options: string): string[][] {
    try {
      const o = mapOpts(options, ['fold', 'header']);
      const byOld = new Map<string, Set<string>>();
      for (const [, old, nw] of loadMap(mp, o.header)) {
        const k = foldKey(old, o.fold);
        let s = byOld.get(k);
        if (s === undefined) {
          s = new Set();
          byOld.set(k, s);
        }
        s.add(nw);
      }
      const out: string[][] = [];
      for (const k of sortedStr(byOld.keys())) {
        const s = byOld.get(k)!;
        if (s.size >= 2) for (const n of sortedStr(s)) out.push([k, n]);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_MAP_ONE_TO_MANY, [mp, options]);
    }
  }

  /** 新から旧への表にひっくり返す */
  static invert(mp: readonly (readonly string[])[], options: string): string[][] {
    try {
      const o = mapOpts(options, ['dup', 'header']);
      const order: string[] = [];
      const olds = new Map<string, string[]>();
      for (const [i, old, nw] of loadMap(mp, o.header)) {
        if (strip(old) === '' || strip(nw) === '') throw invalid(`map:${i}`, '空のコードがあります', ec.BLANK_CODE_IN_MAP);
        let l = olds.get(nw);
        if (l === undefined) {
          l = [];
          olds.set(nw, l);
          order.push(nw);
        }
        if (!l.includes(old)) {
          l.push(old);
          if (l.length > 1 && o.dup === 0) throw invalid(`map:${i}`, '同じコードに別のコードが対応しています', ec.CONFLICTING_MAPPING);
        }
      }
      return order.map((n) => [n, o.dup !== 2 ? olds.get(n)![0]! : olds.get(n)![olds.get(n)!.length - 1]!]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_MAP_INVERT, [mp, options]);
    }
  }

  /** 変換表に無いコード（抜け）を探す */
  static unmapped(codes: readonly string[], mp: readonly (readonly string[])[], options: string): string[] {
    try {
      const o = mapOpts(options, ['fold', 'header']);
      if (codes.length > MAX_LIST) throw rangeError('コードの一覧が多すぎます', ec.LIST_TOO_LONG);
      const keys = new Set(loadMap(mp, o.header).map(([, old]) => foldKey(old, o.fold)));
      const out: string[] = [];
      const seen = new Set<string>();
      for (const c of codes) {
        const k = foldKey(c, o.fold);
        if (!keys.has(k) && !seen.has(k)) {
          seen.add(k);
          out.push(k);
        }
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_MAP_UNMAPPED, [codes, mp, options]);
    }
  }

  /** 使われていない旧コードを探す */
  static unused(codes: readonly string[], mp: readonly (readonly string[])[], options: string): string[] {
    try {
      const o = mapOpts(options, ['fold', 'header']);
      if (codes.length > MAX_LIST) throw rangeError('コードの一覧が多すぎます', ec.LIST_TOO_LONG);
      const used = new Set(codes.map((c) => foldKey(c, o.fold)));
      const out: string[] = [];
      const seen = new Set<string>();
      for (const [, old] of loadMap(mp, o.header)) {
        const k = foldKey(old, o.fold);
        if (!used.has(k) && !seen.has(k)) {
          seen.add(k);
          out.push(k);
        }
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_MAP_UNUSED, [codes, mp, options]);
    }
  }

  /** 2 つの変換表をつなぐ（旧→中間→新） */
  static compose(a: readonly (readonly string[])[], b: readonly (readonly string[])[], options: string): string[][] {
    try {
      const o = mapOpts(options, ['unmatched', 'dup', 'fold']);
      const idx = indexOf(loadMap(b, 0, 'b'), o.fold);
      const out: string[][] = [];
      for (const [i, old, mid] of loadMap(a, 0, 'a')) {
        const news = idx.get(foldKey(mid, o.fold));
        if (news === undefined) {
          if (o.unmatched === 0) continue;
          if (o.unmatched === 1) {
            out.push([old, mid]);
            continue;
          }
          throw invalid(`a:${i}`, 'つなぐ相手がありません', ec.UNMATCHED_MIDDLE);
        }
        if (new Set(news).size > 1) {
          if (o.dup === 0) throw invalid(`a:${i}`, '同じコードに別のコードが対応しています', ec.CONFLICTING_MAPPING);
          out.push([old, o.dup === 1 ? news[0]! : news[news.length - 1]!]);
        } else {
          out.push([old, news[0]!]);
        }
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_MAP_COMPOSE, [a, b, options]);
    }
  }
}
