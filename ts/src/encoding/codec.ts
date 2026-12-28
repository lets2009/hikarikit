// 1 バイト・2 バイト＋シフトの表で変換する部品（EBCDIC と利用者の変換表で共通）。浮動小数点・言語の文字コードの機能は使わない。
import { invalid, rangeError } from '../bizcore/index.js';
import { EBCDIC_TEXT } from './tables.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';

/** 「代わりの文字」（?） */
const SUBCHAR = 0x3f;
const FFFD = '�';
/** 利用者の変換表の項目数の上限 */
const MAX_TABLE = 100000;

/** [バイト（か 2 バイトのコード）, 文字の並び（コードポイント）, 印]。印は 0 往復・1 Unicode→バイトだけ・3 バイト→Unicode だけ */
export type Entry = readonly [number, readonly number[], number];

const keyOf = (cps: readonly number[]): string => cps.join(',');

export function cpsToString(cps: readonly number[]): string {
  let s = '';
  for (const c of cps) s += String.fromCodePoint(c);
  return s;
}

/** 文字列をコードポイントの並びにする（孤立サロゲートはその値の 1 文字） */
export function toCps(s: string): number[] {
  const out: number[] = [];
  for (const c of s) out.push(c.codePointAt(0)!);
  return out;
}

/** 表で変換する。so・si は null（シフトなし）か 1 バイト */
export class Codec {
  readonly stateful: boolean;
  private readonly sdec = new Map<number, readonly number[]>();
  private readonly senc = new Map<string, [number, number]>();
  private readonly ddec = new Map<number, readonly number[]>();
  private readonly denc = new Map<string, [number, number]>();
  private readonly maxseq: number;
  private readonly leads = new Set<number>();

  constructor(sentries: readonly Entry[], dentries: readonly Entry[], readonly so: number | null, readonly si: number | null) {
    this.stateful = so !== null;
    for (const [b, cps, flag] of sentries) {
      if ((flag === 0 || flag === 3) && !this.sdec.has(b)) this.sdec.set(b, cps);
      if (flag === 0 || flag === 1) Codec.put(this.senc, cps, b, flag);
    }
    for (const [code, cps, flag] of dentries) {
      if ((flag === 0 || flag === 3) && !this.ddec.has(code)) this.ddec.set(code, cps);
      if (flag === 0 || flag === 1) Codec.put(this.denc, cps, code, flag);
    }
    let m = 1;
    for (const k of this.senc.keys()) m = Math.max(m, k.split(',').length);
    for (const k of this.denc.keys()) m = Math.max(m, k.split(',').length);
    this.maxseq = m;
    for (const c of this.ddec.keys()) this.leads.add(c >> 8);
  }

  private static put(enc: Map<string, [number, number]>, cps: readonly number[], code: number, flag: number): void {
    const k = keyOf(cps);
    const old = enc.get(k);
    if (old === undefined || (flag === 0 && old[1] !== 0) || (flag === old[1] && code < old[0])) enc.set(k, [code, flag]);
  }

  private encodeOne(key: string): ['S' | 'D', number] | null {
    const v = this.senc.get(key);
    if (v !== undefined) return ['S', v[0]];
    const w = this.denc.get(key);
    if (w !== undefined) return ['D', w[0]];
    return null;
  }

  /** cps[i...] の先頭から変換できる最長の並び → [長さ, 種類, コード]。無ければ null */
  find(cps: readonly number[], i: number): [number, 'S' | 'D', number] | null {
    for (const length of this.maxseq >= 2 ? [2, 1] : [1]) {
      if (i + length <= cps.length) {
        const r = this.encodeOne(keyOf(cps.slice(i, i + length)));
        if (r !== null) return [length, r[0], r[1]];
      }
    }
    return null;
  }

  /** onError 0 エラー・1 代わりの文字（1 バイトの 3F）・2 読み飛ばす */
  encode(s: string, onError: number): Uint8Array {
    const cps = toCps(s);
    const out: number[] = [];
    let shifted = false;
    let i = 0;
    while (i < cps.length) {
      const r = this.find(cps, i);
      if (r === null) {
        if (onError === 0) throw invalid(String(i), '変換できない文字があります', ec.CHAR_NOT_CONVERTIBLE);
        if (onError === 1) {
          if (shifted) {
            out.push(this.si!);
            shifted = false;
          }
          out.push(SUBCHAR);
        }
        i += 1;
        continue;
      }
      const [length, kind, code] = r;
      if (kind === 'S') {
        if (shifted) {
          out.push(this.si!);
          shifted = false;
        }
        out.push(code);
      } else {
        if (this.stateful && !shifted) {
          out.push(this.so!);
          shifted = true;
        }
        out.push(code >> 8, code & 0xff);
      }
      i += length;
    }
    if (shifted) out.push(this.si!);
    return Uint8Array.from(out);
  }

  /** onError 0 エラー・1 U+FFFD・2 読み飛ばす */
  decode(d: Uint8Array, onError: number): string {
    const out: string[] = [];
    let shifted = false;
    let i = 0;
    const n = d.length;
    const bad = (pos: number, length: number): number => {
      if (onError === 0) throw invalid(String(pos), '読めないバイトがあります', ec.BAD_BYTES);
      if (onError === 1) out.push(FFFD);
      return length;
    };
    while (i < n) {
      const b = d[i]!;
      if (this.stateful) {
        if (!shifted && b === this.so) {
          shifted = true;
          i += 1;
          continue;
        }
        if (b === this.si) {
          shifted = false;
          i += 1;
          continue;
        }
      }
      if (shifted || (!this.stateful && this.leads.has(b) && !this.sdec.has(b))) {
        if (i + 1 >= n) {
          i += bad(i, 1);
          continue;
        }
        const cps = this.ddec.get((b << 8) | d[i + 1]!);
        if (cps === undefined) {
          i += bad(i, 2);
        } else {
          out.push(cpsToString(cps));
          i += 2;
        }
        continue;
      }
      const cps = this.sdec.get(b);
      if (cps === undefined) i += bad(i, 1);
      else {
        out.push(cpsToString(cps));
        i += 1;
      }
    }
    if (shifted && onError === 0) throw invalid(String(n), '読めないバイトがあります', ec.BAD_BYTES);
    return out.join('');
  }
}

// ---------------------------------------------------------------- EBCDIC の表（tables.ts）
function parseCps(tok: string): number[] {
  return tok.split('+').map((x) => parseInt(x, 16));
}

interface EbcdicData {
  sb: Map<number, Entry[]>;
  db: Map<number, Map<number, Array<[number[], number]>>>;
  cc: Map<number, Record<string, string>>;
}

function buildEbcdic(): EbcdicData {
  // 1390 の行は 930 との差。同じコードの行は 930 の行を置き換える
  const sb = new Map<number, Entry[]>();
  const db = new Map<number, Map<number, Array<[number[], number]>>>();
  const cc = new Map<number, Record<string, string>>();
  let cur: [string, number] | null = null;
  let deltaSeen = new Set<number>();
  for (const line of EBCDIC_TEXT.split('\n')) {
    if (line === '' || line.startsWith('#')) continue;
    if (line.startsWith('[')) {
      const close = line.indexOf(']');
      const [kind, num] = line.slice(1, close).split(/ +/).slice(0, 2) as [string, string];
      const rest = line.slice(close + 1).split(/ +/).filter((x) => x !== '');
      cur = [kind, Number(num)];
      if (kind === 'sbcs') {
        sb.set(cur[1], []);
      } else if (kind === 'dbcs') {
        if (cur[1] === 930) {
          db.set(930, new Map());
        } else {
          const m = new Map<number, Array<[number[], number]>>();
          for (const [k, v] of db.get(930)!) m.set(k, [...v]);
          db.set(1390, m);
          deltaSeen = new Set();
        }
      } else {
        const rec: Record<string, string> = {};
        for (const x of rest) {
          const eq = x.indexOf('=');
          rec[x.slice(0, eq)] = x.slice(eq + 1);
        }
        cc.set(Number(num), rec);
      }
      continue;
    }
    if (cur![0] === 'sbcs') {
      const [a, b, f] = line.split(/ +/) as [string, string, string];
      sb.get(cur![1])!.push([parseInt(a, 16), parseCps(b), Number(f)]);
      continue;
    }
    const m = db.get(cur![1])!;
    if (line.startsWith('-')) {
      m.delete(parseInt(line.slice(1), 16));
      continue;
    }
    const [a, b, n, f] = line.split(/ +/) as [string, string, string, string];
    const code = parseInt(a, 16);
    const cps = parseCps(b);
    const cnt = Number(n);
    const flag = Number(f);
    for (let k = 0; k < cnt; k++) {
      const c = code + k;
      if (cur![1] === 1390 && !deltaSeen.has(c)) {
        deltaSeen.add(c);
        m.set(c, []);
      }
      let l = m.get(c);
      if (l === undefined) {
        l = [];
        m.set(c, l);
      }
      l.push([cps.map((x) => x + k), flag]);
    }
  }
  return { sb, db, cc };
}

export const CCSIDS = [37, 290, 930, 939, 1390, 1399];
let EB: EbcdicData | null = null;
const CODECS = new Map<number, Codec>();

/** CCSID の表（37・290・930・939・1390・1399 以外は !INVALID）。最初に使うときに表を読む */
export function ebcdicCodec(ccsid: number): Codec {
  if (!CCSIDS.includes(ccsid)) throw invalid(null, 'CCSID が不正です', com.BAD_ENUM);
  let c = CODECS.get(ccsid);
  if (c === undefined) {
    if (EB === null) EB = buildEbcdic();
    const spec = EB.cc.get(ccsid)!;
    const dn = spec['dbcs']!;
    const dent: Entry[] = [];
    if (dn !== '-') {
      for (const [code, lst] of EB.db.get(Number(dn))!) {
        for (const [cps, f] of lst) dent.push([code, cps, f]);
      }
    }
    c = new Codec(EB.sb.get(Number(spec['sbcs']))!, dent, dn !== '-' ? 0x0e : null, dn !== '-' ? 0x0f : null);
    CODECS.set(ccsid, c);
  }
  return c;
}

// ---------------------------------------------------------------- 利用者の表
const HEXDIGITS = '0123456789abcdefABCDEF';

function hexOf(tok: string, n: number): number | null {
  if (tok.length !== n) return null;
  for (const c of tok) if (!HEXDIGITS.includes(c)) return null;
  return parseInt(tok, 16);
}

const CUSTOM_CACHE = new Map<string, Codec>();

/** 利用者の変換表を Codec にする（同じ表の読み直しを省く記憶つき） */
export function parseCustom(table: string): Codec {
  let c = CUSTOM_CACHE.get(table);
  if (c === undefined) {
    c = parseCustomUncached(table);
    if (CUSTOM_CACHE.size > 16) CUSTOM_CACHE.clear();
    CUSTOM_CACHE.set(table, c);
  }
  return c;
}

/**
 * 書き方: `so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1`。
 * s: は 1 バイト・d: は 2 バイト。`|1` は Unicode→バイトだけ、`|3` はバイト→Unicode だけ（省略は往復）。
 * 誤りは !INVALID@table:何番目（1 始まり）。
 */
function parseCustomUncached(table: string): Codec {
  const items = table !== '' ? table.split(';') : [];
  if (items.length > MAX_TABLE) throw rangeError('変換表の項目が多すぎます', ec.TABLE_TOO_LARGE);
  let so: number | null = null;
  let si: number | null = null;
  const sent: Entry[] = [];
  const dent: Entry[] = [];
  const seenS = new Set<number>();
  const seenD = new Set<number>();
  items.forEach((item, idx) => {
    const where = 'table:' + (idx + 1);
    if (item.startsWith('so=') || item.startsWith('si=')) {
      const v = hexOf(item.slice(3), 2);
      if (v === null) throw invalid(where, '変換表の書き方が不正です', ec.BAD_CONVERSION_TABLE);
      if (item.slice(0, 2) === 'so') {
        if (so !== null) throw invalid(where, '変換表の書き方が不正です', ec.BAD_CONVERSION_TABLE);
        so = v;
      } else {
        if (si !== null) throw invalid(where, '変換表の書き方が不正です', ec.BAD_CONVERSION_TABLE);
        si = v;
      }
      return;
    }
    if (item.length < 3 || item[1] !== ':' || !'sd'.includes(item[0]!) || !item.includes('=')) throw invalid(where, '変換表の書き方が不正です', ec.BAD_CONVERSION_TABLE);
    const kind = item[0]!;
    const rest = item.slice(2);
    const eq = rest.indexOf('=');
    const left = rest.slice(0, eq);
    let right = rest.slice(eq + 1);
    let flag = 0;
    const bar = right.indexOf('|');
    if (bar >= 0) {
      const fl = right.slice(bar + 1);
      right = right.slice(0, bar);
      if (fl !== '0' && fl !== '1' && fl !== '3') throw invalid(where, '変換表の書き方が不正です', ec.BAD_CONVERSION_TABLE);
      flag = Number(fl);
    }
    const code = hexOf(left, kind === 's' ? 2 : 4);
    if (code === null || !right.startsWith('U+')) throw invalid(where, '変換表の書き方が不正です', ec.BAD_CONVERSION_TABLE);
    const cps: number[] = [];
    for (const h of right.slice(2).split('+')) {
      const v = h.length >= 4 && h.length <= 6 ? hexOf(h, h.length) : null;
      if (v === null || v > 0x10ffff || (v >= 0xd800 && v <= 0xdfff)) throw invalid(where, '変換表の書き方が不正です', ec.BAD_CONVERSION_TABLE);
      cps.push(v);
    }
    if (cps.length > 2) throw invalid(where, '変換表の書き方が不正です', ec.BAD_CONVERSION_TABLE);
    const seen = kind === 's' ? seenS : seenD;
    if (flag === 0 || flag === 3) {
      if (seen.has(code)) throw invalid(where, '変換表の書き方が不正です', ec.BAD_CONVERSION_TABLE);
      seen.add(code);
    }
    (kind === 's' ? sent : dent).push([code, cps, flag]);
  });
  if ((so === null) !== (si === null) || (so !== null && so === si)) throw invalid('table:so', '変換表の書き方が不正です', ec.BAD_CONVERSION_TABLE);
  const sbytes = new Set(sent.map((e) => e[0]));
  if (so !== null && (sbytes.has(so) || sbytes.has(si!))) throw invalid('table:so', '変換表の書き方が不正です', ec.BAD_CONVERSION_TABLE);
  if (so === null) {
    for (const e of dent) if (sbytes.has(e[0] >> 8)) throw invalid('table:lead', '変換表の書き方が不正です', ec.BAD_CONVERSION_TABLE);
  }
  return new Codec(sent, dent, so, si);
}
