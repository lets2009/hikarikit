// 消費税と端数処理。金額はすべて bigint（円）で、浮動小数点は使わない。
import { HikariKitMoneyError } from './error.js';
import type { Rounding } from './rounding.js';
import { roundingCode } from './rounding.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt, lookEnum } from '../com_error_detail.js';

/** 扱う金額の絶対値の上限（この値未満）＝ 1,000 兆円 */
export const LIMIT = 1_000_000_000_000_000n;

function abs(a: bigint): bigint {
  return a < 0n ? -a : a;
}

/** numerator / denominator を端数処理して整数にする（denominator は正。正でなければ INVALID） */
export function round(numerator: bigint, denominator: bigint, mode: Rounding): bigint {
  try {
    roundingCode(mode);
    if (typeof numerator !== 'bigint' || typeof denominator !== 'bigint') {
      throw new HikariKitMoneyError('INVALID', '金額は bigint で指定してください');
    }
    if (denominator <= 0n) {
      throw new HikariKitMoneyError('INVALID', '割る数は正にしてください', ec.DENOMINATOR_NOT_POSITIVE);
    }
    if (numerator < -9_223_372_036_854_775_807n) {
      // 64 ビットの最小値は符号を変えられない（多くの言語であふれる）。整数の引数は ±(2^63−1) まで（docs/boundary-rules.md の 3）
      throw new HikariKitMoneyError('INVALID', '範囲外です: ' + numerator, com.INT64_MIN);
    }
    const a = abs(numerator);
    const q = a / denominator;
    const r = a % denominator;
    let up: boolean;
    switch (mode) {
      case 'DOWN':
        up = false;
        break;
      case 'UP':
        up = r > 0n;
        break;
      case 'HALF_UP':
        up = r >= denominator - r; // 2r >= d
        break;
      default: // HALF_EVEN
        up = r > denominator - r || (r === denominator - r && q % 2n === 1n);
        break;
    }
    const v = up ? q + 1n : q;
    return numerator < 0n ? -v : v;
  } catch (err) {
    throw lookAt(err, ec.LOOK_TAX_ROUND, [numerator, denominator, lookEnum(mode, [[0, 'DOWN'], [1, 'HALF_UP'], [2, 'UP'], [3, 'HALF_EVEN']])]);
  }
}

/** 税抜金額の消費税（外税）。税込は net ＋ 戻り値 */
export function taxOfNet(net: bigint, rate: number, mode: Rounding): bigint {
  try {
    checkAmount(net);
    checkRate(rate);
    return round(net * BigInt(rate), 100n, mode);
  } catch (err) {
    throw lookAt(err, ec.LOOK_TAX_TAX_OF_NET, [net, rate, lookEnum(mode, [[0, 'DOWN'], [1, 'HALF_UP'], [2, 'UP'], [3, 'HALF_EVEN']])]);
  }
}

/** 税抜 → 税込 */
export function grossOfNet(net: bigint, rate: number, mode: Rounding): bigint {
  try {
    return net + taxOfNet(net, rate, mode);
  } catch (err) {
    throw lookAt(err, ec.LOOK_TAX_GROSS_OF_NET, [net, rate, lookEnum(mode, [[0, 'DOWN'], [1, 'HALF_UP'], [2, 'UP'], [3, 'HALF_EVEN']])]);
  }
}

/** 税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値 */
export function taxInGross(gross: bigint, rate: number, mode: Rounding): bigint {
  try {
    checkAmount(gross);
    checkRate(rate);
    return round(gross * BigInt(rate), 100n + BigInt(rate), mode);
  } catch (err) {
    throw lookAt(err, ec.LOOK_TAX_TAX_IN_GROSS, [gross, rate, lookEnum(mode, [[0, 'DOWN'], [1, 'HALF_UP'], [2, 'UP'], [3, 'HALF_EVEN']])]);
  }
}

/** 税込 → 税抜 */
export function netOfGross(gross: bigint, rate: number, mode: Rounding): bigint {
  try {
    return gross - taxInGross(gross, rate, mode);
  } catch (err) {
    throw lookAt(err, ec.LOOK_TAX_NET_OF_GROSS, [gross, rate, lookEnum(mode, [[0, 'DOWN'], [1, 'HALF_UP'], [2, 'UP'], [3, 'HALF_EVEN']])]);
  }
}

/** 明細 1 行（税率と金額） */
export interface Line {
  /** 税率（0〜100 の整数。%） */
  readonly rate: number;
  /** 金額（円） */
  readonly amount: bigint;
}

/** 税率ごとの合計 */
export interface RateTotal {
  readonly rate: number;
  /** 税抜の合計 */
  readonly net: bigint;
  /** 消費税 */
  readonly tax: bigint;
  /** 税込の合計 */
  readonly gross: bigint;
}

/**
 * インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
 *
 * @param lines 明細（税率と金額）
 * @param inclusive true なら明細の金額は税込、false なら税抜
 * @returns 税率の大きい順の合計（10% → 8% → …）
 */
export function invoice(lines: readonly Line[], inclusive: boolean, mode: Rounding): RateTotal[] {
  try {
    const totals = new Map<number, bigint>();
    for (const l of lines) {
      checkAmount(l.amount);
      checkRate(l.rate);
      totals.set(l.rate, (totals.get(l.rate) ?? 0n) + l.amount);
    }
    const out: RateTotal[] = [];
    for (const rate of [...totals.keys()].sort((a, b) => b - a)) {
      const t = totals.get(rate)!;
      if (inclusive) {
        const tax = taxInGross(t, rate, mode);
        out.push({ rate, net: t - tax, tax, gross: t });
      } else {
        const tax = taxOfNet(t, rate, mode);
        out.push({ rate, net: t, tax, gross: t + tax });
      }
    }
    return out;
  } catch (err) {
    throw lookAt(err, ec.LOOK_TAX_INVOICE, [lines, inclusive, lookEnum(mode, [[0, 'DOWN'], [1, 'HALF_UP'], [2, 'UP'], [3, 'HALF_EVEN']])]);
  }
}

function checkAmount(a: bigint): void {
  if (typeof a !== 'bigint') {
    throw new HikariKitMoneyError('INVALID', '金額は bigint で指定してください');
  }
  if (a <= -LIMIT || a >= LIMIT) {
    throw new HikariKitMoneyError('RANGE', '金額が範囲外です（絶対値 1,000 兆円未満）', ec.AMOUNT_OUT_OF_RANGE);
  }
}

function checkRate(rate: number): void {
  if (!Number.isInteger(rate) || rate < 0 || rate > 100) {
    throw new HikariKitMoneyError('INVALID', '税率が範囲外です（0〜100）', ec.RATE_OUT_OF_RANGE);
  }
}
