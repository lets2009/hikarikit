// 親子の表の読み込み（tree と hiercode が使う内部の部品）。再帰を使わない。手本は Python 版 hikarikit/tree/_load.py。
import { invalid } from '../bizcore/index.js';
import * as ec from './error_codes.js';

/** 読み込んだ親子の表。ids は出てきた順の id（重複は最初の行だけ）、par は親（根なら null）、kids は子（表の順）。 */
export interface Loaded {
  ids: string[];
  row: Map<string, readonly string[]>;
  dups: Map<string, number>;
  rawpar: Map<string, string>;
  par: Map<string, string | null>;
  orphans: string[];
  cyc: Set<string>;
  kids: Map<string, string[]>;
  roots: string[];
}

/**
 * 親子の表 `子|親|…` を読む。tolerant なら重複・循環があっても読む（診断用）。
 * 重複した id は最初の行を採る。親が表に無い行（親なし扱い）は orphans に入れ、根として扱う。
 * tolerant でなくて重複・循環があれば !INVALID。
 */
export function load(rows: readonly (readonly string[])[], tolerant = false): Loaded {
  const ids: string[] = [];
  const row = new Map<string, readonly string[]>();
  const dups = new Map<string, number>();
  const rawpar = new Map<string, string>();
  for (const r of rows) {
    if (r.length < 2 || r[0] === '') throw invalid(null, '行の形が不正です（子|親|…）', ec.BAD_ROW);
  }
  for (const r of rows) {
    const k = r[0]!;
    if (row.has(k)) {
      dups.set(k, (dups.get(k) ?? 1) + 1);
      continue;
    }
    row.set(k, r);
    ids.push(k);
    rawpar.set(k, r[1]!);
  }
  const par = new Map<string, string | null>();
  const orphans: string[] = [];
  for (const k of ids) {
    const p = rawpar.get(k)!;
    if (p === '') {
      par.set(k, null);
    } else if (row.has(p)) {
      par.set(k, p);
    } else {
      par.set(k, null);
      orphans.push(k);
    }
  }
  const cyc = cycleSet(ids, par);
  if (!tolerant && (dups.size > 0 || cyc.size > 0)) throw invalid(null, 'id の重複か循環があります', ec.DUP_OR_CYCLE);
  const kids = new Map<string, string[]>();
  for (const k of ids) kids.set(k, []);
  const roots: string[] = [];
  for (const k of ids) {
    const p = par.get(k)!;
    if (p === null) roots.push(k);
    else kids.get(p)!.push(k);
  }
  return { ids, row, dups, rawpar, par, orphans, cyc, kids, roots };
}

/** 親をたどる辺でできる循環に含まれる id の集合。 */
export function cycleSet(ids: readonly string[], par: ReadonlyMap<string, string | null>): Set<string> {
  const state = new Map<string, number>();
  const cyc = new Set<string>();
  for (const s of ids) {
    if (state.has(s)) continue;
    const path: string[] = [];
    let u: string | null = s;
    while (u !== null && !state.has(u)) {
      state.set(u, 1);
      path.push(u);
      u = par.get(u)!;
    }
    if (u !== null && state.get(u) === 1) {
      const j = path.indexOf(u);
      for (let i = j; i < path.length; i++) cyc.add(path[i]!);
    }
    for (const v of path) state.set(v, 2);
  }
  return cyc;
}
