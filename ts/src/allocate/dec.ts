// allocate の内部部品: 小数の文字列の読み取り・書き出しと、引数の確かめ（docs/allocate-design.md の 0）。
import { checkLongArg, formatDecimal, invalid, parseDecimalParts, rangeError } from '../bizcore/index.js';
import * as ec from './error_codes.js';
import * as bec from '../bizcore/error_codes.js';
import * as com from '../com_error_codes.js';

/** 金額（円）の絶対値はこの値未満（既存の money と同じ） */
export const AMOUNT_LIMIT = 10n ** 15n;
/** 小数点以下の桁を持つ整数（固定小数）の絶対値はこの値未満 */
export const FIXED_LIMIT = 10n ** 18n;
/** 一覧・表の行数の上限 */
export const LIST_MAX = 1000;

export const babs = (a: bigint): bigint => (a < 0n ? -a : a);
export const p10 = (n: number): bigint => 10n ** BigInt(n);

/** 列挙の番号（0〜n−1）。外は !INVALID */
export function checkEnum(v: number, n: number): number {
  if (!Number.isInteger(v) || v < 0 || v >= n) throw invalid(null, '番号が不正です', com.BAD_ENUM);
  return v;
}

/** long の一覧の要素の −2^63 は !INVALID（実行役が一覧の要素まで見ない言語のための念押し） */
export function checkLongs(xs: readonly bigint[]): readonly bigint[] {
  for (const x of xs) checkLongArg(x);
  return xs;
}

/** 一覧・表の件数の上限（1000）。超えたら !RANGE */
export function needItems<T>(xs: readonly T[]): readonly T[] {
  if (xs.length > LIST_MAX) throw rangeError('件数が多すぎます（' + LIST_MAX + ' 件まで）', bec.TOO_MANY_ITEMS);
  return xs;
}

/** 小数の文字列 → [符号つきの整数, 小数点以下の桁数]。形の誤りは !INVALID、桁数（先頭の 0 も数える）の上限超過は !RANGE */
export function parseDec(s: string, maxDigits = 18, maxFrac = 9): [bigint, number] {
  const [v, frac] = parseDecimalParts(s);
  const digits = s.length - (s.startsWith('-') ? 1 : 0) - (s.includes('.') ? 1 : 0);
  if (frac > maxFrac || digits > maxDigits) throw rangeError('桁数が多すぎます', bec.DECIMAL_TOO_LONG);
  return [v, frac];
}

export function parseDecList(items: readonly string[], maxDigits = 18, maxFrac = 9): Array<[bigint, number]> {
  needItems(items);
  return items.map((x) => parseDec(x, maxDigits, maxFrac));
}

/** 金額（円）の絶対値が 10^15 未満か。外は !RANGE */
export function amountOk(a: bigint): bigint {
  if (babs(a) >= AMOUNT_LIMIT) throw rangeError('金額が範囲の外です', ec.AMOUNT_OUT_OF_RANGE);
  return a;
}

/** 整数 u を 10^scale で割った小数の文字列（|u| は 10^18 未満。外は !RANGE） */
export function fmtDecChecked(u: bigint, scale: number): string {
  if (babs(u) >= FIXED_LIMIT) throw rangeError('結果が範囲の外です', ec.RESULT_OUT_OF_RANGE);
  return formatDecimal(u, scale);
}
