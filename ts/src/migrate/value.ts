// 項目の値の変換: 空・真偽・数のゆれの読み取り、桁数・文字数・型の範囲への収め方、文字列の切り出し（仕様は 説明書_データ移行モジュール.md）。
import { invalid, rangeError } from '../bizcore/index.js';
import {
  MAX_DIGITS, MAX_LEN, charLen, fmtDec, isBlank, ndigits, parseBool, readNumber, rescale, surrogateFree, textLength,
} from './core.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

function needMode4(m: number): void {
  if (m !== 0 && m !== 1 && m !== 2 && m !== 3) throw invalid(null, '区分の番号が表にありません', com.BAD_ENUM);
}

const babs = (a: bigint): bigint => (a < 0n ? -a : a);

/** 項目の値 1 つの変換（関数 id `migrate.value.*`） */
export class MigrateValue {
  /** 空のゆれ（空・NULL・-・n/a など）かどうか調べる */
  static isBlank(t: string): boolean {
    return isBlank(t);
  }

  /** 真偽のゆれ（1・Y・有・○ など）を真偽にする */
  static parseBool(t: string): boolean | null {
    try {
      return parseBool(t);
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_PARSE_BOOL, [t]);
    }
  }

  /** 数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする */
  static parseNumber(t: string, mode: number): string {
    try {
      if (mode !== 0 && mode !== 1 && mode !== 2) throw invalid(null, '区分の番号が表にありません', com.BAD_ENUM);
      const [v, s] = readNumber(t, mode);
      return fmtDec(v, s);
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_PARSE_NUMBER, [t, mode]);
    }
  }

  /** 小数点以下の桁数をそろえる（端数処理を選ぶ） */
  static setScale(t: string, scale: number, mode: number): string {
    try {
      if (scale < 0 || scale > 18) throw invalid(null, '引数の指定が不正です', ec.BAD_ARGUMENT);
      needMode4(mode);
      const [v, s] = readNumber(t, 0);
      const r = rescale(v, s, scale, mode);
      if (ndigits(r) > MAX_DIGITS) throw rangeError('数の桁が多すぎます', ec.NUMBER_TOO_LONG);
      return fmtDec(r, scale);
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_SET_SCALE, [t, scale, mode]);
    }
  }

  /** DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り） */
  static fitDecimal(t: string, prec: number, scale: number, mode: number): string {
    try {
      if (prec < 1 || prec > MAX_DIGITS || scale < 0 || scale > prec) throw invalid(null, '引数の指定が不正です', ec.BAD_ARGUMENT);
      needMode4(mode);
      const [v, s] = readNumber(t, 0);
      const r = rescale(v, s, scale, mode);
      // 整数部の桁数（整数部が 0 なら 0 桁）が prec − scale を超えたら範囲外
      const ip = babs(r) / 10n ** BigInt(scale);
      if ((ip !== 0n ? ip.toString().length : 0) > prec - scale) throw rangeError('DECIMAL に収まりません', ec.DECIMAL_OVERFLOW);
      return fmtDec(r, scale);
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_FIT_DECIMAL, [t, prec, scale, mode]);
    }
  }

  /** 整数の型（8・16・32・64 ビット）に収まるか確かめる */
  static fitInt(t: string, bits: number, signed: boolean): string {
    try {
      if (bits !== 8 && bits !== 16 && bits !== 32 && bits !== 64) throw invalid(null, '区分の番号が表にありません', com.BAD_ENUM);
      const [v] = readNumber(t, 1);
      const b = BigInt(bits);
      const lo = signed ? -(1n << (b - 1n)) : 0n;
      const hi = signed ? (1n << (b - 1n)) - 1n : (1n << b) - 1n;
      if (v < lo || v > hi) throw rangeError('整数の型に収まりません', ec.INT_OVERFLOW);
      return v.toString();
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_FIT_INT, [t, bits, signed]);
    }
  }

  /** 文字列の長さを数える（文字数・CP932 のバイト数・UTF-8 のバイト数） */
  static lengthOf(t: string, unit: number): number {
    try {
      if (unit !== 0 && unit !== 1 && unit !== 2) throw invalid(null, '区分の番号が表にありません', com.BAD_ENUM);
      surrogateFree(t);
      return textLength(t, unit);
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_LENGTH, [t, unit]);
    }
  }

  /** 文字列を上限の長さに切る／誤りにする */
  static fitText(t: string, mx: number, unit: number, mode: number): string {
    try {
      if (mx < 1) throw invalid(null, '引数の指定が不正です', ec.BAD_ARGUMENT);
      if (mx > MAX_LEN) throw rangeError('指定の値が大きすぎます', ec.VALUE_TOO_LARGE);
      if ((unit !== 0 && unit !== 1 && unit !== 2) || (mode !== 0 && mode !== 1)) throw invalid(null, '区分の番号が表にありません', com.BAD_ENUM);
      surrogateFree(t);
      const cs = Array.from(t);
      const lens = cs.map((c) => charLen(c.codePointAt(0)!, unit)); // CP932 で表せない文字があれば、長さの判定より先に !INVALID
      let total = 0;
      let k = 0;
      while (k < cs.length && total + lens[k]! <= mx) {
        total += lens[k]!;
        k += 1;
      }
      if (k < cs.length && mode === 1) throw rangeError('文字列が上限の長さを超えます', ec.TEXT_TOO_LONG);
      return cs.slice(0, k).join('');
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_FIT_TEXT, [t, mx, unit, mode]);
    }
  }

  /** 決まった幅まで詰める（ゼロ埋めなど） */
  static pad(t: string, w: number, fill: string, side: number): string {
    try {
      if (w < 0) throw invalid(null, '引数の指定が不正です', ec.BAD_ARGUMENT);
      if (w > MAX_LEN) throw rangeError('指定の値が大きすぎます', ec.VALUE_TOO_LARGE);
      if (Array.from(fill).length !== 1 || (side !== 0 && side !== 1)) throw invalid(null, '引数の指定が不正です', ec.BAD_ARGUMENT);
      const n = Array.from(t).length;
      if (n >= w) return t;
      return side === 0 ? fill.repeat(w - n) + t : t + fill.repeat(w - n);
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_PAD, [t, w, fill, side]);
    }
  }

  /** 文字列を切り出す（1 始まり・文字単位） */
  static substr(t: string, start: number, ln: number): string {
    try {
      if (start < 1 || ln < 0) throw invalid(null, '引数の指定が不正です', ec.BAD_ARGUMENT);
      if (start > MAX_LEN || ln > MAX_LEN) throw rangeError('指定の値が大きすぎます', ec.VALUE_TOO_LARGE);
      return Array.from(t).slice(start - 1, start - 1 + ln).join('');
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_SUBSTR, [t, start, ln]);
    }
  }

  /** 区切り文字で分けて n 番目を取る */
  static splitPart(t: string, delim: string, idx: number): string {
    try {
      if (delim === '' || idx < 1) throw invalid(null, '引数の指定が不正です', ec.BAD_ARGUMENT);
      if (idx > MAX_LEN) throw rangeError('指定の値が大きすぎます', ec.VALUE_TOO_LARGE);
      const parts = t.split(delim);
      return idx <= parts.length ? parts[idx - 1]! : '';
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_SPLIT_PART, [t, delim, idx]);
    }
  }
}
