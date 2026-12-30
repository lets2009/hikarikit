/** 同一判定の共通部分（spec の読み取り・項目の比べ方・比べる組の選び方）。仕様は 説明書_同一判定モジュール.md。浮動小数点は使わない。 */
import * as Nayose from '../nayose/nayose.js';
import { HikariKitDoitsuError } from './error.js';
import * as ec from './error_codes.js';

const KINDS = ['exact', 'company', 'person', 'kana', 'address', 'phone', 'postal', 'similar'];
const COL = '[1-9][0-9]{0,8}';
const FIELD = new RegExp('^(' + COL + '):([a-z]+):([1-9][0-9]{0,3})$');
const BLOCK = new RegExp('^(' + COL + '):([a-z]+):([1-9][0-9]?)$');
const THRESHOLD = /^[1-9][0-9]{0,2}$/;
const MAX_PAIRS = /^[1-9][0-9]{0,7}$/;

const MAX_FIELDS = 100;
const MAX_BLOCKS = 10;
const MAX_WEIGHT = 1000;
const MAX_BLOCK_LEN = 20;
const MAX_PAIRS_LIMIT = 10000000;
const DEFAULT_THRESHOLD = 80;
const DEFAULT_MAX_PAIRS = 1000000;

/** 比べる項目（列は 1 始まり）。 */
export interface Field {
  readonly col: number;
  readonly kind: string;
  readonly weight: number;
}

/** 読み取った spec。 */
export interface Spec {
  readonly fields: Field[];
  readonly threshold: number;
  readonly block: Field[]; // weight は長さ
  readonly maxPairs: number;
}

const bad = (msg: string, errorCode: string | null = null): HikariKitDoitsuError => new HikariKitDoitsuError(msg, errorCode);

export function parseSpec(spec: string, allowed: string[]): Spec {
  const seen = new Map<string, string>();
  for (const part of spec.split(';')) {
    const i = part.indexOf('=');
    if (i < 0) throw bad('spec は 名前=値 を ; でつなぐ', ec.SPEC_SYNTAX);
    const name = part.slice(0, i);
    if (!allowed.includes(name) || seen.has(name)) throw bad('spec の名前が不正です: ' + name, ec.BAD_SPEC_NAME);
    seen.set(name, part.slice(i + 1));
  }
  const fv = seen.get('fields');
  if (fv === undefined) throw bad('spec に fields がありません', ec.MISSING_FIELDS);
  const fields: Field[] = [];
  for (const x of fv.split(',')) {
    const m = FIELD.exec(x);
    if (!m || !KINDS.includes(m[2]!) || Number(m[3]) > MAX_WEIGHT) throw bad('fields は 列:種類:重み を , でつなぐ', ec.BAD_FIELDS);
    fields.push({ col: Number(m[1]), kind: m[2]!, weight: Number(m[3]) });
  }
  if (fields.length > MAX_FIELDS) throw bad('fields が多すぎます', ec.TOO_MANY_FIELDS);
  let threshold = DEFAULT_THRESHOLD;
  const block: Field[] = [];
  let maxPairs = DEFAULT_MAX_PAIRS;
  const tv = seen.get('threshold');
  if (tv !== undefined) {
    if (!THRESHOLD.test(tv) || Number(tv) > 100) throw bad('threshold は 1〜100', ec.BAD_THRESHOLD);
    threshold = Number(tv);
  }
  const bv = seen.get('block');
  if (bv !== undefined) {
    for (const x of bv.split(',')) {
      const m = BLOCK.exec(x);
      if (!m || !KINDS.includes(m[2]!) || Number(m[3]) > MAX_BLOCK_LEN) throw bad('block は 列:種類:長さ を , でつなぐ', ec.BAD_BLOCK);
      block.push({ col: Number(m[1]), kind: m[2]!, weight: Number(m[3]) });
    }
    if (block.length > MAX_BLOCKS) throw bad('block が多すぎます', ec.TOO_MANY_BLOCKS);
  }
  const mv = seen.get('max_pairs');
  if (mv !== undefined) {
    if (!MAX_PAIRS.test(mv) || Number(mv) > MAX_PAIRS_LIMIT) throw bad('max_pairs は 1〜10000000', ec.BAD_MAX_PAIRS);
    maxPairs = Number(mv);
  }
  return { fields, threshold, block, maxPairs };
}

function digits(s: string): string {
  let out = '';
  for (const c of s) {
    const cp = c.codePointAt(0)!;
    if (cp >= 0xff10 && cp <= 0xff19) out += String.fromCharCode(cp - 0xfee0);
    else if (cp >= 0x30 && cp <= 0x39) out += c;
  }
  return out;
}

function normalize(kind: string, v: string): string {
  switch (kind) {
    case 'exact':
      return v;
    case 'company':
      return Nayose.normalizeCompany(v, Nayose.STANDARD, Nayose.CORP_REMOVE);
    case 'person':
      return Nayose.normalizePerson(v, Nayose.STANDARD);
    case 'kana':
      return Nayose.normalizeKana(v, Nayose.LOOSE);
    case 'address':
      return Nayose.normalizeAddress(v, Nayose.STANDARD);
    case 'similar':
      return Nayose.normalizeText(v, Nayose.STANDARD);
    case 'phone': {
      let d = digits(v);
      const t = v.replace(/^[ 　]+/, '');
      if ((t.startsWith('+') || t.startsWith('＋')) && d.startsWith('81')) d = '0' + d.slice(2);
      return d;
    }
    default: {
      const d = digits(v);
      return d.length === 7 ? d : '';
    }
  }
}

/** レーベンシュタイン距離（コードポイント単位）。 */
function lev(x: string[], y: string[]): number {
  let a = x;
  let b = y;
  if (a.length < b.length) [a, b] = [b, a];
  let prev = Array.from({ length: b.length + 1 }, (_, i) => i);
  for (let i = 1; i <= a.length; i++) {
    const cur = new Array<number>(b.length + 1).fill(0);
    cur[0] = i;
    const ca = a[i - 1];
    for (let j = 1; j <= b.length; j++) {
      const cost = ca === b[j - 1] ? 0 : 1;
      cur[j] = Math.min(prev[j]! + 1, cur[j - 1]! + 1, prev[j - 1]! + cost);
    }
    prev = cur;
  }
  return prev[b.length]!;
}

function similar(a: string, b: string): number {
  const x = Array.from(a);
  const y = Array.from(b);
  const n = Math.max(x.length, y.length);
  return Math.floor((100 * (n - lev(x, y))) / n);
}

function splitDigit(s: string): [string, string] {
  const m = /[0-9]/.exec(s);
  return m ? [s.slice(0, m.index), s.slice(m.index)] : [s, ''];
}

function points(kind: string, a: string, b: string): number {
  switch (kind) {
    case 'exact':
      return a === b ? 100 : 0;
    case 'phone':
      if (a === b) return 100;
      return a.length >= 4 && b.length >= 4 && a.slice(-4) === b.slice(-4) ? 30 : 0;
    case 'postal':
      if (a === b) return 100;
      return a.slice(0, 3) === b.slice(0, 3) ? 30 : 0;
    case 'address': {
      if (a === b) return 100;
      const [pa, ta] = splitDigit(a);
      const [pb, tb] = splitDigit(b);
      if ((ta === '' && tb === '') || ta === tb) return similar(a, b);
      return pa === pb ? 50 : 0;
    }
    default:
      return similar(a, b);
  }
}

export function cell(row: readonly string[], col: number): string {
  return col <= row.length ? row[col - 1]! : '';
}

export function normRow(row: readonly string[], fields: Field[]): string[] {
  return fields.map((f) => normalize(f.kind, cell(row, f.col)));
}

/** 点数と項目ごとの点（null は比べなかった項目）。 */
export function score(na: string[], nb: string[], fields: Field[]): { score: number; per: (number | null)[] } {
  let total = 0;
  let wsum = 0;
  const per: (number | null)[] = [];
  fields.forEach((f, i) => {
    const x = na[i]!;
    const y = nb[i]!;
    if (x === '' || y === '') {
      per.push(null);
      return;
    }
    const p = points(f.kind, x, y);
    per.push(p);
    total += p * f.weight;
    wsum += f.weight;
  });
  return { score: wsum ? Math.floor(total / wsum) : 0, per };
}

export function fmtPer(fields: Field[], per: (number | null)[]): string {
  return fields.map((f, i) => f.col + ':' + (per[i] === null ? '-' : per[i])).join(',');
}

function blockKey(kind: string, v: string, n: number): string | null {
  const nv = normalize(kind, v);
  if (nv === '') return null;
  if (kind === 'phone') return nv.length > n ? nv.slice(-n) : nv;
  const cps = Array.from(nv);
  return cps.length > n ? cps.slice(0, n).join('') : nv;
}

function candidates(rows: readonly (readonly string[])[], sp: Spec): [number, number][] {
  const n = rows.length;
  if (sp.block.length === 0) {
    if ((n * (n - 1)) / 2 > sp.maxPairs) throw bad('比べる組の数が max_pairs を超えています', ec.TOO_MANY_PAIRS);
    const out: [number, number][] = [];
    for (let i = 0; i < n; i++) for (let j = i + 1; j < n; j++) out.push([i, j]);
    return out;
  }
  const seen = new Set<number>();
  for (const b of sp.block) {
    const buckets = new Map<string, number[]>();
    rows.forEach((r, i) => {
      const k = blockKey(b.kind, cell(r, b.col), b.weight);
      if (k === null) return;
      const l = buckets.get(k);
      if (l) l.push(i);
      else buckets.set(k, [i]);
    });
    for (const idx of buckets.values()) {
      for (let x = 0; x < idx.length; x++) {
        for (let y = x + 1; y < idx.length; y++) {
          seen.add(idx[x]! * n + idx[y]!);
          if (seen.size > sp.maxPairs) throw bad('比べる組の数が max_pairs を超えています', ec.TOO_MANY_PAIRS);
        }
      }
    }
  }
  return [...seen].sort((p, q) => p - q).map((k) => [Math.floor(k / n), k % n] as [number, number]);
}

export interface Edge {
  readonly i: number;
  readonly j: number;
  readonly score: number;
  readonly per: (number | null)[];
}

export function prepare(rows: readonly (readonly string[])[], spec: string): { sp: Spec; norms: string[][]; edges: Edge[] } {
  const sp = parseSpec(spec, ['fields', 'threshold', 'block', 'max_pairs']);
  if (rows.length > 0) {
    const w = Math.max(...rows.map((r) => r.length));
    if ([...sp.fields, ...sp.block].some((f) => f.col > w)) throw bad('列の番号が表の幅を超えています', ec.COLUMN_BEYOND_WIDTH);
  }
  const norms = rows.map((r) => normRow(r, sp.fields));
  const edges: Edge[] = [];
  for (const [i, j] of candidates(rows, sp)) {
    const r = score(norms[i]!, norms[j]!, sp.fields);
    if (r.score >= sp.threshold) edges.push({ i, j, score: r.score, per: r.per });
  }
  return { sp, norms, edges };
}
