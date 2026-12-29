// 単価×数量・掛け率・値引き・利益率と値入率・原価から売価（allocate.price）。
//
// 小数の文字列は全体 18 桁・小数点以下 9 桁まで（超えたら !RANGE。形の誤りは !INVALID）。端数処理は一度だけ（結果を分数にしてから丸める）。
// 途中の積は 64 ビットを超えるが、答えだけを見る（docs/allocate-design.md の 6）。bigint でそのまま計算する。
import { checkLongArg, invalid, roundDiv } from '../bizcore/index.js';
import { amountOk, checkEnum, fmtDecChecked, p10, parseDec } from './dec.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 単価・掛け率・値引き・利益率・値入率。金額は整数（円） */
export class Price {
  /**
   * 単価（小数の文字列）× 数量（小数の文字列）= 金額（円）。どちらも負でよい。|結果| ≥ 10^15 は !RANGE。
   * rounding: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。
   */
  static lineTotal(unitPrice: string, quantity: string, rounding: number): bigint {
    try {
      checkEnum(rounding, 4);
      const [p, sp] = parseDec(unitPrice);
      const [q, sq] = parseDec(quantity);
      return amountOk(roundDiv(p * q, p10(sp + sq), rounding));
    } catch (err) {
      throw lookAt(err, ec.LOOK_PRICE_LINE_TOTAL, [unitPrice, quantity, rounding]);
    }
  }

  /** 金額 × 掛け率（%の小数。7 掛けは `70`）。rate は 0 以上（100 を超えてよい）、負は !INVALID。金額・結果は 10^15 未満 */
  static applyRate(amount: bigint, rate: string, rounding: number): bigint {
    try {
      checkEnum(rounding, 4);
      checkLongArg(amount);
      const [r, s] = parseDec(rate);
      if (r < 0n) throw invalid(null, '掛け率が負です', ec.NEGATIVE_VALUE);
      amountOk(amount);
      return amountOk(roundDiv(amount * r, 100n * p10(s), rounding));
    } catch (err) {
      throw lookAt(err, ec.LOOK_PRICE_APPLY_RATE, [amount, rate, rounding]);
    }
  }

  /**
   * 値引き後の金額。kind 0 率: 値引き額 = 金額 × 率 ÷ 100 を rounding で丸める（率は 0〜100）。
   * kind 1 額: value は整数（小数点なし）で 0〜金額。金額が負・範囲外の値は !INVALID。
   */
  static discount(amount: bigint, kind: number, value: string, rounding: number): bigint {
    try {
      checkEnum(kind, 2);
      checkEnum(rounding, 4);
      checkLongArg(amount);
      const [v, s] = parseDec(value);
      if (amount < 0n || v < 0n) throw invalid(null, '金額・値が負です', ec.NEGATIVE_VALUE);
      let d: bigint | null;
      if (kind === 0) {
        if (v > 100n * p10(s)) throw invalid(null, '率が 100 を超えています', ec.DISCOUNT_RATE_OVER_100);
        d = null;
      } else {
        if (s !== 0 || v > amount) throw invalid(null, '値引きの額が不正です', ec.DISCOUNT_AMOUNT_INVALID);
        d = v;
      }
      amountOk(amount);
      if (d === null) d = roundDiv(amount * v, 100n * p10(s), rounding);
      return amount - d;
    } catch (err) {
      throw lookAt(err, ec.LOOK_PRICE_DISCOUNT, [amount, kind, value, rounding]);
    }
  }

  /**
   * 利益率（%）→ 値入率（%）。`値入率 = 利益率 ÷ (100 − 利益率) × 100`。利益率 100 以上は !INVALID（負は可）。
   * 結果は小数点以下 scale 桁（0〜9）の文字列。
   */
  static marginToMarkup(margin: string, scale: number, rounding: number): string {
    try {
      checkEnum(rounding, 4);
      const [m, s] = parseDec(margin);
      if (scale < 0 || scale > 9 || m >= 100n * p10(s)) throw invalid(null, '桁数・利益率が不正です', ec.MARGIN_INVALID);
      return fmtDecChecked(roundDiv(100n * m * p10(scale), 100n * p10(s) - m, rounding), scale);
    } catch (err) {
      throw lookAt(err, ec.LOOK_PRICE_MARGIN_TO_MARKUP, [margin, scale, rounding]);
    }
  }

  /** 値入率（%）→ 利益率（%）。`利益率 = 値入率 ÷ (100 + 値入率) × 100`。値入率が −100 以下は !INVALID */
  static markupToMargin(markup: string, scale: number, rounding: number): string {
    try {
      checkEnum(rounding, 4);
      const [u, s] = parseDec(markup);
      if (scale < 0 || scale > 9 || 100n * p10(s) + u <= 0n) throw invalid(null, '桁数・値入率が不正です', ec.MARKUP_INVALID);
      return fmtDecChecked(roundDiv(100n * u * p10(scale), 100n * p10(s) + u, rounding), scale);
    } catch (err) {
      throw lookAt(err, ec.LOOK_PRICE_MARKUP_TO_MARGIN, [markup, scale, rounding]);
    }
  }

  /**
   * 原価 → 売価。kind 0 利益率: `売価 = 原価 ÷ (1 − 率)`（率 100 以上は !INVALID）。
   * kind 1 値入率: `売価 = 原価 × (1 + 率)`（率 −100 以下は !INVALID）。cost は 0 以上・10^15 未満、結果も 10^15 未満。
   */
  static priceFromCost(cost: bigint, kind: number, percent: string, rounding: number): bigint {
    try {
      checkEnum(kind, 2);
      checkEnum(rounding, 4);
      checkLongArg(cost);
      const [p, s] = parseDec(percent);
      const one = 100n * p10(s);
      if (cost < 0n) throw invalid(null, '原価が負です', ec.NEGATIVE_VALUE);
      if (kind === 0 && p >= one) throw invalid(null, '利益率が 100 以上です', ec.MARGIN_INVALID);
      if (kind === 1 && one + p <= 0n) throw invalid(null, '値入率が −100 以下です', ec.MARKUP_INVALID);
      amountOk(cost);
      const v = kind === 0 ? roundDiv(cost * one, one - p, rounding) : roundDiv(cost * (one + p), one, rounding);
      return amountOk(v);
    } catch (err) {
      throw lookAt(err, ec.LOOK_PRICE_PRICE_FROM_COST, [cost, kind, percent, rounding]);
    }
  }
}
