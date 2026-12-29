// hiercode.code: 階層コード。コードの定義は spec（widths・sep・pad・chars）。手本は Python 版 hikarikit/hiercode/code.py。
import { HikariKitError, invalid, parseSpec, rangeError, specInt } from '../bizcore/index.js';
import { needList, needRows } from '../bizcore/scaled.js';
import { load } from '../tree/load.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

const SEPS = ['', '-', '.', '/', '_', ':'];
const HC_KNOWN = ['widths', 'sep', 'pad', 'chars'];
const LEVEL_MAX = 8;
const WIDTH_MAX = 6;
const TOTAL_MAX = 24;
const ALNUM = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

interface Cfg {
  w: number[];
  sep: string;
  pad: number;
  alnum: boolean;
  K: number;
}

function cfgOf(spec: string): Cfg {
  const sp = parseSpec(spec, HC_KNOWN, ['widths']);
  const ws = sp.get('widths')!.split(',');
  if (!ws.every((w) => w.length === 1 && w >= '0' && w <= '9') || ws.length > LEVEL_MAX) {
    throw invalid('widths', 'widths の書き方が不正です', ec.BAD_WIDTHS);
  }
  const w = ws.map((x) => Number(x));
  let sum = 0;
  for (const x of w) sum += x;
  if (Math.min(...w) < 1 || Math.max(...w) > WIDTH_MAX || sum > TOTAL_MAX) {
    throw invalid('widths', 'widths の範囲が不正です', ec.BAD_WIDTHS);
  }
  const sep = sp.get('sep') ?? '';
  if (!SEPS.includes(sep)) throw invalid('sep', 'sep が不正です', ec.BAD_SEP);
  const pad = Number(specInt(sp, 'pad', { lo: 0n, hi: 1n, default: 0n }));
  const ch = sp.get('chars') ?? 'digit';
  if (ch !== 'digit' && ch !== 'alnum') throw invalid('chars', 'chars は digit か alnum です', ec.BAD_CHARS);
  return { w, sep, pad, alnum: ch === 'alnum', K: w.length };
}

function okseg(s: string, w: number, c: Cfg): boolean {
  const cs = Array.from(s);
  if (cs.length !== w) return false;
  for (const ch of cs) {
    if (c.alnum) {
      if (!ALNUM.includes(ch)) return false;
    } else if (!(ch >= '0' && ch <= '9')) {
      return false;
    }
  }
  return true;
}

/** コード → 段ごとの文字列のリスト。誤りは !INVALID。 */
function parseCode(code: string, c: Cfg): string[] {
  if (code === '') throw invalid(null, 'コードが空です', ec.CODE_EMPTY);
  let parts: string[];
  if (c.sep !== '') {
    parts = code.split(c.sep);
  } else {
    const cps = Array.from(code);
    const n = cps.length;
    let tot = 0;
    const cuts: number[] = [];
    for (const w of c.w) {
      tot += w;
      cuts.push(tot);
    }
    let L: number;
    if (c.pad === 1) {
      if (n !== tot) throw invalid(null, 'コードの長さが不正です', ec.BAD_CODE_LENGTH);
      L = c.K;
    } else {
      if (!cuts.includes(n)) throw invalid(null, 'コードの長さが不正です', ec.BAD_CODE_LENGTH);
      L = cuts.indexOf(n) + 1;
    }
    parts = [];
    let pos = 0;
    for (let i = 0; i < L; i++) {
      parts.push(cps.slice(pos, pos + c.w[i]!).join(''));
      pos += c.w[i]!;
    }
  }
  if (c.pad === 1) {
    if (parts.length !== c.K) throw invalid(null, '段の数が不正です', ec.BAD_LEVEL_COUNT);
  } else if (parts.length > c.K) {
    throw invalid(null, '段の数が不正です', ec.BAD_LEVEL_COUNT);
  }
  for (let i = 0; i < parts.length; i++) {
    if (!okseg(parts[i]!, c.w[i]!, c)) throw invalid(null, '段の書き方が不正です', ec.BAD_SEGMENT);
  }
  const zero = c.w.map((w) => '0'.repeat(w));
  const segs = [...parts];
  if (c.pad === 1) {
    while (segs.length > 0 && segs[segs.length - 1] === zero[segs.length - 1]) segs.pop();
  }
  if (segs.length === 0) throw invalid(null, 'コードが全部 0 です', ec.ZERO_SEGMENT);
  for (let i = 0; i < segs.length; i++) {
    if (segs[i] === zero[i]) throw invalid(null, '段が 0 です', ec.ZERO_SEGMENT);
  }
  return segs;
}

function fmtCode(segs: readonly string[], c: Cfg): string {
  const parts = [...segs];
  if (c.pad === 1) {
    for (let i = parts.length; i < c.K; i++) parts.push('0'.repeat(c.w[i]!));
  }
  return parts.join(c.sep);
}

function segval(s: string, c: Cfg): number {
  if (!c.alnum) return Number(s);
  let v = 0;
  for (const ch of s) v = v * 36 + ALNUM.indexOf(ch);
  return v;
}

function segstr(v: number, w: number, c: Cfg): string {
  let s: string;
  if (c.alnum) {
    const digs: string[] = [];
    let x = v;
    while (x > 0) {
      digs.push(ALNUM[x % 36]!);
      x = Math.floor(x / 36);
    }
    s = digs.reverse().join('');
  } else {
    s = String(v);
  }
  if (s.length > w) throw rangeError('段の桁数に入りません', ec.SEGMENT_OVERFLOW);
  return s.padStart(w, '0');
}

/** 段のリストの大小（Python のリストの比べ方。段は ASCII の文字だけ） */
function cmpSegs(a: readonly string[], b: readonly string[]): number {
  const n = Math.min(a.length, b.length);
  for (let i = 0; i < n; i++) {
    if (a[i]! !== b[i]!) return a[i]! < b[i]! ? -1 : 1;
  }
  return a.length - b.length;
}

/** 階層コード（hiercode.code.*）。 */
export class HierCode {
  static validate(code: string, spec: string): boolean {
    try {
      const c = cfgOf(spec);
      try {
        parseCode(code, c);
        return true;
      } catch (e) {
        /* node:coverage ignore next 4 */
        if (e instanceof HikariKitError && e.kind === 'INVALID' && e.where === null) return false;
        throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
      }
    } catch (err) {
      throw lookAt(err, ec.LOOK_CODE_VALIDATE, [code, spec]);
    }
  }

  static level(code: string, spec: string): number {
    try {
      const c = cfgOf(spec);
      return parseCode(code, c).length;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CODE_LEVEL, [code, spec]);
    }
  }

  static segments(code: string, spec: string): string[] {
    try {
      const c = cfgOf(spec);
      return parseCode(code, c);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CODE_SEGMENTS, [code, spec]);
    }
  }

  static join(segments: string[], spec: string): string {
    try {
      const c = cfgOf(spec);
      const segs = needList(segments);
      if (segs.length === 0 || segs.length > c.K) throw invalid(null, '段の数が不正です', ec.BAD_LEVEL_COUNT);
      for (let i = 0; i < segs.length; i++) {
        if (!okseg(segs[i]!, c.w[i]!, c) || segs[i] === '0'.repeat(c.w[i]!)) throw invalid(null, '段の書き方が不正です', ec.BAD_SEGMENT);
      }
      return fmtCode(segs, c);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CODE_JOIN, [segments, spec]);
    }
  }

  static parent(code: string, spec: string): string | null {
    try {
      const c = cfgOf(spec);
      const segs = parseCode(code, c);
      if (segs.length === 1) return null;
      return fmtCode(segs.slice(0, -1), c);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CODE_PARENT, [code, spec]);
    }
  }

  static ancestors(code: string, spec: string): string[] {
    try {
      const c = cfgOf(spec);
      const segs = parseCode(code, c);
      const out: string[] = [];
      for (let k = segs.length - 1; k > 0; k--) out.push(fmtCode(segs.slice(0, k), c));
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CODE_ANCESTORS, [code, spec]);
    }
  }

  static isAncestor(a: string, b: string, spec: string): boolean {
    try {
      const c = cfgOf(spec);
      const sa = parseCode(a, c);
      const sb = parseCode(b, c);
      return sa.length < sb.length && cmpSegs(sb.slice(0, sa.length), sa) === 0;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CODE_IS_ANCESTOR, [a, b, spec]);
    }
  }

  static sort(codes: string[], spec: string): string[] {
    try {
      const c = cfgOf(spec);
      const cs = needList(codes);
      const keyed = cs.map((x, i): [string[], number, string] => [parseCode(x, c), i, x]);
      keyed.sort((p, q) => cmpSegs(p[0], q[0]) || p[1] - q[1]);
      return keyed.map((t) => t[2]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CODE_SORT, [codes, spec]);
    }
  }

  static toTable(codes: string[], spec: string): string[][] {
    try {
      const c = cfgOf(spec);
      const cs = needList(codes);
      const out: string[][] = [];
      for (const x of cs) {
        const segs = parseCode(x, c);
        out.push([x, segs.length > 1 ? fmtCode(segs.slice(0, -1), c) : '']);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CODE_TO_TABLE, [codes, spec]);
    }
  }

  static fromTable(table: string[][], spec: string): string[][] {
    try {
      const c = cfgOf(spec);
      const t = load(needRows(table));
      const out: string[][] = [];
      const stack: [string, number, string[]][] = [];
      for (let i = t.roots.length - 1; i >= 0; i--) stack.push([t.roots[i]!, i + 1, []]);
      while (stack.length > 0) {
        const [k, no, psegs] = stack.pop()!;
        const L = psegs.length + 1;
        if (L > c.K) throw rangeError('段の数が多すぎます', ec.TOO_MANY_LEVELS);
        const segs = [...psegs, segstr(no, c.w[L - 1]!, c)];
        out.push([k, fmtCode(segs, c)]);
        const ch = t.kids.get(k)!;
        for (let i = ch.length - 1; i >= 0; i--) stack.push([ch[i]!, i + 1, segs]);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CODE_FROM_TABLE, [table, spec]);
    }
  }

  static nextSibling(codes: string[], parent: string, spec: string, fill: number): string {
    try {
      const c = cfgOf(spec);
      if (fill < 0 || fill > 1) throw invalid(null, 'fill は 0 か 1 です', com.BAD_ENUM);
      const cs = needList(codes).map((x) => parseCode(x, c));
      const psegs = parent === '' ? [] : parseCode(parent, c);
      const L = psegs.length + 1;
      if (L > c.K) throw rangeError('段の数が多すぎます', ec.TOO_MANY_LEVELS);
      const used = new Set<number>();
      for (const s of cs) {
        if (s.length === L && cmpSegs(s.slice(0, L - 1), psegs) === 0) used.add(segval(s[s.length - 1]!, c));
      }
      let v: number;
      if (fill === 0) {
        v = 1;
        for (const u of used) if (u + 1 > v) v = u + 1;
      } else {
        v = 1;
        while (used.has(v)) v += 1;
      }
      return fmtCode([...psegs, segstr(v, c.w[L - 1]!, c)], c);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CODE_NEXT_SIBLING, [codes, parent, spec, fill]);
    }
  }
}
