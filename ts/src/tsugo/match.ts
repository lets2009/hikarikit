/** 2 つの表の突合。仕様は 説明書_突合モジュール.md。浮動小数点は使わない（整数は bigint）。 */
import * as Nayose from '../nayose/nayose.js';
import { HikariKitTsugoError } from './error.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

export type MatchStatus = 'MATCH' | 'DIFF' | 'LEFT' | 'RIGHT' | 'BAD';

/** 結果の 1 行。left・right は件番号（1 始まり。無い側は 0）、columns は違った項目の番号（, でつなぐ）。 */
export interface MatchRow {
  readonly status: MatchStatus;
  readonly left: number;
  readonly right: number;
  readonly columns: string;
}

const KINDS = ['text', 'amount', 'date', 'number'];
const STATUSES: MatchStatus[] = ['MATCH', 'DIFF', 'LEFT', 'RIGHT', 'BAD'];
const COLS = /^([1-9][0-9]{0,8}):([1-9][0-9]{0,8})$/;
const TOL = /^(0|[1-9][0-9]{0,17})$/;
const NORM = /^(0|[1-9][0-9]{0,2})$/;
const INT = /^-?[0-9]{1,18}$/;
const DATE = /^([0-9]{4})-([0-9]{2})-([0-9]{2})$/;

interface Cmp {
  left: number;
  right: number;
  kind: string;
  tol: bigint;
}

interface Spec {
  keys: [number, number][];
  cmps: Cmp[];
  norm: number;
  best: boolean;
}

function parseSpec(spec: string): Spec {
  const seen = new Map<string, string>();
  for (const part of spec.split(';')) {
    const i = part.indexOf('=');
    if (i < 0) {
      throw new HikariKitTsugoError('spec は 名前=値 を ; でつなぐ', ec.SPEC_SYNTAX);
    }
    const name = part.slice(0, i);
    if (!['key', 'cmp', 'norm', 'match'].includes(name) || seen.has(name)) {
      throw new HikariKitTsugoError('spec の名前が不正です: ' + name, ec.BAD_SPEC_NAME);
    }
    seen.set(name, part.slice(i + 1));
  }
  const keyText = seen.get('key');
  if (keyText === undefined) {
    throw new HikariKitTsugoError('spec に key がありません', ec.MISSING_KEY);
  }
  const s: Spec = { keys: [], cmps: [], norm: 0, best: false };
  for (const x of keyText.split(',')) {
    const m = COLS.exec(x);
    if (!m) {
      throw new HikariKitTsugoError('key の列の組が不正です', ec.BAD_KEY);
    }
    s.keys.push([Number(m[1]), Number(m[2])]);
  }
  const cmpText = seen.get('cmp');
  if (cmpText !== undefined) {
    for (const x of cmpText.split(',')) {
      const f = x.split(':');
      if (f.length !== 4 || !KINDS.includes(f[2]!) || !TOL.test(f[3]!)) {
        throw new HikariKitTsugoError('cmp の項目が不正です', ec.BAD_CMP);
      }
      const m = COLS.exec(f[0] + ':' + f[1]);
      if (!m) {
        throw new HikariKitTsugoError('cmp の列の組が不正です', ec.BAD_CMP);
      }
      const tol = BigInt(f[3]!);
      if ((f[2] === 'text' || f[2] === 'number') && tol !== 0n) {
        throw new HikariKitTsugoError('text・number の許容は 0', ec.BAD_CMP);
      }
      s.cmps.push({ left: Number(m[1]), right: Number(m[2]), kind: f[2]!, tol });
    }
  }
  const normText = seen.get('norm');
  if (normText !== undefined) {
    if (!NORM.test(normText) || Number(normText) > 255) {
      throw new HikariKitTsugoError('norm は 0〜255', ec.BAD_NORM);
    }
    s.norm = Number(normText);
  }
  const match = seen.get('match') ?? 'order';
  if (match !== 'order' && match !== 'best') {
    throw new HikariKitTsugoError('match は order か best', ec.BAD_MATCH_MODE);
  }
  s.best = match === 'best';
  return s;
}

/** 整数に読めればその値、読めなければ null。 */
function readInt(s: string): bigint | null {
  return INT.test(s) ? BigInt(s) : null;
}

/** 暦の日付 → 通し日数（グレゴリオ暦）。 */
function daysFromCivil(y0: number, m: number, d: number): number {
  const y = m <= 2 ? y0 - 1 : y0;
  const era = Math.floor(y / 400);
  const yoe = y - era * 400;
  const doy = Math.floor((153 * (m > 2 ? m - 3 : m + 9) + 2) / 5) + d - 1;
  const doe = yoe * 365 + Math.floor(yoe / 4) - Math.floor(yoe / 100) + doy;
  return era * 146097 + doe - 719468;
}

/** YYYY-MM-DD（暦として正しいもの。年は 0001〜9999）→ 通し日数。読めなければ null。 */
function readDate(s: string): bigint | null {
  const m = DATE.exec(s);
  if (!m) {
    return null;
  }
  const y = Number(m[1]);
  const mo = Number(m[2]);
  const d = Number(m[3]);
  if (y < 1 || mo < 1 || mo > 12) {
    return null;
  }
  const leap = (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;
  const dim = [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  if (d < 1 || d > dim[mo - 1]!) {
    return null;
  }
  return BigInt(daysFromCivil(y, mo, d));
}

function cell(row: readonly string[], c: number): string {
  return c <= row.length ? row[c - 1]! : '';
}

function nz(s: string, norm: number): string {
  return norm !== 0 ? Nayose.normalizeText(s, norm) : s;
}

/** キー（空があれば null）。区切りの混同を避けるため JSON にする。 */
function keyOf(row: readonly string[], sp: Spec, side: 0 | 1): string | null {
  const v: string[] = [];
  for (const k of sp.keys) {
    const c = nz(cell(row, k[side]), sp.norm);
    if (c === '') {
      return null;
    }
    v.push(c);
  }
  return JSON.stringify(v);
}

interface Eval {
  status: MatchStatus;
  cols: number[];
  cost: number;
  left: number;
  right: number;
}

function evaluate(lrow: readonly string[], rrow: readonly string[], sp: Spec, li: number, ri: number): Eval {
  const bad: number[] = [];
  const diff: number[] = [];
  let n = 0;
  for (const c of sp.cmps) {
    n++;
    const a = cell(lrow, c.left);
    const b = cell(rrow, c.right);
    if (c.kind === 'text') {
      if (nz(a, sp.norm) !== nz(b, sp.norm)) {
        diff.push(n);
      }
      continue;
    }
    const x = c.kind === 'date' ? readDate(a) : readInt(a);
    const y = c.kind === 'date' ? readDate(b) : readInt(b);
    if (x === null || y === null) {
      bad.push(n);
    } else if ((x > y ? x - y : y - x) > c.tol) {
      diff.push(n);
    }
  }
  if (bad.length > 0) {
    return { status: 'BAD', cols: bad, cost: bad.length + diff.length, left: li, right: ri };
  }
  if (diff.length > 0) {
    return { status: 'DIFF', cols: diff, cost: diff.length, left: li, right: ri };
  }
  return { status: 'MATCH', cols: [], cost: 0, left: li, right: ri };
}

/**
 * left・right（文字列の表）を spec に従って突き合わせる。
 *
 * @throws HikariKitTsugoError spec が不正、列の番号が表の幅を超えるとき
 */
export function reconcile(
  left: readonly (readonly string[])[],
  right: readonly (readonly string[])[],
  spec: string,
): MatchRow[] {
  try {
    const sp = parseSpec(spec);
    const tables = [left, right];
    for (const side of [0, 1] as const) {
      const tbl = tables[side]!;
      if (tbl.length === 0) {
        continue;
      }
      let width = 0;
      for (const r of tbl) {
        width = Math.max(width, r.length);
      }
      for (const k of sp.keys) {
        if (k[side] > width) {
          throw new HikariKitTsugoError('列の番号が表の幅を超えています', ec.COLUMN_BEYOND_WIDTH);
        }
      }
      for (const c of sp.cmps) {
        if ((side === 0 ? c.left : c.right) > width) {
          throw new HikariKitTsugoError('列の番号が表の幅を超えています', ec.COLUMN_BEYOND_WIDTH);
        }
      }
    }
    const lkeys: (string | null)[] = [];
    const rkeys: (string | null)[] = [];
    const lby = new Map<string, number[]>();
    const rby = new Map<string, number[]>();
    const push = (m: Map<string, number[]>, k: string, v: number): void => {
      const a = m.get(k);
      if (a) {
        a.push(v);
      } else {
        m.set(k, [v]);
      }
    };
    left.forEach((row, i) => {
      const k = keyOf(row, sp, 0);
      lkeys.push(k);
      if (k !== null) {
        push(lby, k, i + 1);
      }
    });
    right.forEach((row, j) => {
      const k = keyOf(row, sp, 1);
      rkeys.push(k);
      if (k !== null) {
        push(rby, k, j + 1);
      }
    });
    const pairs = new Map<number, Eval>();
    const usedRight = new Set<number>();
    for (const [key, ls] of lby) {
      const rs = rby.get(key);
      if (!rs) {
        continue;
      }
      const chosen: Eval[] = [];
      if (!sp.best) {
        for (let t = 0; t < Math.min(ls.length, rs.length); t++) {
          const l = ls[t]!;
          const r = rs[t]!;
          chosen.push(evaluate(left[l - 1]!, right[r - 1]!, sp, l, r));
        }
      } else {
        const all: Eval[] = [];
        for (const l of ls) {
          for (const r of rs) {
            all.push(evaluate(left[l - 1]!, right[r - 1]!, sp, l, r));
          }
        }
        all.sort((a, b) => a.cost - b.cost || a.left - b.left || a.right - b.right);
        const ul = new Set<number>();
        const ur = new Set<number>();
        for (const ev of all) {
          if (!ul.has(ev.left) && !ur.has(ev.right)) {
            ul.add(ev.left);
            ur.add(ev.right);
            chosen.push(ev);
          }
        }
      }
      for (const ev of chosen) {
        pairs.set(ev.left, ev);
        usedRight.add(ev.right);
      }
    }
    const out: MatchRow[] = [];
    for (let i = 1; i <= left.length; i++) {
      const ev = pairs.get(i);
      if (lkeys[i - 1] === null) {
        out.push({ status: 'BAD', left: i, right: 0, columns: '' });
      } else if (ev) {
        out.push({ status: ev.status, left: i, right: ev.right, columns: ev.cols.join(',') });
      } else {
        out.push({ status: 'LEFT', left: i, right: 0, columns: '' });
      }
    }
    for (let j = 1; j <= right.length; j++) {
      if (rkeys[j - 1] === null) {
        out.push({ status: 'BAD', left: 0, right: j, columns: '' });
      } else if (!usedRight.has(j)) {
        out.push({ status: 'RIGHT', left: 0, right: j, columns: '' });
      }
    }
    return out;
  } catch (err) {
    throw lookAt(err, ec.LOOK_MATCH_RECONCILE, [left, right, spec]);
  }
}

/**
 * 結果を数えて `MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数` にする。
 *
 * @throws HikariKitTsugoError 知らない状態があるとき
 */
export function summary(result: readonly { readonly status: string }[]): string {
  try {
    const counts = STATUSES.map(() => 0);
    for (const r of result) {
      const i = (STATUSES as string[]).indexOf(r.status);
      if (i < 0) {
        throw new HikariKitTsugoError('状態が不正です', ec.BAD_STATUS);
      }
      counts[i]!++;
    }
    return STATUSES.map((s, i) => s + ' ' + counts[i]).join('|');
  } catch (err) {
    throw lookAt(err, ec.LOOK_MATCH_SUMMARY, [result]);
  }
}
