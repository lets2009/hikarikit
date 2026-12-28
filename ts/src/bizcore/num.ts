// 整数の部品: 64 ビットの範囲・ASCII の整数の読み取り・端数処理・muldiv（docs/boundary-rules.md §2・§3）。
// TypeScript の bigint は桁数の上限が無いので、小さな多倍長の部品（§3.3b）の代わりにそのまま使う。
//
// 端数処理の番号（どのモジュールも同じ）:
//   0 切り捨て・1 四捨五入（半分は 0 から遠い方）・2 切り上げ・3 銀行型（半分は偶数へ）・4 五捨六入（半分は 0 に近い方）。
//   **負の数は 0 を中心に対称**（絶対値で処理して符号を戻す。money の tax.round と同じ）。
import { invalid, rangeError } from './errors.js';
import type { HikariKitError } from './errors.js';
import * as ec from './error_codes.js';
import * as com from '../com_error_codes.js';

export const INT64_MAX = (1n << 63n) - 1n;
export const INT64_MIN = -(1n << 63n);
export const INT32_MAX = (1n << 31n) - 1n;
export const INT32_MIN = -(1n << 31n);

export const ROUND_DOWN = 0;
export const HALF_UP = 1;
export const ROUND_UP = 2;
export const HALF_EVEN = 3;
export const HALF_DOWN = 4;

/** 絶対値 */
export function absB(x: bigint): bigint {
  return x < 0n ? -x : x;
}

/** 床の割り算（Python の `//`。d は 0 でない） */
export function floorDiv(a: bigint, d: bigint): bigint {
  let q = a / d;
  if ((a % d !== 0n) && ((a < 0n) !== (d < 0n))) q -= 1n;
  return q;
}

/** 割る数と同じ符号の余り（Python の `%`） */
export function floorMod(a: bigint, d: bigint): bigint {
  const r = a % d;
  return r !== 0n && ((r < 0n) !== (d < 0n)) ? r + d : r;
}

/** 2 進の桁数（0 は 0） */
export function bitLength(n: bigint): number {
  const a = absB(n);
  return a === 0n ? 0 : a.toString(2).length;
}

/** 空でなく、ASCII の 0〜9 だけか（全角数字・ほかの文字の数字は数字としない） */
export function isAsciiDigits(s: string): boolean {
  if (s.length === 0) return false;
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i);
    if (c < 48 || c > 57) return false;
  }
  return true;
}

/** |x| が 2^63−1 を超えたら !RANGE（64 ビットの最小値 −2^63 も使わない）。x を返す */
export function checkI64(x: bigint, error?: HikariKitError | Error): bigint {
  if (x > INT64_MAX || x < -INT64_MAX) {
    throw error !== undefined ? error : rangeError('64 ビットの整数に入りません', ec.INT64_OVERFLOW);
  }
  return x;
}

/** long の引数の −2^63 はどの関数でも受けない（!INVALID。docs/boundary-rules.md §3.1） */
export function checkLongArg(x: bigint): bigint {
  if (x === INT64_MIN) throw invalid(null, '64 ビットの最小値は受けません', com.INT64_MIN);
  return x;
}

/** 端数処理の番号が 0〜3（allowHalfDown なら 0〜4）でなければ !INVALID。番号を number で返す */
export function checkRoundMode(mode: number | bigint, allowHalfDown = false): number {
  const m = typeof mode === 'bigint' ? Number(mode) : mode;
  if (!Number.isInteger(m) || m < 0 || m > (allowHalfDown ? 4 : 3)) {
    throw invalid(null, '端数処理の番号が不正です', com.BAD_ENUM);
  }
  return m;
}

/** n ÷ d（d > 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す（0 を中心に対称） */
export function roundDiv(n: bigint, d: bigint, mode: number): bigint {
  if (d <= 0n) throw invalid(null, '割る数が 0 以下です', ec.BAD_DIVISOR);
  const a = n < 0n ? -n : n;
  const q = a / d;
  const r = a % d;
  let up: boolean;
  if (r === 0n || mode === ROUND_DOWN) {
    up = false;
  } else if (mode === ROUND_UP) {
    up = true;
  } else {
    const twice = 2n * r;
    if (twice !== d) {
      up = twice > d;
    } else if (mode === HALF_UP) {
      up = true;
    } else if (mode === HALF_EVEN) {
      up = q % 2n === 1n;
    } else if (mode === HALF_DOWN) {
      up = false;
    } else {
      throw invalid(null, '端数処理の番号が不正です', com.BAD_ENUM);
    }
  }
  if (mode !== ROUND_DOWN && mode !== HALF_UP && mode !== ROUND_UP && mode !== HALF_EVEN && mode !== HALF_DOWN) {
    throw invalid(null, '端数処理の番号が不正です', com.BAD_ENUM);
  }
  const v = up ? q + 1n : q;
  return n < 0n ? -v : v;
}

/** a × b ÷ c（c > 0）を端数処理した整数。答えの絶対値が limit（既定 2^63−1）を超えたら !RANGE */
export function muldiv(a: bigint, b: bigint, c: bigint, mode: number, limit: bigint = INT64_MAX): bigint {
  const v = roundDiv(a * b, c, mode);
  if (v > limit || v < -limit) throw rangeError('答えが範囲に入りません', ec.ANSWER_OUT_OF_RANGE);
  return v;
}

/** n（0 以上）の平方根の整数部（ニュートン法。浮動小数点を使わない） */
export function isqrt(n: bigint): bigint {
  if (n < 0n) throw invalid(null, '負の数の平方根です', ec.NEGATIVE_SQRT);
  if (n === 0n) return 0n;
  let x = 1n << BigInt(Math.floor((bitLength(n) + 1) / 2));
  for (;;) {
    const y = (x + n / x) >> 1n;
    if (y >= x) return x;
    x = y;
  }
}

const INT_RE = /^-?[0-9]+$/;

/**
 * 文字列の中の整数（spec・表の欄など）。形は `-?[0-9]+`（ASCII だけ。`+`・空白・全角は不可）で 18 桁まで。
 * 形の誤り・18 桁を超える・lo 未満は !INVALID@where。hi を超えると !INVALID@where（rangeIsError なら !RANGE）。
 */
export function parseAsciiInt(
  s: string,
  lo: bigint | number | null = null,
  hi: bigint | number | null = null,
  where: string | null = null,
  rangeIsError = false,
): bigint {
  if (typeof s !== 'string' || !INT_RE.test(s) || (s.startsWith('-') ? s.length - 1 : s.length) > 18) {
    throw invalid(where, '整数ではありません', ec.NOT_INTEGER);
  }
  const v = BigInt(s);
  if (lo !== null && v < BigInt(lo)) throw invalid(where, '範囲の外です', ec.INTEGER_NOT_ALLOWED);
  if (hi !== null && v > BigInt(hi)) {
    if (rangeIsError) throw rangeError('範囲の外です', ec.INTEGER_TOO_LARGE);
    throw invalid(where, '範囲の外です', ec.INTEGER_NOT_ALLOWED);
  }
  return v;
}
