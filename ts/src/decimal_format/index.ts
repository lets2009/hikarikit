// 10 進数の形式（decimal_format）: パック 10 進（COMP-3）・ゾーン 10 進・バイナリ（COMP）。
// 設計書 docs/decimal_format-design.md・説明書 docs/decimal_format.md。
//
// COBOL・汎用機のデータとの変換。値は 64 ビットの整数（bigint）で、**小数点の位置（`V`）は持たない**。バイト列は Uint8Array。
// 符号の流儀（IBM・GnuCOBOL）の根拠は docs/research/moji-code-zaiko-tsuhan.md の 2。
// 依存: bizcore（エラー）だけ。エラーは bizcore の HikariKitError（!RANGE・!INVALID・!PARSE）。
import { HikariKitError, checkLongArg, fmod, invalid, parseError, rangeError } from '../bizcore/index.js';
import * as bec from '../bizcore/error_codes.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 桁数（PICTURE の 9 の数）の上限。値は 64 ビットの整数に入る */
const MAX_DIGITS = 18;
/** パック 10 進の読み取りで受けるバイト数（31 桁＋符号） */
const MAX_PACKED_BYTES = 16;
const MAX_ZONED_BYTES = 31;
const E18 = 10n ** 18n;

function checkDigits(digits: number): void {
  if (digits < 1 || digits > MAX_DIGITS) throw invalid(null, '桁数が 1〜18 の外です', ec.BAD_DIGIT_COUNT);
}

function checkEnum(v: number, n: number): void {
  if (!Number.isInteger(v) || v < 0 || v >= n) throw invalid(null, '番号が不正です', com.BAD_ENUM);
}

const babs = (a: bigint): bigint => (a < 0n ? -a : a);

/** 書き込む値 → [絶対値, 負か]。overflow 0 は入らなければ !RANGE、1 は PICTURE の桁数で上位を切り捨てる（TRUNC(STD)） */
function storeMagnitude(value: bigint, digits: number, signed: boolean, overflow: number): [bigint, boolean] {
  // overflow は呼び出し側が checkEnum で 0 か 1 に確かめてある
  const lim = 10n ** BigInt(digits);
  let neg = value < 0n;
  let a = babs(value);
  if (overflow === 0) {
    if (a >= lim || (neg && !signed)) throw rangeError('桁があふれます', ec.DIGITS_OVERFLOW);
    return [a, neg];
  }
  a %= lim;
  if (!signed) neg = false;
  if (a === 0n) neg = false;
  return [a, neg];
}

const hexOf = (d: Uint8Array): string => Array.from(d, (b) => b.toString(16).padStart(2, '0')).join('');

function bytesOfHex(h: string): Uint8Array {
  const out = new Uint8Array(h.length / 2);
  for (let i = 0; i < out.length; i++) out[i] = parseInt(h.slice(2 * i, 2 * i + 2), 16);
  return out;
}

// ---------------------------------------------------------------- パック 10 進（COMP-3）
/** 符号の半バイト → 負なら true・正なら false。有効でなければ null */
function packedSign(sign: number, style: number, signed: boolean): boolean | null {
  if (style === 2) return sign === 0xd; // GnuCOBOL: D なら負、それ以外はすべて正
  if (!signed) return sign === 0xf ? false : null; // 符号なし: F だけ
  if (style === 0) { // IBM NOPFD: C・D・F
    if (sign === 0xc || sign === 0xf) return false;
    return sign === 0xd ? true : null;
  }
  // IBM ALT: A〜F
  if (sign === 0xa || sign === 0xc || sign === 0xe || sign === 0xf) return false;
  return sign === 0xb || sign === 0xd ? true : null;
}

/** [絶対値の桁の文字列, 負か]。形が読めなければ !PARSE */
function packedRead(h: string, style: number, signed: boolean): [string, boolean] {
  if (h === '') throw parseError('空です', null, ec.EMPTY_DATA);
  const nib = Array.from(h, (c) => parseInt(c, 16));
  if (nib.slice(0, -1).some((d) => d > 9)) throw parseError('桁に 0〜9 以外があります', null, ec.BAD_DIGIT_BYTE);
  const neg = packedSign(nib[nib.length - 1]!, style, signed);
  if (neg === null) throw parseError('符号の半バイトが不正です', null, ec.BAD_SIGN);
  return [nib.slice(0, -1).join(''), neg];
}

/** パック 10 進（COMP-3）。1 バイトに 2 桁、最後の半バイトが符号。桁数が偶数なら先頭に 0 の半バイトを足す */
export class Packed {
  /**
   * 値をパック 10 進にする。positiveSign: 0 は C・1 は F（符号つきの正）。overflow: 0 は入らなければ !RANGE・1 は桁数で上位を切り捨てる。
   * 符号なしは符号の半バイトが F。
   */
  static encode(value: bigint, digits: number, signed: boolean, positiveSign: number, overflow: number): Uint8Array {
    try {
      checkEnum(positiveSign, 2);
      checkEnum(overflow, 2);
      checkLongArg(value);
      checkDigits(digits);
      const [a, neg] = storeMagnitude(value, digits, signed, overflow);
      let sign: number;
      if (!signed) sign = 0xf;
      else if (neg) sign = 0xd;
      else sign = positiveSign === 0 ? 0xc : 0xf;
      let nibbles = a.toString().padStart(digits, '0');
      if (digits % 2 === 0) nibbles = '0' + nibbles;
      return bytesOfHex(nibbles + '0123456789abcdef'[sign]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_PACKED_ENCODE, [value, digits, signed, positiveSign, overflow]);
    }
  }

  /**
   * パック 10 進を読む。style: 0 IBM（C・D・F）・1 IBM 拡張（A〜F）・2 GnuCOBOL（D だけ負）。
   * 読めなければ !PARSE。16 バイトを超える・18 桁を超える値は !RANGE。
   */
  static decode(data: Uint8Array, style: number, signed: boolean): bigint {
    try {
      checkEnum(style, 3);
      const h = hexOf(data);
      const [digits, neg] = packedRead(h, style, signed);
      if (h.length / 2 > MAX_PACKED_BYTES) throw rangeError('バイト数が多すぎます', ec.TOO_MANY_BYTES);
      const v = BigInt(digits); // 1 バイト以上なので桁は 1 つ以上
      if (v >= E18) throw rangeError('18 桁を超えます', ec.VALUE_TOO_MANY_DIGITS);
      return neg ? -v : v;
    } catch (err) {
      throw lookAt(err, ec.LOOK_PACKED_DECODE, [data, style, signed]);
    }
  }

  /** パック 10 進として正しいか（数値クラステスト）。形が読めなければ偽。style の番号の誤りは !INVALID */
  static isValid(data: Uint8Array, style: number, signed: boolean): boolean {
    try {
      checkEnum(style, 3);
      try {
        packedRead(hexOf(data), style, signed);
      } catch (e) {
        /* node:coverage ignore next 4 */
        if (e instanceof HikariKitError && e.kind === 'PARSE') return false;
        throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
      }
      return true;
    } catch (err) {
      throw lookAt(err, ec.LOOK_PACKED_IS_VALID, [data, style, signed]);
    }
  }
}

// ---------------------------------------------------------------- ゾーン 10 進
const POS_LETTERS = '{ABCDEFGHI';
const NEG_LETTERS = '}JKLMNOPQR';

const ALLOWED0: ReadonlyMap<number, boolean> = new Map([[0xc, false], [0xd, true], [0xf, false]]);
const ALLOWED1: ReadonlyMap<number, boolean> = new Map([[0xa, false], [0xb, true], [0xc, false], [0xd, true], [0xe, false], [0xf, false]]);

function zonedRead(h: string, style: number, signed: boolean): [string, boolean] {
  if (h === '') throw parseError('空です', null, ec.EMPTY_DATA);
  const bs: number[] = [];
  for (let i = 0; i < h.length; i += 2) bs.push(parseInt(h.slice(i, i + 2), 16));
  const digs: number[] = [];
  let neg = false;
  bs.forEach((b, i) => {
    const last = i === bs.length - 1;
    let d: number;
    if (style === 0 || style === 1) {
      const z = b >> 4;
      d = b & 15;
      if (d > 9) throw parseError('桁に 0〜9 以外があります', null, ec.BAD_DIGIT_BYTE);
      if (!last || !signed) {
        if (z !== 0xf) throw parseError('ゾーンが F ではありません', null, ec.BAD_DIGIT_BYTE);
      } else {
        const allowed = style === 0 ? ALLOWED0 : ALLOWED1;
        if (!allowed.has(z)) throw parseError('符号のゾーンが不正です', null, ec.BAD_SIGN);
        neg = allowed.get(z)!;
      }
    } else if (style === 2) {
      if (b >= 0x30 && b <= 0x39) {
        d = b - 0x30;
      } else if (last && signed && b >= 0x70 && b <= 0x79) {
        d = b - 0x70;
        neg = true;
      } else {
        throw parseError('桁が不正です', null, ec.BAD_DIGIT_BYTE);
      }
    } else if (last && signed) {
      const ch = b < 128 ? String.fromCharCode(b) : '';
      if (ch !== '' && POS_LETTERS.includes(ch)) {
        d = POS_LETTERS.indexOf(ch);
      } else if (ch !== '' && NEG_LETTERS.includes(ch)) {
        d = NEG_LETTERS.indexOf(ch);
        neg = true;
      } else {
        throw parseError('符号の文字が不正です', null, ec.BAD_SIGN);
      }
    } else if (b >= 0x30 && b <= 0x39) {
      d = b - 0x30;
    } else {
      throw parseError('桁が不正です', null, ec.BAD_DIGIT_BYTE);
    }
    digs.push(d);
  });
  return [digs.join(''), neg];
}

/** ゾーン 10 進（1 バイトに 1 桁。符号は最後の桁） */
export class Zoned {
  /**
   * 値をゾーン 10 進にする。style: 0 EBCDIC（F0〜F9・符号は最後のゾーン C/D/F）・1 EBCDIC 拡張・2 ASCII（負は 0x70〜0x79）・
   * 3 ASCII の文字の符号（正 `{` A〜I・負 `}` J〜R）。positiveSign は EBCDIC だけ（0 C・1 F）。
   */
  static encode(value: bigint, digits: number, signed: boolean, style: number, positiveSign: number, overflow: number): Uint8Array {
    try {
      checkEnum(style, 4);
      checkEnum(positiveSign, 2);
      checkEnum(overflow, 2);
      checkLongArg(value);
      checkDigits(digits);
      const [a, neg] = storeMagnitude(value, digits, signed, overflow);
      const ds = Array.from(a.toString().padStart(digits, '0'), (c) => Number(c));
      const out: number[] = [];
      const ebcdic = style === 0 || style === 1;
      ds.forEach((d, i) => {
        const last = i === digits - 1;
        if (ebcdic) {
          let zone = 0xf;
          if (last && signed) zone = neg ? 0xd : positiveSign === 0 ? 0xc : 0xf;
          out.push(zone * 16 + d);
        } else if (style === 2) {
          out.push((last && signed && neg ? 0x70 : 0x30) + d);
        } else if (last && signed) {
          out.push((neg ? NEG_LETTERS : POS_LETTERS).charCodeAt(d));
        } else {
          out.push(0x30 + d);
        }
      });
      return Uint8Array.from(out);
    } catch (err) {
      throw lookAt(err, ec.LOOK_ZONED_ENCODE, [value, digits, signed, style, positiveSign, overflow]);
    }
  }

  /** ゾーン 10 進を読む。読めなければ !PARSE。31 バイトを超える・18 桁を超える値は !RANGE */
  static decode(data: Uint8Array, style: number, signed: boolean): bigint {
    try {
      checkEnum(style, 4);
      const h = hexOf(data);
      const [digits, neg] = zonedRead(h, style, signed);
      if (h.length / 2 > MAX_ZONED_BYTES) throw rangeError('バイト数が多すぎます', ec.TOO_MANY_BYTES);
      const v = BigInt(digits);
      if (v >= E18) throw rangeError('18 桁を超えます', ec.VALUE_TOO_MANY_DIGITS);
      return neg ? -v : v;
    } catch (err) {
      throw lookAt(err, ec.LOOK_ZONED_DECODE, [data, style, signed]);
    }
  }

  /** ゾーン 10 進として正しいか。形が読めなければ偽。style の番号の誤りは !INVALID */
  static isValid(data: Uint8Array, style: number, signed: boolean): boolean {
    try {
      checkEnum(style, 4);
      try {
        zonedRead(hexOf(data), style, signed);
      } catch (e) {
        /* node:coverage ignore next 4 */
        if (e instanceof HikariKitError && e.kind === 'PARSE') return false;
        throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
      }
      return true;
    } catch (err) {
      throw lookAt(err, ec.LOOK_ZONED_IS_VALID, [data, style, signed]);
    }
  }
}

// ---------------------------------------------------------------- バイナリ（COMP）
function binSize(digits: number, table: number): number {
  if (table === 0) return digits <= 4 ? 2 : digits <= 9 ? 4 : 8; // 2-4-8（GnuCOBOL の ibm-strict と同じ）
  return digits <= 2 ? 1 : digits <= 4 ? 2 : digits <= 9 ? 4 : 8; // 1-2-4-8（GnuCOBOL の既定）
}

/** バイナリ（COMP）。桁数でバイト数が決まる（table 0 は 2-4-8・1 は 1-2-4-8） */
export class Binary {
  /** 桁数 → バイト数 */
  static size(digits: number, table: number): number {
    try {
      checkEnum(table, 2);
      checkDigits(digits);
      return binSize(digits, table);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BINARY_SIZE, [digits, table]);
    }
  }

  /** 値をバイナリにする。endian: 0 ビッグ・1 リトル。overflow: 0 入らなければ !RANGE・1 桁数で上位を切り捨てる・2 TRUNC(BIN)（バイト数の境界で切る・2 の補数） */
  static encode(value: bigint, digits: number, signed: boolean, endian: number, table: number, overflow: number): Uint8Array {
    try {
      checkEnum(endian, 2);
      checkEnum(table, 2);
      checkEnum(overflow, 3);
      checkLongArg(value);
      checkDigits(digits);
      const size = binSize(digits, table);
      const mod = 1n << BigInt(size * 8);
      let v: bigint;
      if (overflow === 2) {
        v = fmod(value, mod);
      } else {
        const [a, neg] = storeMagnitude(value, digits, signed, overflow);
        v = fmod(neg ? -a : a, mod);
      }
      const out = new Array<number>(size).fill(0);
      for (let i = 0; i < size; i++) {
        out[endian === 0 ? size - 1 - i : i] = Number((v >> BigInt(8 * i)) & 0xffn);
      }
      return Uint8Array.from(out);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BINARY_ENCODE, [value, digits, signed, endian, table, overflow]);
    }
  }

  /** バイナリを読む。長さが合わなければ !PARSE。check なら PICTURE の桁数に収まらない値は !RANGE */
  static decode(raw: Uint8Array, digits: number, signed: boolean, endian: number, table: number, check: boolean): bigint {
    try {
      checkEnum(endian, 2);
      checkEnum(table, 2);
      checkDigits(digits);
      const size = binSize(digits, table);
      if (raw.length !== size) throw parseError('バイト数が合いません', null, ec.BYTE_LENGTH_MISMATCH);
      let v = 0n;
      for (let i = 0; i < size; i++) {
        const b = endian === 0 ? raw[i]! : raw[size - 1 - i]!;
        v = (v << 8n) | BigInt(b);
      }
      if (signed && v >= 1n << BigInt(size * 8 - 1)) v -= 1n << BigInt(size * 8);
      if (babs(v) > (1n << 63n) - 1n) throw rangeError('64 ビットに入りません', bec.INT64_OVERFLOW);
      if (check && babs(v) >= 10n ** BigInt(digits)) throw rangeError('PICTURE の桁数に収まりません', ec.PICTURE_OVERFLOW);
      return v;
    } catch (err) {
      throw lookAt(err, ec.LOOK_BINARY_DECODE, [raw, digits, signed, endian, table, check]);
    }
  }
}
