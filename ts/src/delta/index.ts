// 差分抽出モジュール: 前後の 2 つの表をキーで突き合わせた差分（追加・削除・変更した列・件数）の抽出（仕様は 説明書_データ移行モジュール.md）。
// 移行・変換モジュール（migrate）の部品を使う。
import { invalid } from '../bizcore/index.js';
import {
  MAX_COLS, cell, checkTable, cmpStr, decCmp, isCatch, optCols, optInt, parseCols, parseOpts, readNumber, strip, width,
} from '../migrate/core.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

type Table = readonly (readonly string[])[];

function deltaSpec(spec: string): [number[], number[] | null, number, number, number, number[]] {
  const o = parseOpts(spec, ['key', 'cols', 'header', 'dupkey', 'trim', 'num'], ['key']);
  const key = parseCols(o.get('key')!, 'key', 20);
  const cols = optCols(o, 'cols', MAX_COLS);
  if (cols !== null && cols.some((c) => key.includes(c))) throw invalid('cols', '比べる列がキーの列と重なっています', ec.COLS_OVERLAP_KEY);
  const num = optCols(o, 'num', MAX_COLS) ?? [];
  return [key, cols, optInt(o, 'header', 0, 1, 0), optInt(o, 'dupkey', 0, 2, 0), optInt(o, 'trim', 0, 1, 0), num];
}

function cmpTuple(a: readonly string[], b: readonly string[]): number {
  for (let i = 0; i < a.length; i++) {
    const c = cmpStr(a[i]!, b[i]!);
    if (c !== 0) return c;
  }
  return 0;
}

type Keyed = Array<[string[], readonly string[]]>;

/** キーの順に並べた [[キーの組, 行]]。同じキーは dupkey: 0 !INVALID@label:行・1 最初の行・2 最後の行。並べ替えは安定 */
function loadKeyed(table: Table, key: readonly number[], header: number, dupkey: number, trim: number, label: string): Keyed {
  checkTable(table);
  const items: Array<[string[], number, readonly string[]]> = [];
  table.forEach((r, idx) => {
    const i = idx + 1;
    if (header && i === 1) return;
    items.push([key.map((c) => (trim ? strip(cell(r, c)) : cell(r, c))), i, r]);
  });
  items.sort((x, y) => cmpTuple(x[0], y[0])); // 安定な並べ替え（同じキーは行の順）
  const out: Keyed = [];
  const dups: number[] = [];
  for (const [k, i, r] of items) {
    if (out.length > 0 && cmpTuple(out[out.length - 1]![0], k) === 0) {
      dups.push(i);
      if (dupkey === 2) out[out.length - 1] = [k, r];
      continue;
    }
    out.push([k, r]);
  }
  if (dups.length > 0 && dupkey === 0) throw invalid(`${label}:${Math.min(...dups)}`, '同じキーの行があります', ec.DUPLICATE_KEY); // 2 回目以降の行のうち、いちばん若い行
  return out;
}

function cellsEqual(a0: string, b0: string, trim: number, numeric: boolean): boolean {
  let a = a0;
  let b = b0;
  if (trim) {
    a = strip(a);
    b = strip(b);
  }
  if (numeric) {
    if (a === '' && b === '') return true;
    try {
      return decCmp(readNumber(a, 0), readNumber(b, 0)) === 0;
    } catch (e) {
      /* node:coverage ignore next 2 */
      if (!isCatch(e)) throw e;
      return a === b;
    }
  }
  return a === b;
}

type Event = [kind: 'A' | 'D' | 'C' | 'U', key: string[], ra: readonly string[] | null, rb: readonly string[] | null, changed: number[]];

function deltaOf(before: Table, after: Table, spec: string): [Event[], number[]] {
  const [key, cols, header, dupkey, trim, num] = deltaSpec(spec);
  const A = loadKeyed(before, key, header, dupkey, trim, 'before');
  const B = loadKeyed(after, key, header, dupkey, trim, 'after');
  const w = Math.max(width(before), width(after));
  let cmpCols: number[];
  if (cols !== null) {
    cmpCols = cols;
  } else {
    cmpCols = [];
    for (let c = 1; c <= w; c++) if (!key.includes(c)) cmpCols.push(c);
  }
  const events: Event[] = [];
  let i = 0;
  let j = 0;
  while (i < A.length || j < B.length) {
    if (j >= B.length || (i < A.length && cmpTuple(A[i]![0], B[j]![0]) < 0)) {
      events.push(['D', A[i]![0], A[i]![1], null, []]);
      i += 1;
    } else if (i >= A.length || cmpTuple(B[j]![0], A[i]![0]) < 0) {
      events.push(['A', B[j]![0], null, B[j]![1], []]);
      j += 1;
    } else {
      const ra = A[i]![1];
      const rb = B[j]![1];
      const ch = cmpCols.filter((c) => !cellsEqual(cell(ra, c), cell(rb, c), trim, num.includes(c)));
      events.push([ch.length > 0 ? 'C' : 'U', A[i]![0], ra, rb, ch]);
      i += 1;
      j += 1;
    }
  }
  return [events, key];
}

/** 前後の表の差分（追加・変更・削除）の抽出（関数 id `delta.diff.*`） */
export class Diff {
  /** 前後の表の差分（追加・変更の列・削除） */
  static diff(before: Table, after: Table, spec: string): string[][] {
    try {
      const [events, key] = deltaOf(before, after, spec);
      const out: string[][] = [];
      for (const [kind, , ra, rb, ch] of events) {
        const src = rb !== null ? rb : ra!;
        const keycells = key.map((c) => cell(src, c));
        if (kind === 'A' || kind === 'D') {
          out.push([kind, '0', '', '', ...keycells]);
        } else if (kind === 'C') {
          for (const c of ch) out.push(['C', String(c), cell(ra!, c), cell(rb!, c), ...keycells]);
        }
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_DIFF_DIFF, [before, after, spec]);
    }
  }

  /** 追加された行 */
  static added(before: Table, after: Table, spec: string): string[][] {
    try {
      return deltaOf(before, after, spec)[0].filter((e) => e[0] === 'A').map((e) => [...e[3]!]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_DIFF_ADDED, [before, after, spec]);
    }
  }

  /** 削除された行 */
  static deleted(before: Table, after: Table, spec: string): string[][] {
    try {
      return deltaOf(before, after, spec)[0].filter((e) => e[0] === 'D').map((e) => [...e[2]!]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_DIFF_DELETED, [before, after, spec]);
    }
  }

  /** 変更された行（後の姿） */
  static changedRows(before: Table, after: Table, spec: string): string[][] {
    try {
      return deltaOf(before, after, spec)[0].filter((e) => e[0] === 'C').map((e) => [...e[3]!]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_DIFF_CHANGED_ROWS, [before, after, spec]);
    }
  }

  /** 追加・変更・削除・変更なしの件数 */
  static summary(before: Table, after: Table, spec: string): number[] {
    try {
      const n = { A: 0, C: 0, D: 0, U: 0 };
      for (const e of deltaOf(before, after, spec)[0]) n[e[0]] += 1;
      return [n.A, n.C, n.D, n.U];
    } catch (err) {
      throw lookAt(err, ec.LOOK_DIFF_SUMMARY, [before, after, spec]);
    }
  }

  /** 列ごとの変更の件数 */
  static changedColumns(before: Table, after: Table, spec: string): string[][] {
    try {
      const cnt = new Map<number, number>();
      for (const e of deltaOf(before, after, spec)[0]) for (const c of e[4]) cnt.set(c, (cnt.get(c) ?? 0) + 1);
      return [...cnt.keys()].sort((a, b) => a - b).map((c) => [String(c), String(cnt.get(c)!)]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_DIFF_CHANGED_COLUMNS, [before, after, spec]);
    }
  }

  /** 前後で差分が無いか */
  static isSame(before: Table, after: Table, spec: string): boolean {
    try {
      return deltaOf(before, after, spec)[0].every((e) => e[0] === 'U');
    } catch (err) {
      throw lookAt(err, ec.LOOK_DIFF_IS_SAME, [before, after, spec]);
    }
  }
}
