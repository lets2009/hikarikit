// 日割り（関数 id `dates.terms.prorate`・`dates.terms.prorate_business`）。
import { invalid, rangeError, roundDiv } from '../bizcore/index.js';
import { dim, fromOrd, ordOf, toOrd } from '../dates_calc/core.js';
import { isBusinessDay, needEnum, parseCalendar } from './util.js';
import * as cec from '../dates_calc/error_codes.js';
import * as ec from './error_codes.js';
import { lookAt, lookDate } from '../com_error_detail.js';

/** 日割りの金額の上限 */
const AMOUNT_MAX = 10n ** 12n;

function prorateArgs(amount: bigint, a: number, b: number): [number, number, number, number] {
  if (amount < 0n) throw invalid(null, '金額が負です', ec.NEGATIVE_AMOUNT);
  if (amount > AMOUNT_MAX) throw rangeError('金額は 10^12 までです', ec.AMOUNT_TOO_LARGE);
  if (a > b) throw invalid(null, '開始が終了より後です', cec.END_BEFORE_START);
  const [ya, ma, da] = fromOrd(a);
  const [yb, mb, db] = fromOrd(b);
  if (ya !== yb || ma !== mb) throw invalid(null, '開始と終了は同じ月です', ec.NOT_SAME_MONTH);
  return [ya, ma, da, db];
}

/** 日割りの計算。金額は円の整数、期間は同じ月の中の 2 日（両端を含む）。端数処理 mode: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型 */
export class Prorate {
  /**
   * 月額 amount を fromDate〜toDate の日数で日割りする。basis: 0 その月の日数で割る・1 30 日で割る（30 日を超えない）。
   * 月の初日から末日までなら amount そのまま。
   */
  static prorate(amount: bigint, fromDate: string, toDate: string, basis: number, mode: number): bigint {
    try {
      needEnum(basis, [0, 1]);
      needEnum(mode, [0, 1, 2, 3]);
      const a = ordOf(fromDate);
      const b = ordOf(toDate);
      const [y, m, da, db] = prorateArgs(amount, a, b);
      const dm = dim(y, m);
      if (da === 1 && db === dm) return amount;
      const days = b - a + 1;
      if (basis === 0) return roundDiv(amount * BigInt(days), BigInt(dm), mode);
      return roundDiv(amount * BigInt(Math.min(days, 30)), 30n, mode);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_PRORATE, [amount, lookDate(fromDate), lookDate(toDate), basis, mode]);
    }
  }

  /** 月額 amount を営業日の数で日割りする（その月の営業日のうち fromDate〜toDate にある日数 ÷ その月の営業日数） */
  static prorateBusiness(amount: bigint, fromDate: string, toDate: string, calendar: string, mode: number): bigint {
    try {
      needEnum(mode, [0, 1, 2, 3]);
      const a = ordOf(fromDate);
      const b = ordOf(toDate);
      const [y, m] = prorateArgs(amount, a, b);
      const cal = parseCalendar(calendar);
      const first = toOrd(y, m, 1);
      const last = toOrd(y, m, dim(y, m));
      let den = 0;
      for (let n = first; n <= last; n++) if (isBusinessDay(cal, n)) den++;
      if (den === 0) throw invalid(null, 'その月に営業日がありません', ec.NO_BUSINESS_DAY_IN_MONTH);
      let num = 0;
      for (let n = a; n <= b; n++) if (isBusinessDay(cal, n)) num++;
      return roundDiv(amount * BigInt(num), BigInt(den), mode);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_PRORATE_BUSINESS, [amount, lookDate(fromDate), lookDate(toDate), calendar, mode]);
    }
  }
}
