// 移行の照合: 列・行・表のハッシュ（SHA-256 ベース）、合計（小数も正確に）、コントロールトータル、前後の突き合わせ（仕様は 説明書_データ移行モジュール.md）。
// 移行・変換モジュール（migrate）の部品を使う。
import { invalid, rangeError, shapeError, utf8Encode } from '../bizcore/index.js';
import {
  MAX_COLS, MAX_LEN, MAX_SCALE_SUM, at, cell, cmpStr, dataRows, decCmp, fmtDec, isCatch, isDig, needCol, optCols, optInt, parseOpts,
  readNumber, sortedStr, strip, sumScaled, surrogateFree, width,
} from '../migrate/core.js';
import type { Caught } from '../migrate/core.js';
import { sha256 } from './sha256.js';
import * as mec from '../migrate/error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

const te = utf8Encode;
const asc = (s: string): Uint8Array => Uint8Array.from(s, (c) => c.charCodeAt(0));
const hex = (d: Uint8Array): string => Array.from(d, (b) => b.toString(16).padStart(2, '0')).join('');

function concat(parts: readonly Uint8Array[]): Uint8Array {
  let n = 0;
  for (const p of parts) n += p.length;
  const out = new Uint8Array(n);
  let o = 0;
  for (const p of parts) {
    out.set(p, o);
    o += p.length;
  }
  return out;
}

function enc(c: string): Uint8Array {
  const b = te(c);
  return concat([asc(String(b.length)), asc(':'), b]);
}

/** 列のセル 1 つのダイジェスト（32 バイト） */
function cellDigest(c: string): Uint8Array {
  return sha256(concat([asc('C'), enc(c)]));
}

function rowDigest(cells: readonly string[]): Uint8Array {
  return sha256(concat([asc('R'), asc(String(cells.length)), asc(';'), ...cells.map(enc)]));
}

const M128 = (1n << 128n) - 1n;

/** 順序によらないハッシュ: 各ダイジェストの先頭 16 バイト（ビッグエンディアン）を 128 ビットの整数として足し、2^128 で割った余りを 32 桁の 16 進にする */
function setHash(digests: readonly Uint8Array[]): string {
  let t = 0n;
  for (const d of digests) {
    let v = 0n;
    for (let i = 0; i < 16; i++) v = (v << 8n) | BigInt(d[i]!);
    t = (t + v) & M128;
  }
  return t.toString(16).padStart(32, '0');
}

/** 順序つきのハッシュ: ダイジェストを順に並べて SHA-256 にかけ、先頭 16 バイトを 32 桁の 16 進にする */
function orderedHash(digests: readonly Uint8Array[]): string {
  return hex(sha256(concat(digests)).subarray(0, 16));
}

function normCell(c: string, trim: number | boolean, num: number | boolean): string {
  let s = c;
  if (trim) s = strip(s);
  if (num) {
    if (strip(s) === '') return '';
    const [v, sc] = readNumber(s, 2);
    return fmtDec(v, sc);
  }
  return s;
}

type Rows = Array<[number, readonly string[]]>;

function colNorm(rows: Rows, col: number, trim: number, num: number | boolean): string[] {
  const out: string[] = [];
  for (const [i, r] of rows) {
    try {
      out.push(normCell(cell(r, col), trim, num));
    } catch (e) {
      /* node:coverage ignore next 4 */
      if (isCatch(e)) throw at(e as Caught, String(i));
      throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
    }
  }
  return out;
}

function colOpts(options: string): [number, number, number] {
  const o = parseOpts(options, ['header', 'trim', 'num']);
  return [optInt(o, 'header', 0, 1, 0), optInt(o, 'trim', 0, 1, 0), optInt(o, 'num', 0, 1, 0)];
}

function rowOpts(options: string, allowed: readonly string[] = ['header', 'trim', 'num', 'cols']): [number, number, number[], number[] | null] {
  const o = parseOpts(options, allowed);
  return [optInt(o, 'header', 0, 1, 0), optInt(o, 'trim', 0, 1, 0), optCols(o, 'num', MAX_COLS) ?? [], optCols(o, 'cols', MAX_COLS)];
}

/** 選んだ列（無ければ全列。幅は表の最大の幅）のセルを整える。num は選んだ列の何番目か */
function rowCells(row: readonly string[], cols: readonly number[] | null, ncolsAll: number, trim: number, num: readonly number[], ri: number): string[] {
  let cs: number[];
  if (cols !== null) {
    cs = [...cols];
  } else {
    cs = [];
    for (let c = 1; c <= ncolsAll; c++) cs.push(c);
  }
  const out: string[] = [];
  cs.forEach((c, k) => {
    const p = k + 1;
    try {
      out.push(normCell(cell(row, c), trim, num.includes(p)));
    } catch (e) {
      /* node:coverage ignore next 4 */
      if (isCatch(e)) throw at(e as Caught, `${ri}:${c}`);
      throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
    }
  });
  return out;
}

function digestsOf(table: readonly (readonly string[])[], h: number, t: number, num: readonly number[], cols: readonly number[] | null): Uint8Array[] {
  const rows = dataRows(table, h);
  const w = width(table);
  return rows.map(([i, r]) => rowDigest(rowCells(r, cols, w, t, num, i)));
}

function readColNums(rows: Rows, col: number, blankMode: number): Array<[bigint, number]> {
  const vals: Array<[bigint, number]> = [];
  for (const [i, r] of rows) {
    const c = cell(r, col);
    if (strip(c) === '') {
      if (blankMode === 1) throw invalid(String(i), '空のセルがあります', ec.BLANK_NUMBER);
      continue;
    }
    try {
      vals.push(readNumber(c, 0));
    } catch (e) {
      /* node:coverage ignore next 4 */
      if (isCatch(e)) throw at(e as Caught, String(i));
      throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
    }
  }
  return vals;
}

const CT_KINDS = ['sum', 'hash', 'ordhash', 'nonblank', 'blank', 'distinct'];

function parseCtSpec(spec: string): [Array<[number, string]>, string | null] {
  const o = parseOpts(spec, ['cols', 'table']);
  const items: Array<[number, string]> = [];
  if (o.has('cols')) {
    const parts = o.get('cols')!.split(',');
    if (parts.length > MAX_COLS) throw invalid('cols', 'コントロールトータルの指定が不正です', ec.BAD_CONTROL_SPEC);
    for (const p of parts) {
      const i = p.indexOf(':');
      const c = i < 0 ? p : p.slice(0, i);
      const k = i < 0 ? '' : p.slice(i + 1);
      if (!isDig(c) || c.length > 4 || c[0] === '0' || Number(c) > MAX_COLS || !CT_KINDS.includes(k)) throw invalid('cols', 'コントロールトータルの指定が不正です', ec.BAD_CONTROL_SPEC);
      items.push([Number(c), k]);
    }
  }
  const tk = o.get('table') ?? null;
  if (tk !== null && tk !== 'hash' && tk !== 'ordhash') throw invalid('table', 'コントロールトータルの指定が不正です', ec.BAD_CONTROL_SPEC);
  return [items, tk];
}

type TotKey = [bigint, string];

function totKey(r: readonly string[]): TotKey {
  return [BigInt(r[0]!), r[1]!]; // 呼び出し側（compareTotals）が先に列 0 の数字を確かめてある
}

const keyStr = (k: TotKey): string => JSON.stringify([k[0].toString(), k[1]]);

function cmpKey(a: TotKey, b: TotKey): number {
  if (a[0] !== b[0]) return a[0] < b[0] ? -1 : 1;
  return cmpStr(a[1], b[1]);
}

/** 移行の前後の照合: ハッシュ・合計・コントロールトータル・突き合わせ（関数 id `reconcile_totals.total.*`） */
export class Totals {
  /** SHA-256 を 16 進で出す（UTF-8） */
  static sha256Hex(t: string): string {
    surrogateFree(t);
    return hex(sha256(te(t)));
  }

  /** 列のハッシュ（行の順によらない） */
  static columnHash(table: readonly (readonly string[])[], col: number, options: string): string {
    try {
      needCol(col);
      const [h, t, n] = colOpts(options);
      const vals = colNorm(dataRows(table, h), col, t, n);
      return setHash(vals.map(cellDigest));
    } catch (err) {
      throw lookAt(err, ec.LOOK_TOTAL_COLUMN_HASH, [table, col, options]);
    }
  }

  /** 列のハッシュ（行の順を含む） */
  static columnHashOrdered(table: readonly (readonly string[])[], col: number, options: string): string {
    try {
      needCol(col);
      const [h, t, n] = colOpts(options);
      const vals = colNorm(dataRows(table, h), col, t, n);
      return orderedHash(vals.map(cellDigest));
    } catch (err) {
      throw lookAt(err, ec.LOOK_TOTAL_COLUMN_HASH_ORDERED, [table, col, options]);
    }
  }

  /** 1 行のハッシュ */
  static rowHash(cells: readonly string[], options: string): string {
    try {
      const o = parseOpts(options, ['trim', 'num']);
      const t = optInt(o, 'trim', 0, 1, 0);
      const num = optCols(o, 'num', MAX_COLS) ?? [];
      if (cells.length > MAX_COLS) throw rangeError('行の列数が多すぎます', ec.ROW_TOO_WIDE);
      return hex(rowDigest(rowCells(cells, null, cells.length, t, num, 1))).slice(0, 32);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TOTAL_ROW_HASH, [cells, options]);
    }
  }

  /** 表のハッシュ（行の順によらない） */
  static tableHash(table: readonly (readonly string[])[], options: string): string {
    try {
      const [h, t, num, cols] = rowOpts(options);
      return setHash(digestsOf(table, h, t, num, cols));
    } catch (err) {
      throw lookAt(err, ec.LOOK_TOTAL_TABLE_HASH, [table, options]);
    }
  }

  /** 表のハッシュ（行の順を含む） */
  static tableHashOrdered(table: readonly (readonly string[])[], options: string): string {
    try {
      const [h, t, num, cols] = rowOpts(options);
      return orderedHash(digestsOf(table, h, t, num, cols));
    } catch (err) {
      throw lookAt(err, ec.LOOK_TOTAL_TABLE_HASH_ORDERED, [table, options]);
    }
  }

  /** 列の合計（小数も正確に） */
  static columnSum(table: readonly (readonly string[])[], col: number, options: string): string {
    try {
      needCol(col);
      const o = parseOpts(options, ['header', 'blank']);
      const h = optInt(o, 'header', 0, 1, 0);
      const b = optInt(o, 'blank', 0, 1, 0);
      const [t, s] = sumScaled(readColNums(dataRows(table, h), col, b));
      return fmtDec(t, s);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TOTAL_COLUMN_SUM, [table, col, options]);
    }
  }

  /** キーごとの件数と合計 */
  static groupTotals(table: readonly (readonly string[])[], kcol: number, vcol: number, options: string): string[][] {
    try {
      needCol(kcol);
      needCol(vcol);
      const o = parseOpts(options, ['header', 'trim']);
      const h = optInt(o, 'header', 0, 1, 0);
      const tr = optInt(o, 'trim', 0, 1, 0);
      const rows = dataRows(table, h);
      const groups = new Map<string, [number, Array<[bigint, number]>]>();
      const allv: Array<[bigint, number]> = [];
      for (const [i, r] of rows) {
        let k = cell(r, kcol);
        if (tr) k = strip(k);
        let g = groups.get(k);
        if (g === undefined) {
          g = [0, []];
          groups.set(k, g);
        }
        g[0] += 1;
        const c = cell(r, vcol);
        if (strip(c) !== '') {
          let v: [bigint, number];
          try {
            v = readNumber(c, 0);
          } catch (e) {
            /* node:coverage ignore next 4 */
            if (isCatch(e)) throw at(e as Caught, String(i));
            throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
          }
          g[1].push(v);
          allv.push(v);
        }
      }
      let sc = 0;
      for (const [, s] of allv) if (s > sc) sc = s;
      if (sc > MAX_SCALE_SUM) throw rangeError('小数点以下の桁数が多すぎます', mec.SCALE_TOO_LARGE);
      const out: string[][] = [];
      for (const k of sortedStr(groups.keys())) {
        const [n, vs] = groups.get(k)!;
        const [tot] = sumScaled([...vs, [0n, sc]]);
        out.push([k, String(n), fmtDec(tot, sc)]);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TOTAL_GROUP_TOTALS, [table, kcol, vcol, options]);
    }
  }

  /** コントロールトータル（件数・合計・ハッシュ）を出す */
  static controlTotals(table: readonly (readonly string[])[], spec: string, options: string): string[][] {
    try {
      const [items, tk] = parseCtSpec(spec);
      const [h, t, num] = rowOpts(options, ['header', 'trim', 'num']);
      const rows = dataRows(table, h);
      const out: string[][] = [['0', 'rows', String(rows.length)]];
      for (const [col, k] of items) {
        if (k === 'sum') {
          const [ts, sc] = sumScaled(readColNums(rows, col, 0));
          out.push([String(col), k, fmtDec(ts, sc)]);
          continue;
        }
        const vals = colNorm(rows, col, t, num.includes(col));
        if (k === 'hash') out.push([String(col), k, setHash(vals.map(cellDigest))]);
        else if (k === 'ordhash') out.push([String(col), k, orderedHash(vals.map(cellDigest))]);
        else if (k === 'nonblank') out.push([String(col), k, String(vals.filter((v) => strip(v) !== '').length)]);
        else if (k === 'blank') out.push([String(col), k, String(vals.filter((v) => strip(v) === '').length)]);
        else out.push([String(col), k, String(new Set(vals.filter((v) => strip(v) !== '')).size)]);
      }
      if (tk) {
        const ds = digestsOf(table, h, t, num, null);
        out.push(['0', 'table' + tk, tk === 'hash' ? setHash(ds) : orderedHash(ds)]);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TOTAL_CONTROL_TOTALS, [table, spec, options]);
    }
  }

  /** 移行の前後のコントロールトータルを突き合わせる */
  static compareTotals(a: readonly (readonly string[])[], b: readonly (readonly string[])[]): string[][] {
    try {
      for (const r of [...a, ...b]) if (r.length !== 3) throw shapeError(); // 表の列の数が決まった形（列|種類|値）と違う（boundary-rules §2.1）
      for (const r of [...a, ...b]) if (!isDig(r[0]!)) throw invalid(null, 'コントロールトータルの列が数字ではありません', ec.BAD_TOTAL_COLUMN);
      const da = new Map<string, [TotKey, string]>();
      const db = new Map<string, [TotKey, string]>();
      for (const r of a) da.set(keyStr(totKey(r)), [totKey(r), r[2]!]);
      for (const r of b) db.set(keyStr(totKey(r)), [totKey(r), r[2]!]);
      const keys = new Map<string, TotKey>();
      for (const [s, [k]] of da) keys.set(s, k);
      for (const [s, [k]] of db) keys.set(s, k);
      const out: string[][] = [];
      for (const k of [...keys.values()].sort(cmpKey)) {
        const s = keyStr(k);
        const x = da.get(s);
        const y = db.get(s);
        if (x !== undefined && y !== undefined) {
          let same = x[1] === y[1];
          if (!same && k[1] === 'sum') {
            try {
              same = decCmp(readNumber(x[1]), readNumber(y[1])) === 0;
            } catch (e) {
              /* node:coverage ignore next 2 */
              if (!isCatch(e)) throw e;
              same = false;
            }
          }
          out.push([k[0].toString(), k[1], x[1], y[1], same ? 'OK' : 'NG']);
        } else if (x !== undefined) {
          out.push([k[0].toString(), k[1], x[1], '', '前のみ']);
        } else {
          out.push([k[0].toString(), k[1], '', y![1], '後のみ']);
        }
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TOTAL_COMPARE_TOTALS, [a, b]);
    }
  }

  /** 移行の前後で、相手のない行を特定する */
  static unmatchedRows(before: readonly (readonly string[])[], after: readonly (readonly string[])[], options: string): string[][] {
    try {
      const o = parseOpts(options, ['header', 'trim', 'num', 'cols', 'cols_b']);
      const h = optInt(o, 'header', 0, 1, 0);
      const t = optInt(o, 'trim', 0, 1, 0);
      const num = optCols(o, 'num', MAX_COLS) ?? [];
      const ca = optCols(o, 'cols', MAX_COLS);
      const cb = optCols(o, 'cols_b', MAX_COLS) ?? ca;
      const digs = (table: readonly (readonly string[])[], cols: readonly number[] | null): Array<[number, string]> => {
        const w = width(table);
        return dataRows(table, h).map(([i, r]): [number, string] => [i, hex(rowDigest(rowCells(r, cols, w, t, num, i))).slice(0, 32)]);
      };
      const da = digs(before, ca);
      const db = digs(after, cb);
      // ハッシュを並べ替えて、同じものどうしを順に組にする（同じ値が複数あるときは行の若い順）
      const byHash = (x: [number, string], y: [number, string]): number => (x[1] < y[1] ? -1 : x[1] > y[1] ? 1 : x[0] - y[0]);
      const sa = [...da].sort(byHash);
      const sb = [...db].sort(byHash);
      let i = 0;
      let j = 0;
      const ua: Array<[number, string]> = [];
      const ub: Array<[number, string]> = [];
      while (i < sa.length && j < sb.length) {
        if (sa[i]![1] === sb[j]![1]) {
          i += 1;
          j += 1;
        } else if (sa[i]![1] < sb[j]![1]) {
          ua.push(sa[i]!);
          i += 1;
        } else {
          ub.push(sb[j]!);
          j += 1;
        }
      }
      for (const x of sa.slice(i)) ua.push(x);
      for (const x of sb.slice(j)) ub.push(x);
      const byRow = (x: [number, string], y: [number, string]): number => x[0] - y[0] || (x[1] < y[1] ? -1 : x[1] > y[1] ? 1 : 0);
      return [...[...ua].sort(byRow).map(([r, hx]) => ['前', String(r), hx]), ...[...ub].sort(byRow).map(([r, hx]) => ['後', String(r), hx])];
    } catch (err) {
      throw lookAt(err, ec.LOOK_TOTAL_UNMATCHED_ROWS, [before, after, options]);
    }
  }

  /** 行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る） */
  static blockHashes(table: readonly (readonly string[])[], size: number, options: string): string[][] {
    try {
      if (size < 1) throw invalid(null, '区間の行数が 1 未満です', ec.BAD_BLOCK_SIZE);
      if (size > MAX_LEN * 10) throw rangeError('区間の行数が多すぎます', ec.BLOCK_SIZE_TOO_LARGE);
      const [h, t, num, cols] = rowOpts(options);
      const rows = dataRows(table, h);
      const w = width(table);
      const out: string[][] = [];
      for (let s = 0; s < rows.length; s += size) {
        const blk = rows.slice(s, s + size);
        const ds = blk.map(([i, r]) => rowDigest(rowCells(r, cols, w, t, num, i)));
        out.push([String(blk[0]![0]), String(blk[blk.length - 1]![0]), orderedHash(ds)]);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TOTAL_BLOCK_HASHES, [table, size, options]);
    }
  }
}
