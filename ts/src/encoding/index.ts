// 文字コードの変換（拡充）: UTF-8・UTF-16・BOM・CP932・EBCDIC（日本語）・利用者の表・外字の置き換え表。
// 説明書_文字コードモジュール.md。CP932・EBCDIC の表は tables.ts（tools/embed_encoding.py の生成物）。実行時に data/ は読まない。
//
// 位置: 文字列の位置は「文字（コードポイント）の 0 始まり」、バイト列の位置は「バイトの 0 始まり」。
// エラーは bizcore の HikariKitError（kind と where）。変換できない所の位置は where（`!INVALID@位置`）。
import { HikariKitError, invalid, rangeError } from '../bizcore/index.js';
import * as cp from './cp932.js';
import { cpsToString, ebcdicCodec, parseCustom, toCps } from './codec.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 置き換え表の項目数の上限 */
const MAX_MAP = 10000;
const FFFD = '�';
const HEX = '0123456789abcdefABCDEF';

// ================================================================ 外字の置き換え表（`U+XXXX=U+YYYY,U+ZZZZ;…`）
function parseU(tok: string): number | null {
  if (!tok.startsWith('U+')) return null;
  const h = tok.slice(2);
  if (!(h.length >= 4 && h.length <= 6)) return null;
  for (const c of h) if (!HEX.includes(c)) return null;
  const v = parseInt(h, 16);
  if (v > 0x10ffff || (v >= 0xd800 && v <= 0xdfff)) return null;
  return v;
}

/** 置き換え表 → Map(元の 1 文字のコードポイント, 置き換えの並び)。誤りは !INVALID@map:何番目（1 始まり） */
function parseMap(m: string): Map<number, number[]> {
  const out = new Map<number, number[]>();
  if (m === '') return out;
  const items = m.split(';');
  if (items.length > MAX_MAP) throw rangeError('置き換え表の項目が多すぎます', ec.TABLE_TOO_LARGE);
  items.forEach((item, idx) => {
    const where = 'map:' + (idx + 1);
    const eq = item.indexOf('=');
    if (eq < 0) throw invalid(where, '置き換え表の書き方が不正です', ec.BAD_REPLACE_TABLE);
    const src = parseU(item.slice(0, eq));
    if (src === null) throw invalid(where, '置き換え表の書き方が不正です', ec.BAD_REPLACE_TABLE);
    const right = item.slice(eq + 1);
    const dst: number[] = [];
    if (right !== '') {
      for (const tok of right.split(',')) {
        const v = parseU(tok);
        if (v === null) throw invalid(where, '置き換え表の書き方が不正です', ec.BAD_REPLACE_TABLE);
        dst.push(v);
      }
    }
    if (dst.length > 8 || out.has(src)) throw invalid(where, '置き換え表の書き方が不正です', ec.BAD_REPLACE_TABLE);
    out.set(src, dst);
  });
  return out;
}

/** 外字の置き換え表の適用 */
export class Convert {
  /** 置き換え表（`U+301C=U+FF5E` を `;` でつなぐ。右が空なら削除）を 1 回だけ適用する。誤りは !INVALID@map:何番目 */
  static applyReplaceTable(s: string, replaceMap: string): string {
    try {
      const mp = parseMap(replaceMap);
      let out = '';
      for (const c of s) {
        const o = c.codePointAt(0)!;
        const r = mp.get(o);
        out += r === undefined ? c : cpsToString(r);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CONVERT_APPLY_REPLACE_TABLE, [s, replaceMap]);
    }
  }
}

// ================================================================ UTF-8
/** 厳密な UTF-8（最短形のみ・サロゲート・U+10FFFF 超は不可）。誤りは !INVALID@不正な並びの先頭のバイト位置 */
function utf8Decode(d: Uint8Array): string {
  const out: string[] = [];
  let i = 0;
  const n = d.length;
  while (i < n) {
    const b = d[i]!;
    if (b < 0x80) {
      out.push(String.fromCharCode(b));
      i += 1;
      continue;
    }
    let need: number;
    let lo: number;
    let hi: number;
    if (b >= 0xc2 && b <= 0xdf) [need, lo, hi] = [1, 0x80, 0xbf];
    else if (b === 0xe0) [need, lo, hi] = [2, 0xa0, 0xbf];
    else if ((b >= 0xe1 && b <= 0xec) || b === 0xee || b === 0xef) [need, lo, hi] = [2, 0x80, 0xbf];
    else if (b === 0xed) [need, lo, hi] = [2, 0x80, 0x9f];
    else if (b === 0xf0) [need, lo, hi] = [3, 0x90, 0xbf];
    else if (b >= 0xf1 && b <= 0xf3) [need, lo, hi] = [3, 0x80, 0xbf];
    else if (b === 0xf4) [need, lo, hi] = [3, 0x80, 0x8f];
    else throw invalid(String(i), 'UTF-8 として読めないバイトがあります', ec.BAD_UTF8);
    if (i + need >= n) throw invalid(String(i), 'UTF-8 として読めないバイトがあります', ec.BAD_UTF8);
    const b1 = d[i + 1]!;
    if (!(b1 >= lo && b1 <= hi)) throw invalid(String(i), 'UTF-8 として読めないバイトがあります', ec.BAD_UTF8);
    for (let k = 2; k <= need; k++) {
      const t = d[i + k]!;
      if (!(t >= 0x80 && t <= 0xbf)) throw invalid(String(i), 'UTF-8 として読めないバイトがあります', ec.BAD_UTF8);
    }
    let o: number;
    if (need === 1) o = ((b & 0x1f) << 6) | (b1 & 0x3f);
    else if (need === 2) o = ((b & 0x0f) << 12) | ((b1 & 0x3f) << 6) | (d[i + 2]! & 0x3f);
    else o = ((b & 0x07) << 18) | ((b1 & 0x3f) << 12) | ((d[i + 2]! & 0x3f) << 6) | (d[i + 3]! & 0x3f);
    out.push(String.fromCodePoint(o));
    i += need + 1;
  }
  return out.join('');
}

/** UTF-8 */
export class Utf8 {
  /** 文字列 → UTF-8 のバイト列（BOM は付けない） */
  static encode(s: string): Uint8Array {
    const out: number[] = [];
    for (const c of s) {
      const o = c.codePointAt(0)!;
      if (o < 0x80) out.push(o);
      else if (o < 0x800) out.push(0xc0 | (o >> 6), 0x80 | (o & 0x3f));
      else if (o < 0x10000) out.push(0xe0 | (o >> 12), 0x80 | ((o >> 6) & 0x3f), 0x80 | (o & 0x3f));
      else out.push(0xf0 | (o >> 18), 0x80 | ((o >> 12) & 0x3f), 0x80 | ((o >> 6) & 0x3f), 0x80 | (o & 0x3f));
    }
    return Uint8Array.from(out);
  }

  /** UTF-8 のバイト列 → 文字列。最短形でない・サロゲート・U+10FFFF 超は !INVALID@不正な並びの先頭のバイト位置。BOM は残す */
  static decode(data: Uint8Array): string {
    try {
      return utf8Decode(data);
    } catch (err) {
      throw lookAt(err, ec.LOOK_UTF8_DECODE, [data]);
    }
  }

  /** UTF-8 として正しいか */
  static isValid(data: Uint8Array): boolean {
    try {
      utf8Decode(data);
      return true;
    } catch (e) {
      /* node:coverage ignore next 4 */
      if (e instanceof HikariKitError) return false;
      throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
    }
  }
}

// ================================================================ UTF-16
/** UTF-16。endian 0 ビッグ・1 リトル（decode だけ 2 は先頭の BOM で判定） */
export class Utf16 {
  /** 文字列 → UTF-16 のバイト列。bom が true なら先頭に BOM（U+FEFF）を付ける */
  static encode(s: string, endian: number, bom: boolean): Uint8Array {
    try {
      if (endian !== 0 && endian !== 1) throw invalid(null, 'バイト順が不正です', com.BAD_ENUM);
      const units: number[] = bom ? [0xfeff] : [];
      for (const c of s) {
        let o = c.codePointAt(0)!;
        if (o >= 0x10000) {
          o -= 0x10000;
          units.push(0xd800 | (o >> 10), 0xdc00 | (o & 0x3ff));
        } else {
          units.push(o);
        }
      }
      const out: number[] = [];
      for (const u of units) {
        if (endian === 0) out.push(u >> 8, u & 0xff);
        else out.push(u & 0xff, u >> 8);
      }
      return Uint8Array.from(out);
    } catch (err) {
      throw lookAt(err, ec.LOOK_UTF16_ENCODE, [s, endian, bom]);
    }
  }

  /** UTF-16 のバイト列 → 文字列。対のないサロゲート・奇数の長さは !INVALID@バイト位置。endian 2 は先頭の BOM で判定して取り除く（無ければ !INVALID@0） */
  static decode(d: Uint8Array, endian0: number): string {
    try {
      let endian = endian0;
      if (endian !== 0 && endian !== 1 && endian !== 2) throw invalid(null, 'バイト順が不正です', com.BAD_ENUM);
      let start = 0;
      if (endian === 2) {
        if (d.length >= 2 && d[0] === 0xfe && d[1] === 0xff) endian = 0;
        else if (d.length >= 2 && d[0] === 0xff && d[1] === 0xfe) endian = 1;
        else throw invalid('0', '先頭に BOM がありません', ec.NO_BOM);
        start = 2;
      }
      const out: string[] = [];
      let i = start;
      const n = d.length;
      while (i < n) {
        if (i + 1 >= n) throw invalid(String(i), 'UTF-16 として読めないバイトがあります', ec.BAD_UTF16);
        const u = endian === 0 ? (d[i]! << 8) | d[i + 1]! : (d[i + 1]! << 8) | d[i]!;
        if (u >= 0xd800 && u <= 0xdbff) {
          if (i + 3 >= n) throw invalid(String(i), 'UTF-16 として読めないバイトがあります', ec.BAD_UTF16);
          const v = endian === 0 ? (d[i + 2]! << 8) | d[i + 3]! : (d[i + 3]! << 8) | d[i + 2]!;
          if (!(v >= 0xdc00 && v <= 0xdfff)) throw invalid(String(i), 'UTF-16 として読めないバイトがあります', ec.BAD_UTF16);
          out.push(String.fromCodePoint(0x10000 + ((u - 0xd800) << 10) + (v - 0xdc00)));
          i += 4;
        } else if (u >= 0xdc00 && u <= 0xdfff) {
          throw invalid(String(i), 'UTF-16 として読めないバイトがあります', ec.BAD_UTF16);
        } else {
          out.push(String.fromCharCode(u));
          i += 2;
        }
      }
      return out.join('');
    } catch (err) {
      throw lookAt(err, ec.LOOK_UTF16_DECODE, [d, endian0]);
    }
  }
}

// ================================================================ BOM
function startsWith(d: Uint8Array, ...pre: number[]): boolean {
  if (d.length < pre.length) return false;
  for (let i = 0; i < pre.length; i++) if (d[i] !== pre[i]) return false;
  return true;
}

function bomKind(d: Uint8Array): [string, number] {
  if (startsWith(d, 0xef, 0xbb, 0xbf)) return ['utf8', 3];
  if (startsWith(d, 0xff, 0xfe, 0x00, 0x00)) return ['utf32le', 4];
  if (startsWith(d, 0x00, 0x00, 0xfe, 0xff)) return ['utf32be', 4];
  if (startsWith(d, 0xff, 0xfe)) return ['utf16le', 2];
  if (startsWith(d, 0xfe, 0xff)) return ['utf16be', 2];
  return ['none', 0];
}

/** バイト列の先頭の BOM */
export class Bom {
  /** BOM の種類: utf8・utf16le・utf16be・utf32le・utf32be・none */
  static detect(data: Uint8Array): string {
    return bomKind(data)[0];
  }

  /** 先頭の BOM を取り除く（無ければそのまま） */
  static strip(data: Uint8Array): Uint8Array {
    return data.slice(bomKind(data)[1]);
  }
}

// ================================================================ CP932
/** (元の位置, 置き換えたあとの文字のコードポイント) の並び */
function* cp932Pieces(cps: readonly number[], mp: Map<number, number[]>): Generator<[number, number]> {
  for (let i = 0; i < cps.length; i++) {
    const r = mp.get(cps[i]!);
    if (r === undefined) yield [i, cps[i]!];
    else for (const rc of r) yield [i, rc];
  }
}

/** CP932（Windows の Shift_JIS）。同じ字が複数のコードに当たるときは Windows と同じ（髙=FBFC・①=8740） */
export class Cp932 {
  /** 文字列 → CP932 のバイト列。置き換え表を先に適用する。onError（変換できない文字）0 エラー（!INVALID@位置）・1 ?・2 〓・3 読み飛ばす */
  static encode(s: string, onError: number, replaceMap: string): Uint8Array {
    try {
      if (onError !== 0 && onError !== 1 && onError !== 2 && onError !== 3) throw invalid(null, '変換できない文字の扱いが不正です', com.BAD_ENUM);
      const mp = parseMap(replaceMap);
      const out: number[] = [];
      for (const [i, c] of cp932Pieces(toCps(s), mp)) {
        let b = cp.encodeChar(c);
        if (b === null) {
          if (onError === 0) throw invalid(String(i), '変換できない文字があります', ec.CHAR_NOT_CONVERTIBLE);
          if (onError === 1) b = [0x3f];
          else if (onError === 2) b = cp.encodeChar(0x3013); // 〓
          else continue;
        }
        for (const x of b!) out.push(x);
      }
      return Uint8Array.from(out);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CP932_ENCODE, [s, onError, replaceMap]);
    }
  }

  /** CP932 に変換できない最初の文字の位置（置き換え表を適用したあと）。無ければ -1 */
  static findUnconvertible(s: string, replaceMap: string): bigint {
    try {
      const mp = parseMap(replaceMap);
      for (const [i, c] of cp932Pieces(toCps(s), mp)) {
        if (cp.encodeChar(c) === null) return BigInt(i);
      }
      return -1n;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CP932_FIND_UNCONVERTIBLE, [s, replaceMap]);
    }
  }

  /** CP932 のバイト列 → 文字列。onError（読めないバイト）0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす */
  static decode(d: Uint8Array, onError: number): string {
    try {
      if (onError !== 0 && onError !== 1 && onError !== 2) throw invalid(null, '読めないバイトの扱いが不正です', com.BAD_ENUM);
      const out: string[] = [];
      let i = 0;
      while (i < d.length) {
        const [c, n] = cp.decodeAt(d, i);
        if (c === null) {
          if (onError === 0) throw invalid(String(i), '読めないバイトがあります', ec.BAD_BYTES);
          if (onError === 1) out.push(FFFD);
        } else {
          out.push(String.fromCodePoint(c));
        }
        i += n;
      }
      return out.join('');
    } catch (err) {
      throw lookAt(err, ec.LOOK_CP932_DECODE, [d, onError]);
    }
  }

  // ---- 固定長・文字の検査が使う 1 文字の部品
  /** 1 文字 → CP932 のバイト列（表せなければ null） */
  static encodeChar(ch: string): Uint8Array | null {
    const r = cp.encodeChar(ch.codePointAt(0)!);
    return r === null ? null : Uint8Array.from(r);
  }

  /** 1 文字の CP932 のバイト数（1 か 2）。表せない文字は null */
  static charWidth(ch: string): number | null {
    return cp.width(ch.codePointAt(0)!);
  }

  /** data[index...] の先頭の 1 文字。戻りは [文字 か null, 使うバイト数] */
  static decodeAt(data: Uint8Array, index: number): [string | null, number] {
    const [c, n] = cp.decodeAt(data, index);
    return [c === null ? null : String.fromCodePoint(c), n];
  }
}

// ================================================================ EBCDIC（日本語）
/** IBM の EBCDIC。ccsid は 37・290・930・939・1390・1399（それ以外は !INVALID）。漢字混在の表はシフトコード（0E で入り 0F で戻る） */
export class Ebcdic {
  /** 文字列 → EBCDIC のバイト列。onError 0 エラー（!INVALID@位置）・1 代わりの文字（3F）・2 読み飛ばす */
  static encode(s: string, ccsid: number, onError: number): Uint8Array {
    try {
      const c = ebcdicCodec(ccsid);
      if (onError !== 0 && onError !== 1 && onError !== 2) throw invalid(null, '変換できない文字の扱いが不正です', com.BAD_ENUM);
      return c.encode(s, onError);
    } catch (err) {
      throw lookAt(err, ec.LOOK_EBCDIC_ENCODE, [s, ccsid, onError]);
    }
  }

  /** EBCDIC のバイト列 → 文字列。onError 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす */
  static decode(data: Uint8Array, ccsid: number, onError: number): string {
    try {
      const c = ebcdicCodec(ccsid);
      if (onError !== 0 && onError !== 1 && onError !== 2) throw invalid(null, '読めないバイトの扱いが不正です', com.BAD_ENUM);
      return c.decode(data, onError);
    } catch (err) {
      throw lookAt(err, ec.LOOK_EBCDIC_DECODE, [data, ccsid, onError]);
    }
  }

  /** 変換できない最初の文字の位置。無ければ -1 */
  static findUnconvertible(s: string, ccsid: number): bigint {
    try {
      const c = ebcdicCodec(ccsid);
      const cps = toCps(s);
      let i = 0;
      while (i < cps.length) {
        const r = c.find(cps, i);
        if (r === null) return BigInt(i);
        i += r[0];
      }
      return -1n;
    } catch (err) {
      throw lookAt(err, ec.LOOK_EBCDIC_FIND_UNCONVERTIBLE, [s, ccsid]);
    }
  }

  /** EBCDIC として読めるか（シフトの閉じ忘れも誤り） */
  static isValid(data: Uint8Array, ccsid: number): boolean {
    try {
      const c = ebcdicCodec(ccsid);
      try {
        c.decode(data, 0);
        return true;
      } catch (e) {
        /* node:coverage ignore next 4 */
        if (e instanceof HikariKitError) return false;
        throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
      }
    } catch (err) {
      throw lookAt(err, ec.LOOK_EBCDIC_IS_VALID, [data, ccsid]);
    }
  }
}

// ================================================================ 利用者の表（JEF・KEIS・JIPS などを利用者が渡す）
/**
 * 利用者の変換表。書き方: `so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1`（s: は 1 バイト・d: は 2 バイト。
 * `|1` は Unicode→バイトだけ・`|3` はバイト→Unicode だけ。省略は往復）。誤りは !INVALID@table:何番目。
 */
export class Custom {
  /** 表を読んで検査し、変換の項目数（so・si を除く）を返す */
  static checkTable(table: string): bigint {
    try {
      parseCustom(table);
      const items = table !== '' ? table.split(';') : [];
      return BigInt(items.filter((it) => !it.startsWith('so=') && !it.startsWith('si=')).length);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CUSTOM_CHECK_TABLE, [table]);
    }
  }

  /** 文字列 → バイト列。onError 0 エラー・1 代わりの文字（3F）・2 読み飛ばす */
  static encode(s: string, table: string, onError: number): Uint8Array {
    try {
      const c = parseCustom(table);
      if (onError !== 0 && onError !== 1 && onError !== 2) throw invalid(null, '変換できない文字の扱いが不正です', com.BAD_ENUM);
      return c.encode(s, onError);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CUSTOM_ENCODE, [s, table, onError]);
    }
  }

  /** バイト列 → 文字列。onError 0 エラー・1 U+FFFD・2 読み飛ばす */
  static decode(data: Uint8Array, table: string, onError: number): string {
    try {
      const c = parseCustom(table);
      if (onError !== 0 && onError !== 1 && onError !== 2) throw invalid(null, '読めないバイトの扱いが不正です', com.BAD_ENUM);
      return c.decode(data, onError);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CUSTOM_DECODE, [data, table, onError]);
    }
  }
}
