// 加重平均の単価・在庫単価（移動平均法・総平均法）（allocate.average）。
//
// 根拠: 法人税法施行令 第 28 条（総平均法・移動平均法）。単価の端数処理を決めた条文は無く、引数で受ける。
// 数量は小数点以下 3 桁まで（内部は 1000 倍の整数）。
import { formatDecimal, invalid, rangeError, roundDiv } from '../bizcore/index.js';
import { AMOUNT_LIMIT, FIXED_LIMIT, checkEnum, fmtDecChecked, needItems, p10, parseDec, parseDecList } from './dec.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 在庫の数量は小数点以下 3 桁まで */
const QTY_SCALE = 3;

const sum = (xs: readonly bigint[]): bigint => xs.reduce((a, b) => a + b, 0n);

function qtyOf(cell: string): bigint {
  const [q0, s] = parseDec(cell);
  if (s > QTY_SCALE) throw invalid(null, '数量は小数点以下 3 桁までです', ec.QTY_TOO_MANY_DECIMALS);
  const q = q0 * p10(QTY_SCALE - s);
  if (q < 0n) throw invalid(null, '数量が負です', ec.NEGATIVE_VALUE);
  return q;
}

function amtOf(cell: string): bigint {
  const [a, s] = parseDec(cell);
  if (s !== 0 || a < 0n) throw invalid(null, '金額は 0 以上の整数です', ec.AMOUNT_NOT_NONNEG_INTEGER);
  return a;
}

type Row = ['I' | 'O', bigint, bigint];

/** 表の行 → [[種類, 数量×1000, 金額]]。形の誤りは !INVALID */
function rowsOf(rows: readonly (readonly string[])[], onlyIn: boolean): Row[] {
  if (rows.length === 0) throw invalid(null, '表が空です', ec.TABLE_EMPTY);
  const out: Row[] = [];
  for (const r of rows) {
    if (r.length === 3 && r[0] === 'I') {
      const q = qtyOf(r[1]!);
      const a = amtOf(r[2]!);
      if (q <= 0n) throw invalid(null, '数量が 0 以下です', ec.QTY_NOT_POSITIVE);
      out.push(['I', q, a]);
    } else if (r.length === 2 && r[0] === 'O' && !onlyIn) {
      const q = qtyOf(r[1]!);
      if (q <= 0n) throw invalid(null, '数量が 0 以下です', ec.QTY_NOT_POSITIVE);
      out.push(['O', q, 0n]);
    } else {
      throw invalid(null, '受払の行の形が不正です', ec.BAD_LEDGER_ROW);
    }
  }
  return out;
}

function priceOf(a: bigint, q: bigint, ps: number, mode: number): bigint {
  return roundDiv(a * p10(ps + QTY_SCALE), q, mode); // q は 1 以上（受入の数量は 1 以上・合計も 1 以上の在庫がある）
}

function payOf(qOut: bigint, qAll: bigint, aAll: bigint, price: bigint, ps: number, mode: number): bigint {
  if (qOut === qAll) return aAll;
  const v = roundDiv(qOut * price, p10(ps + QTY_SCALE), mode);
  return aAll < v ? aAll : v;
}

/** 加重平均・移動平均法・総平均法 */
export class Average {
  /**
   * `Σ(単価×数量) ÷ Σ数量`。単価・数量は小数の文字列の一覧（全体 12 桁・小数点以下 6 桁まで）で同じ件数・0 以上。
   * 件数 0・不一致・scale が 0〜6 の外・数量の合計 0 は !INVALID。結果は小数点以下 scale 桁の文字列（10^18 以上は !RANGE）。
   * 途中の最大は約 10^45（150 ビット）。
   */
  static weighted(prices: readonly string[], quantities: readonly string[], scale: number, rounding: number): string {
    try {
      checkEnum(rounding, 4);
      const pr = parseDecList(prices, 12, 6);
      const qs = parseDecList(quantities, 12, 6);
      if (pr.length === 0 || pr.length !== qs.length || scale < 0 || scale > 6) throw invalid(null, '件数・桁数が不正です', ec.WEIGHTED_ARGS_INVALID);
      if (pr.some(([p]) => p < 0n) || qs.some(([q]) => q < 0n)) throw invalid(null, '負の単価・数量です', ec.NEGATIVE_VALUE);
      const sp = Math.max(...pr.map(([, s]) => s));
      const sq = Math.max(...qs.map(([, s]) => s));
      const P = pr.map(([p, s]) => p * p10(sp - s));
      const Q = qs.map(([q, s]) => q * p10(sq - s));
      const sumQ = sum(Q);
      if (sumQ === 0n) throw invalid(null, '数量の合計が 0 です', ec.QTY_TOTAL_ZERO);
      const num = P.reduce((t, p, i) => t + p * Q[i]!, 0n);
      return fmtDecChecked(roundDiv(num * p10(scale), sumQ * p10(sp), rounding), scale);
    } catch (err) {
      throw lookAt(err, ec.LOOK_AVERAGE_WEIGHTED, [prices, quantities, scale, rounding]);
    }
  }

  /**
   * 移動平均法の在庫の推移。rows は `["I", 数量, 受入金額]`（受入）と `["O", 数量]`（払出）の表。
   * 結果の各行は `[在庫数量, 在庫金額, 平均単価, 払出金額]`（文字列）。在庫数量・在庫金額が 10^15 以上は !RANGE。
   */
  static moving(rows: readonly (readonly string[])[], priceScale: number, rounding: number): string[][] {
    try {
      checkEnum(rounding, 4);
      needItems(rows);
      const ps = priceScale;
      if (ps < 0 || ps > 6) throw invalid(null, '平均単価の桁数が不正です', ec.PRICE_SCALE_OUT_OF_RANGE);
      const rs = rowsOf(rows, false);
      let Q = 0n;
      let A = 0n;
      let price = 0n;
      const out: string[][] = [];
      for (const [kind, q, a] of rs) {
        let pay = 0n;
        if (kind === 'I') {
          Q += q;
          A += a;
          price = priceOf(A, Q, ps, rounding);
        } else {
          if (q > Q) throw invalid(null, '在庫より多い払出です', ec.ISSUE_MORE_THAN_STOCK);
          pay = payOf(q, Q, A, price, ps, rounding);
          Q -= q;
          A -= pay;
          if (Q === 0n) price = 0n;
        }
        if (Q >= AMOUNT_LIMIT || A >= AMOUNT_LIMIT || price >= FIXED_LIMIT) throw rangeError('在庫が範囲の外です', ec.STOCK_OUT_OF_RANGE);
        out.push([formatDecimal(Q, QTY_SCALE), A.toString(), formatDecimal(price, ps), pay.toString()]);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_AVERAGE_MOVING, [rows, priceScale, rounding]);
    }
  }

  /** 総平均法。rows は `["I", 数量, 金額]` の表（期首の繰越も I）。結果は `[平均単価, 払出金額, 期末数量, 期末金額]`（文字列） */
  static total(rows: readonly (readonly string[])[], issueQty: string, priceScale: number, rounding: number): string[] {
    try {
      checkEnum(rounding, 4);
      needItems(rows);
      const [iq0, isc] = parseDec(issueQty);
      const ps = priceScale;
      if (ps < 0 || ps > 6) throw invalid(null, '平均単価の桁数が不正です', ec.PRICE_SCALE_OUT_OF_RANGE);
      const rs = rowsOf(rows, true);
      if (isc > QTY_SCALE || iq0 < 0n) throw invalid(null, '払出数量が不正です', ec.ISSUE_QTY_INVALID);
      const iq = iq0 * p10(QTY_SCALE - isc);
      const Q = rs.reduce((t, [, q]) => t + q, 0n);
      const A = rs.reduce((t, [, , a]) => t + a, 0n);
      if (iq > Q) throw invalid(null, '払出数量が在庫より多いです', ec.ISSUE_MORE_THAN_STOCK);
      if (Q >= AMOUNT_LIMIT || A >= AMOUNT_LIMIT) throw rangeError('在庫が範囲の外です', ec.STOCK_OUT_OF_RANGE);
      const price = priceOf(A, Q, ps, rounding);
      const pay = iq > 0n ? payOf(iq, Q, A, price, ps, rounding) : 0n;
      return [fmtDecChecked(price, ps), pay.toString(), formatDecimal(Q - iq, QTY_SCALE), (A - pay).toString()];
    } catch (err) {
      throw lookAt(err, ec.LOOK_AVERAGE_TOTAL, [rows, issueQty, priceScale, rounding]);
    }
  }
}
