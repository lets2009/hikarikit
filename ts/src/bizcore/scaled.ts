// 小数の一覧・固定小数の計算の部品（集計・分析・階層・帳票の 8 モジュール stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）。
//
// 小数は「整数（bigint）＋ 小数点以下の桁数（number）」で持つ（浮動小数点は使わない）。一覧の中の値は、いちばん桁数の多いものにそろえる（共通の桁数 S）。
// 途中の計算は 64 ビットを超えてよい（docs/boundary-rules.md §3.3・§3.3a。bigint は桁数の上限が無い）。
// **答え（と関数の決まった範囲）が 64 ビットに入るなら正しい答えを返す**。答えと範囲だけを ck で確かめる。
import { HikariKitError, invalid, rangeError } from './errors.js';
import { absB, checkI64, checkRoundMode, isqrt, roundDiv } from './num.js';
import type { Spec } from './spec.js';
import * as ec from './error_codes.js';

export const I64 = (1n << 63n) - 1n;
/** 一覧の長さ・表の行数の上限 */
export const N_MAX = 100000;
/** 小数 1 つの数字の個数の上限 */
export const DIG_TOTAL = 15;
/** 小数点以下の桁数の上限 */
export const DIG_FRAC = 9;
/** 共通の桁数にそろえた値の絶対値の上限（これ未満） */
export const SCALED_MAX = 10n ** 15n;

const DEC = /^(-?)([0-9]+)(?:\.([0-9]+))?$/;

/** 答えの確かめ。|x| が 2^63−1 を超えたら !RANGE（途中の値には使わない）。x を返す */
export function ck(x: bigint): bigint {
  return checkI64(x);
}

/** 小数の文字列 → [整数, 小数点以下の桁数]。形の誤りは !INVALID、数字が 15 個・小数が 9 桁を超えれば !RANGE */
export function parseDec(s: string): [bigint, number] {
  const m = typeof s === 'string' ? DEC.exec(s) : null;
  if (m === null) throw invalid(null, '小数ではありません', ec.NOT_DECIMAL);
  const ip = m[2]!;
  const fp = m[3] ?? '';
  if (ip.length + fp.length > DIG_TOTAL || fp.length > DIG_FRAC) throw rangeError('小数の桁が多すぎます', ec.DECIMAL_TOO_LONG);
  const v = BigInt(ip + fp);
  return [m[1] !== '' ? -v : v, fp.length];
}

/** spec の小数 → [整数, 桁数]。形・桁数の誤りは !INVALID@名前 */
export function sDec(spec: Spec, name: string): [bigint, number] {
  try {
    return parseDec(spec.get(name) as string);
  } catch (e) {
    /* node:coverage ignore next 4 */
    if (e instanceof HikariKitError) throw invalid(name, '小数の指定が不正です', ec.BAD_DECIMAL_SPEC);
    throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
  }
}

/** 桁数 sc の整数 m を桁数 S（S >= sc）にそろえる。絶対値が 10^15 以上なら !RANGE */
export function rescale(m: bigint, sc: number, S: number): bigint {
  const x = m * 10n ** BigInt(S - sc);
  if (absB(x) >= SCALED_MAX) throw rangeError('値が大きすぎます', ec.VALUE_TOO_LARGE);
  return x;
}

/** 小数の文字列の一覧 → [共通の桁数にそろえた整数の配列, S]。空の一覧は [[], 0]。件数が nmax を超えれば !RANGE */
export function parseDlist(items: readonly string[], nmax: number = N_MAX): [bigint[], number] {
  if (items.length === 0) return [[], 0];
  const ps = items.map((p) => parseDec(p));
  if (ps.length > nmax) throw rangeError('件数が多すぎます', ec.TOO_MANY_ITEMS);
  let S = 0;
  for (const [, sc] of ps) if (sc > S) S = sc;
  return [ps.map(([m, sc]) => rescale(m, sc, S)), S];
}

/** 桁数 S の整数の配列を桁数 S2（>= S）にそろえる */
export function realign(xs: readonly bigint[], S: number, S2: number): bigint[] {
  return xs.map((x) => rescale(x, S, S2));
}

/** 文字列の一覧の件数を確かめる（nmax を超えたら !RANGE） */
export function needList<T>(items: readonly T[], nmax: number = N_MAX): readonly T[] {
  if (items.length > nmax) throw rangeError('件数が多すぎます', ec.TOO_MANY_ITEMS);
  return items;
}

/** 表の行数を確かめる（nmax を超えたら !RANGE） */
export function needRows<T>(rows: readonly T[], nmax: number = N_MAX): readonly T[] {
  if (rows.length > nmax) throw rangeError('行が多すぎます', ec.TOO_MANY_ROWS);
  return rows;
}

/** [整数, 桁数] → 小数の文字列（桁数どおり。-0 は 0） */
export function fmtDec(m: bigint, sc: number): string {
  const neg = m < 0n;
  const a = neg ? -m : m;
  let body = a.toString();
  if (sc > 0) {
    body = body.padStart(sc + 1, '0');
    body = body.slice(0, body.length - sc) + '.' + body.slice(body.length - sc);
  }
  return neg && a !== 0n ? '-' + body : body;
}

/** 答えの書き出し。|m| が 2^63−1 を超えたら !RANGE */
export function fmtAns(m: bigint, sc: number): string {
  return fmtDec(ck(m), sc);
}

/** 端数処理の番号 0〜3（外は !INVALID） */
export function pMode(mode: number | bigint): number {
  return checkRoundMode(mode);
}

/** 小数点以下の桁数 0〜9（外は !INVALID） */
export function pDigits(d: number | bigint): number {
  const v = typeof d === 'bigint' ? Number(d) : d;
  if (!Number.isInteger(v) || v < 0 || v > DIG_FRAC) throw invalid(null, '桁数が 0〜9 ではありません', ec.BAD_DIGITS);
  return v;
}

/** num ÷ den × 10^e（den > 0。e は負でもよい）を端数処理した整数（答えの確かめなし。上限と比べるだけの値に使う） */
export function divRoundNock(num: bigint, den: bigint, e: number, mode: number): bigint {
  if (e >= 0) return roundDiv(num * 10n ** BigInt(e), den, mode);
  return roundDiv(num, den * 10n ** BigInt(-e), mode);
}

/** num ÷ den × 10^e を端数処理した整数。途中（num×10^e）は 64 ビットを超えてよい。答えが 64 ビットに入らなければ !RANGE */
export function divRound(num: bigint, den: bigint, e: number, mode: number): bigint {
  return ck(divRoundNock(num, den, e, mode));
}

/** 値 num ÷ (den × 10^sFrom)（den > 0）を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する */
export function scaledDiv(num: bigint, den: bigint, sFrom: number, d: number, mode: number): bigint {
  return divRound(num, den, d - sFrom, mode);
}

/**
 * sqrt(W/D) × 10^e（W >= 0, D > 0, e >= 0）を端数処理した整数。浮動小数点を使わず、整数の平方根で正確に。
 * r = isqrt(⌊W×10^2e ÷ D⌋)。四捨五入・銀行型の半分の判定は 4×W×10^2e と D×(2r+1)^2 の比べ。答えが 64 ビットに入らなければ !RANGE。
 */
export function sqrtRatioRound(W: bigint, D: bigint, e: number, mode: number): bigint {
  const X = W * 10n ** BigInt(2 * e);
  const r = isqrt(X / D);
  if (mode === 0) return ck(r);
  const exact = r * r * D === X;
  if (mode === 2) return ck(r + (exact ? 0n : 1n));
  const lhs = 4n * X;
  const rhs = D * (2n * r + 1n) ** 2n;
  const up = mode === 1 ? lhs >= rhs : lhs > rhs || (lhs === rhs && r % 2n === 1n);
  return ck(r + (up ? 1n : 0n));
}

/** 10^k（k は 0〜18。外は !RANGE） */
export function pow10(k: number): bigint {
  if (k < 0 || k > 18) throw rangeError('桁が大きすぎます');
  return 10n ** BigInt(k);
}
