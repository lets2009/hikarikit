// 拡充の新しいモジュールの正解表（見出し fn・a〜h・expected。値は実行役の書き方のまま）を、実行役と同じ読み方で全件照合する部品。
// 手本は Python 版 python/tests/vectors.py の wire_rows・wire_arg・wire_value・check_wire。
// 引数の型は int・long・enum・string・bool・date・bytes・table・list:型（末尾の ? は省略可）。int・enum は number、long は bigint、
// date は 'YYYY-MM-DD' の文字列、table は string[][] で関数に渡す。
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { vectorsDir } from './vectors.js';

export interface WireRow {
  fn: string;
  args: string[];
  expected: string;
}

/** 実行役が引数の型として読めない（!PROTOCOL） */
export class ArgProtocol extends Error {
  readonly kind = 'PROTOCOL';
}

/** 形は合うが存在しない日・long の最小値など（!INVALID） */
export class ArgInvalid extends Error {
  readonly kind = 'INVALID';
}

/** 正解表の行を { fn, args（a〜h の文字列の並び。空の列も含む）, expected } にする */
export function wireRows(name: string): WireRow[] {
  const lines = readFileSync(resolve(vectorsDir(), name), 'utf8').split('\n');
  const out: WireRow[] = [];
  let header: string[] | null = null;
  for (let line of lines) {
    if (line.endsWith('\r')) line = line.slice(0, -1);
    if (line.startsWith('#') || (line === '' && header !== null)) continue;
    const cols = line.split('\t');
    if (header === null) {
      header = cols;
      continue;
    }
    const d = new Map<string, string>();
    header.forEach((h, i) => d.set(h, cols[i] ?? ''));
    const args: string[] = [];
    for (const c of 'abcdefgh') if (d.has(c)) args.push(d.get(c)!);
    out.push({ fn: d.get('fn') ?? '', args, expected: d.get('expected') ?? '' });
  }
  return out;
}

const ESC: Record<string, string> = { t: '\t', n: '\n', r: '\r', '\\': '\\' };
const CELL_ESC: Record<string, string> = { ';': ';', '|': '|', '\\': '\\', t: '\t', n: '\n', r: '\r' };

function unescapeWith(s: string, table: Record<string, string>): string {
  let out = '';
  for (let i = 0; i < s.length; i++) {
    const n = s[i + 1];
    if (s[i] === '\\' && n !== undefined && Object.prototype.hasOwnProperty.call(table, n)) {
      out += table[n];
      i++;
    } else {
      out += s[i];
    }
  }
  return out;
}

/** 「\」で始まる 2 文字を 1 つとして sep で区切る（要素の「\」はまだ外さない） */
function split(s: string, sep: string): string[] {
  const parts: string[] = [];
  let cur = '';
  for (let i = 0; i < s.length; i++) {
    if (s[i] === '\\' && i + 1 < s.length) {
      cur += s[i]! + s[i + 1]!;
      i++;
    } else if (s[i] === sep) {
      parts.push(cur);
      cur = '';
    } else {
      cur += s[i];
    }
  }
  parts.push(cur);
  return parts;
}

const INT_RE = /^-?[0-9]+$/;
const DATE_RE = /^[0-9]{4}-[0-9]{2}-[0-9]{2}$/;
const HEX_RE = /^(?:[0-9a-f]{2})*$/;

function validDate(s: string): boolean {
  const y = Number(s.slice(0, 4));
  const m = Number(s.slice(5, 7));
  const d = Number(s.slice(8, 10));
  if (y < 1 || m < 1 || m > 12 || d < 1) return false;
  const leap = (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;
  return d <= [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]!;
}

/** 実行役と同じ読み方で、型 t の引数の文字列を値にする */
export function wireArg(t0: string, s: string): unknown {
  let t = t0;
  if (t.endsWith('?')) {
    if (s === '!NULL') return null;
    t = t.slice(0, -1);
  }
  if (t.startsWith('list:')) {
    return s === '' ? [] : split(s, '|').map((x) => wireArg(t.slice(5), unescapeWith(x, CELL_ESC)));
  }
  switch (t) {
    case 'int':
    case 'enum':
    case 'long': {
      if (!INT_RE.test(s)) throw new ArgProtocol('整数ではありません: ' + s);
      const v = BigInt(s);
      const lim = t === 'long' ? 1n << 63n : 1n << 31n;
      if (v < -lim || v >= lim) throw new ArgProtocol('整数の範囲を超えています: ' + s);
      return t === 'long' ? v : Number(v);
    }
    case 'string':
      return unescapeWith(s, ESC);
    case 'bool':
      if (s !== 'true' && s !== 'false') throw new ArgProtocol('true / false ではありません: ' + s);
      return s === 'true';
    case 'date':
      if (!DATE_RE.test(s)) throw new ArgProtocol('日付ではありません: ' + s);
      if (!validDate(s)) throw new ArgInvalid('存在しない日付です: ' + s);
      return s;
    case 'bytes': {
      if (!HEX_RE.test(s)) throw new ArgProtocol('16 進（小文字・偶数桁）ではありません');
      const out = new Uint8Array(s.length / 2);
      for (let i = 0; i < out.length; i++) out[i] = parseInt(s.slice(2 * i, 2 * i + 2), 16);
      return out;
    }
    case 'table':
      return s === '' ? [] : split(s, ';').map((r) => split(r, '|').map((c) => unescapeWith(c, CELL_ESC)));
    default:
      throw new Error('知らない型: ' + t);
  }
}

function cellEscape(s: string): string {
  return s.replaceAll('\\', '\\\\').replaceAll(';', '\\;').replaceAll('|', '\\|').replaceAll('\t', '\\t')
    .replaceAll('\n', '\\n').replaceAll('\r', '\\r');
}

/** 戻り値を実行役の書き方にする */
export function wireValue(t: string, v: unknown): string {
  if (v === null || v === undefined) return '!NULL';
  if (t.startsWith('list:')) return (v as unknown[]).map((x) => wireValue(t.slice(5), x)).join('|');
  switch (t) {
    case 'int':
    case 'long':
    case 'enum':
      return String(v);
    case 'string':
      return (v as string).replaceAll('\\', '\\\\').replaceAll('\t', '\\t').replaceAll('\n', '\\n').replaceAll('\r', '\\r');
    case 'bool':
      return v ? 'true' : 'false';
    case 'date':
      return String(v);
    case 'bytes':
      return Array.from(v as Uint8Array, (b) => b.toString(16).padStart(2, '0')).join('');
    case 'table':
      return (v as unknown[][]).map((row) => row.map((c) => cellEscape(String(c))).join('|')).join(';');
    default:
      throw new Error('知らない型: ' + t);
  }
}

/** 関数の表の 1 行（実行役の表と同じ形）: [引数の型（空白区切り）, 戻り値の型, 関数] */
// eslint-disable-next-line @typescript-eslint/no-explicit-any
export type WireFn = [string, string, (...a: any[]) => unknown];

/** 引数の文字列 args を型 types で読み、fn を呼んで、実行役の書き方の答え（エラーは !RANGE・!INVALID@場所 など）を返す */
export function wireOutcome(types: string, ret: string, fn: WireFn[2], args: string[]): string {
  const ts = types === '' ? [] : types.split(' ');
  try {
    const vals = ts.map((t, i) => wireArg(t, args[i] ?? ''));
    if (ts.some((t, i) => t.replace('?', '') === 'long' && vals[i] === -(1n << 63n))) {
      throw new ArgInvalid('64 ビットの最小値は受けません'); // docs/boundary-rules.md §3.1（実行役と同じ）
    }
    return wireValue(ret, fn(...vals));
  } catch (e) {
    const kind = (e as { kind?: unknown } | null)?.kind;
    if (typeof kind !== 'string') throw e;
    const where = (e as { where?: unknown }).where;
    return '!' + kind + (typeof where === 'string' ? '@' + where : '');
  }
}

/**
 * fns（関数 id → [引数の型, 戻り値の型, 関数]。ts/runner の表と同じ形）を、正解表 tables の行で全件照合する。
 * どの関数にも minimum 行以上あること、正解表に fns に無い関数の行が無いことも確かめる（食い違いは list に溜める）。
 */
export function checkWire(tables: string[], fns: Record<string, WireFn>, minimum = 1): { count: number; list: string[] } {
  const byFn = new Map<string, WireRow[]>();
  for (const name of tables) {
    for (const r of wireRows(name)) {
      if (!byFn.has(r.fn)) byFn.set(r.fn, []);
      byFn.get(r.fn)!.push(r);
    }
  }
  const list: string[] = [];
  const extra = [...byFn.keys()].filter((k) => !(k in fns)).sort();
  if (extra.length > 0) list.push('正解表にあるのに照合していない関数: ' + extra.join(', '));
  let count = 0;
  for (const fid of Object.keys(fns).sort()) {
    const [types, ret, fn] = fns[fid]!;
    const rs = byFn.get(fid) ?? [];
    if (rs.length < minimum) list.push('正解表に行がありません: ' + fid);
    const n = types === '' ? 0 : types.split(' ').length;
    for (const r of rs) {
      const args = r.args.slice(0, n);
      while (args.length < n) args.push('');
      const got = wireOutcome(types, ret, fn, args);
      if (got !== r.expected) list.push(`${fid} ${JSON.stringify(args)}\n  期待=[${r.expected}]\n  結果=[${got}]`);
    }
    count += rs.length;
  }
  return { count, list };
}
