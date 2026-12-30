// 固定長（説明書_固定長モジュール.md）。位置・長さは CP932 のバイトで数える（全角＝2・半角＝1）。
//
// 依存: encoding（CP932 の表）。エラーは bizcore の HikariKitError。
// 項目の定義（spec）は `名前:位置:長さ:種類` を `,` でつなぐ（種類 X 半角・M 全角・C 混在・9 数字・S 符号つき数字。名前が `_` で始まる項目は読み飛ばす）。
import { HikariKitError, invalid, needColumns, parseError, rangeError } from '../bizcore/index.js';
import { Cp932 } from '../encoding/index.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 幅・レコードの長さの上限（バイト） */
const MAX_WIDTH = 100000;
const MAX_FIELDS = 1000;
const MAX_WIDTH_N = BigInt(MAX_WIDTH);

function wOf(c: string, other: number, pos: number): number {
  const w = Cp932.charWidth(c);
  if (w === null) {
    if (other === 0) throw invalid(String(pos), 'CP932 に無い文字があります', ec.CHAR_NOT_IN_CP932);
    return other;
  }
  return w;
}

function otherOk(other: number): void {
  if (other !== 0 && other !== 1 && other !== 2) throw invalid(null, 'CP932 に無い文字の扱いが不正です', com.BAD_ENUM);
}

function widthArg(width: bigint): void {
  if (width < 0n) throw invalid(null, '幅が負です', ec.BAD_WIDTH);
  if (width > MAX_WIDTH_N) throw rangeError('幅が大きすぎます', ec.WIDTH_TOO_LARGE);
}

function byteLengthOf(cs: readonly string[], other: number): number {
  let t = 0;
  cs.forEach((c, i) => {
    t += wOf(c, other, i);
  });
  return t;
}

function truncateOf(cs: readonly string[], width: number, other: number): string[] {
  let tot = 0;
  for (let i = 0; i < cs.length; i++) {
    const w = wOf(cs[i]!, other, i);
    if (tot + w > width) return cs.slice(0, i);
    tot += w;
  }
  return cs.slice();
}

/** 文字列の幅（CP932 のバイト数）。other は CP932 に無い文字の扱い: 0 エラー（!INVALID@位置）・1 1 バイトと数える・2 2 バイトと数える */
export class Width {
  /** CP932 に直したときのバイト数 */
  static byteLength(s: string, other: number): bigint {
    try {
      otherOk(other);
      return BigInt(byteLengthOf(Array.from(s), other));
    } catch (err) {
      throw lookAt(err, ec.LOOK_WIDTH_BYTE_LENGTH, [s, other]);
    }
  }

  /** width バイトに収まるか。width が負は !INVALID・100000 超は !RANGE */
  static fits(s: string, width: bigint, other: number): boolean {
    try {
      otherOk(other);
      widthArg(width);
      return byteLengthOf(Array.from(s), other) <= Number(width);
    } catch (err) {
      throw lookAt(err, ec.LOOK_WIDTH_FITS, [s, width, other]);
    }
  }

  /** width バイトに収まる先頭の部分（全角を半分に切らない） */
  static truncate(s: string, width: bigint, other: number): string {
    try {
      otherOk(other);
      widthArg(width);
      return truncateOf(Array.from(s), Number(width), other).join('');
    } catch (err) {
      throw lookAt(err, ec.LOOK_WIDTH_TRUNCATE, [s, width, other]);
    }
  }
}

function fillWidth(fill: string): number {
  const cs = Array.from(fill);
  if (cs.length !== 1) throw invalid(null, '埋め文字は 1 文字です', ec.BAD_FILL_LENGTH);
  const w = Cp932.charWidth(fill);
  if (w === null) throw invalid(null, '埋め文字が CP932 に無い文字です', ec.FILL_NOT_IN_CP932);
  return w;
}

function padOf(s: string, width0: bigint, fill: string, overflow: number, other: number, left: boolean): string {
  otherOk(other);
  widthArg(width0);
  const width = Number(width0);
  if (overflow !== 0 && overflow !== 1) throw invalid(null, 'あふれたときの扱いが不正です', com.BAD_ENUM);
  const fw = fillWidth(fill);
  let cs = Array.from(s);
  let n = byteLengthOf(cs, other);
  if (n > width) {
    if (overflow === 0) throw rangeError('幅を超えています', ec.VALUE_TOO_LONG);
    cs = truncateOf(cs, width, other);
    n = byteLengthOf(cs, other);
  }
  const rem = width - n;
  let pad = fill.repeat(Math.floor(rem / fw));
  if (rem % fw) pad += ' '; // 全角の埋め文字で 1 バイト余るときは半角空白 1 つ
  return left ? pad + cs.join('') : cs.join('') + pad;
}

/** 埋め。overflow は幅を超えたときの扱い: 0 !RANGE・1 切り詰める */
export class Pad {
  /** 左に寄せて右を fill で埋める（幅は CP932 のバイト） */
  static ljust(s: string, width: bigint, fill: string, overflow: number, other: number): string {
    try {
      return padOf(s, width, fill, overflow, other, false);
    } catch (err) {
      throw lookAt(err, ec.LOOK_PAD_LJUST, [s, width, fill, overflow, other]);
    }
  }

  /** 右に寄せて左を fill で埋める */
  static rjust(s: string, width: bigint, fill: string, overflow: number, other: number): string {
    try {
      return padOf(s, width, fill, overflow, other, true);
    } catch (err) {
      throw lookAt(err, ec.LOOK_PAD_RJUST, [s, width, fill, overflow, other]);
    }
  }

  /** 数を width 桁に 0 埋め。sign 0 負の数は !INVALID・1 先頭に - を付ける（- も 1 桁に数える）。width が 1 未満は !INVALID */
  static zeroPad(n: bigint, width0: bigint, sign: number): string {
    try {
      widthArg(width0);
      if (sign !== 0 && sign !== 1) throw invalid(null, '符号の扱いが不正です', com.BAD_ENUM);
      if (width0 < 1n) throw invalid(null, '幅は 1 以上です', ec.BAD_WIDTH);
      const width = Number(width0);
      if (n < 0n) {
        if (sign === 0) throw invalid(null, '負の数です', ec.NEGATIVE_NOT_ALLOWED);
        const d = (-n).toString();
        if (d.length + 1 > width) throw rangeError('桁があふれます', ec.DIGITS_OVERFLOW);
        return '-' + '0'.repeat(width - 1 - d.length) + d;
      }
      const d = n.toString();
      if (d.length > width) throw rangeError('桁があふれます', ec.DIGITS_OVERFLOW);
      return '0'.repeat(width - d.length) + d;
    } catch (err) {
      throw lookAt(err, ec.LOOK_PAD_ZERO_PAD, [n, width0, sign]);
    }
  }
}

// ---------------------------------------------------------------- 項目の定義
const KINDS = ['X', 'M', 'C', '9', 'S'];

const isAl = (c: string): boolean => (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z');
const isDigit = (c: string): boolean => c >= '0' && c <= '9';

function isName(n: string): boolean {
  if (n === '' || !(isAl(n[0]!) || n[0] === '_')) return false;
  for (const c of n) if (!(isAl(c) || isDigit(c) || c === '_')) return false;
  return true;
}

type Field = [name: string, pos: number, len: number, kind: string];

/** → [[名前, 位置(1 始まり), 長さ, 種類]]。誤りは !INVALID@何番目（1 始まり）、大きすぎるのは !RANGE */
function parseSpecDef(spec: string): Field[] {
  if (spec === '') throw invalid('1', '項目の定義が空です', ec.SPEC_EMPTY);
  const items = spec.split(',');
  if (items.length > MAX_FIELDS) throw rangeError('項目が多すぎます', ec.TOO_MANY_FIELDS);
  const out: Field[] = [];
  const names = new Set<string>();
  items.forEach((it, idx) => {
    const n = idx + 1;
    const p = it.split(':');
    if (p.length !== 4 || !isName(p[0]!) || !KINDS.includes(p[3]!)) throw invalid(String(n), '項目の定義が不正です', ec.BAD_FIELD_DEFINITION);
    for (const x of [p[1]!, p[2]!]) {
      if (x === '' || ![...x].every(isDigit) || x.length > 9) throw invalid(String(n), '項目の定義が不正です', ec.BAD_FIELD_DEFINITION);
    }
    const pos = Number(p[1]);
    const ln = Number(p[2]);
    if (pos < 1 || ln < 1) throw invalid(String(n), '項目の定義が不正です', ec.BAD_FIELD_DEFINITION);
    if (pos + ln - 1 > MAX_WIDTH) throw rangeError('レコードが長すぎます', ec.RECORD_TOO_LONG);
    if (p[3] === 'M' && ln % 2) throw invalid(String(n), '項目の定義が不正です', ec.BAD_FIELD_DEFINITION);
    if (p[0]![0] !== '_') {
      if (names.has(p[0]!)) throw invalid(String(n), '項目の定義が不正です', ec.BAD_FIELD_DEFINITION);
      names.add(p[0]!);
    }
    out.push([p[0]!, pos, ln, p[3]!]);
  });
  const spans = out.map(([, pos, ln], i): [number, number, number] => [pos, pos + ln - 1, i + 1]);
  spans.sort((a, b) => a[0] - b[0] || a[1] - b[1] || a[2] - b[2]);
  for (let i = 0; i + 1 < spans.length; i++) {
    const a = spans[i]!;
    const b = spans[i + 1]!;
    if (b[0] <= a[1]) throw invalid(String(Math.max(a[2], b[2])), '項目の定義が不正です', ec.BAD_FIELD_DEFINITION);
  }
  return out;
}

function recLen(fields: readonly Field[]): number {
  let m = 0;
  for (const [, pos, ln] of fields) m = Math.max(m, pos + ln - 1);
  return m;
}

function rstripCh(s: string, ch: string): string {
  let e = s.length;
  while (e > 0 && s[e - 1] === ch) e--;
  return s.slice(0, e);
}

/** バイト列 → 値。形が合わなければ !PARSE */
function decodeField(raw: Uint8Array, kind: string): string {
  const chars: Array<[string, number]> = [];
  let i = 0;
  while (i < raw.length) {
    const [c, n] = Cp932.decodeAt(raw, i);
    if (c === null) throw parseError('CP932 として読めません', null, ec.BAD_CP932_BYTES);
    chars.push([c, n]);
    i += n;
  }
  if (kind === 'X') {
    if (chars.some(([, n]) => n !== 1)) throw parseError('半角の項目に全角があります', null, ec.FIELD_KIND_MISMATCH);
    return rstripCh(chars.map(([c]) => c).join(''), ' ');
  }
  if (kind === 'M') {
    if (chars.some(([, n]) => n !== 2)) throw parseError('全角の項目に半角があります', null, ec.FIELD_KIND_MISMATCH);
    return rstripCh(chars.map(([c]) => c).join(''), '　');
  }
  if (kind === 'C') return rstripCh(chars.map(([c]) => c).join(''), ' ');
  if (!Array.from(raw).every((b) => b < 0x80)) throw parseError('数字の項目に半角英数以外があります', null, ec.NOT_A_NUMBER);
  let t = Array.from(raw, (b) => String.fromCharCode(b)).join('');
  if (t.replace(/^ +| +$/g, '') === '') return '';
  // 9 は右詰め・左ゼロ埋め、S は先頭に符号（負だけ）。前後の空白は許さない（空白だけの項目は空）
  let neg = false;
  if (kind === 'S' && (t[0] === '-' || t[0] === '+')) {
    neg = t[0] === '-';
    t = t.slice(1);
  }
  if (t === '' || ![...t].every(isDigit)) throw parseError('数字の項目が数字ではありません', null, ec.NOT_A_NUMBER);
  t = t.replace(/^0+/, '') || '0';
  return neg && t !== '0' ? '-' + t : t;
}

function splitBytes(data: Uint8Array, spec: string): string[][] {
  const fields = parseSpecDef(spec);
  if (data.length !== recLen(fields)) throw parseError('レコードの長さが定義と違います', null, ec.RECORD_LENGTH_MISMATCH);
  const out: string[][] = [];
  for (const [name, pos, ln, kind] of fields) {
    if (name[0] === '_') continue;
    out.push([name, decodeField(data.subarray(pos - 1, pos - 1 + ln), kind)]);
  }
  return out;
}

function lineBytes(line: string): number[] {
  const out: number[] = [];
  Array.from(line).forEach((c, i) => {
    const b = Cp932.encodeChar(c);
    if (b === null) throw invalid(String(i), 'CP932 に無い文字があります', ec.CHAR_NOT_IN_CP932);
    for (const x of b) out.push(x);
  });
  return out;
}

/** 値 → ちょうど ln バイト */
function encodeField(name: string, value: string, ln: number, kind: string): number[] {
  let b: number[];
  try {
    b = lineBytes(value);
  } catch (e) {
    /* node:coverage ignore next 4 */
    if (e instanceof HikariKitError) throw invalid(name, '不正な値です', e.errorCode);
    throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
  }
  const len = Array.from(value).length;
  let pad: number[];
  if (kind === 'X') {
    if (b.some((x) => x >= 0x80 && !(x >= 0xa1 && x <= 0xdf)) || b.length !== len) throw invalid(name, '値が項目の種類に合いません', ec.VALUE_KIND_MISMATCH);
    pad = [0x20];
  } else if (kind === 'M') {
    if (b.length !== 2 * len) throw invalid(name, '値が項目の種類に合いません', ec.VALUE_KIND_MISMATCH);
    pad = [...Cp932.encodeChar('　')!];
  } else if (kind === 'C') {
    pad = [0x20];
  } else {
    if (value === '') return new Array<number>(ln).fill(0x20);
    let t = value;
    let neg = false;
    if (kind === 'S' && t[0] === '-') {
      neg = true;
      t = t.slice(1);
    }
    if (t === '' || ![...t].every(isDigit)) throw invalid(name, '数字の項目の値が数字ではありません', ec.VALUE_NOT_A_NUMBER);
    t = t.replace(/^0+/, '') || '0';
    if (t === '0') neg = false;
    const digits = (neg ? '-' : '') + t;
    if (digits.length > ln) throw rangeError('桁があふれます', ec.DIGITS_OVERFLOW);
    const s = neg ? '-' + '0'.repeat(ln - digits.length) + t : '0'.repeat(ln - digits.length) + t;
    return Array.from(s, (c) => c.charCodeAt(0));
  }
  if (b.length > ln) throw rangeError('項目の長さを超えています', ec.VALUE_TOO_LONG);
  const reps = Math.floor((ln - b.length) / pad.length);
  for (let i = 0; i < reps; i++) for (const x of pad) b.push(x);
  return b;
}

function joinBytes(spec: string, table: readonly (readonly string[])[]): Uint8Array {
  needColumns(table, 2); // 行の列の数が決まった形（名前|値）と違う（!PROTOCOL）。引数の形なので spec の検査より先
  const fields = parseSpecDef(spec);
  const vals = new Map<string, string>();
  for (const row of table) {
    if (vals.has(row[0]!)) throw invalid(row[0]!, '項目の名前が定義と合いません', ec.FIELD_NAME_MISMATCH);
    vals.set(row[0]!, row[1]!);
  }
  const names = new Set<string>();
  for (const f of fields) if (f[0][0] !== '_') names.add(f[0]);
  for (const k of vals.keys()) if (!names.has(k)) throw invalid(k, '項目の名前が定義と合いません', ec.FIELD_NAME_MISMATCH);
  const buf = new Array<number>(recLen(fields)).fill(0x20);
  for (const [name, pos, ln, kind] of fields) {
    if (name[0] === '_') continue;
    if (!vals.has(name)) throw invalid(name, '項目の名前が定義と合いません', ec.FIELD_NAME_MISMATCH);
    const e = encodeField(name, vals.get(name)!, ln, kind);
    for (let i = 0; i < e.length; i++) buf[pos - 1 + i] = e[i]!;
  }
  return Uint8Array.from(buf);
}

/** 固定長のレコード。spec は `名前:位置:長さ:種類` を `,` でつなぐ */
export class FixedRecord {
  /** レコードの長さ（バイト） */
  static recordLength(spec: string): bigint {
    try {
      return BigInt(recLen(parseSpecDef(spec)));
    } catch (err) {
      throw lookAt(err, ec.LOOK_RECORD_RECORD_LENGTH, [spec]);
    }
  }

  /** 1 行（文字列）を項目に切る → [[名前, 値], …]（名前が `_` で始まる項目は含めない）。CP932 に無い文字は !INVALID@位置・長さの違いは !PARSE */
  static split(line: string, spec: string): string[][] {
    try {
      parseSpecDef(spec);
      return splitBytes(Uint8Array.from(lineBytes(line)), spec);
    } catch (err) {
      throw lookAt(err, ec.LOOK_RECORD_SPLIT, [line, spec]);
    }
  }

  /** 1 レコード（CP932 のバイト列）を項目に切る */
  static splitHex(data: Uint8Array, spec: string): string[][] {
    try {
      return splitBytes(data, spec);
    } catch (err) {
      throw lookAt(err, ec.LOOK_RECORD_SPLIT_HEX, [data, spec]);
    }
  }

  /** 項目の表（[[名前, 値], …]）からレコードのバイト列を作る。足りない項目・知らない名前・重複は !INVALID@名前 */
  static joinHex(spec: string, table: readonly (readonly string[])[]): Uint8Array {
    try {
      return joinBytes(spec, table);
    } catch (err) {
      throw lookAt(err, ec.LOOK_RECORD_JOIN_HEX, [spec, table]);
    }
  }

  /** 項目の表からレコードの文字列を作る（CP932 で読み戻した文字列） */
  static join(spec: string, table: readonly (readonly string[])[]): string {
    try {
      const b = joinBytes(spec, table);
      const out: string[] = [];
      let i = 0;
      while (i < b.length) {
        const [c, n] = Cp932.decodeAt(b, i);
        out.push(c!);
        i += n;
      }
      return out.join('');
    } catch (err) {
      throw lookAt(err, ec.LOOK_RECORD_JOIN, [spec, table]);
    }
  }
}
