import { daysInMonth, formatDays, fromDays, parseInput, toDays, weekday } from './civil.js';
import type { DateInput } from './civil.js';
import { adjustOfCode } from './adjust.js';
import type { Adjust } from './adjust.js';
import { nameOfDays } from './holidays.js';
import { HikariKitDateError } from './error.js';
import * as ec from './error_codes.js';
import { lookAt, lookDate, lookEnum } from '../com_error_detail.js';

/** 土曜 */
export const OFF_SAT = 0x01;
/** 日曜 */
export const OFF_SUN = 0x02;
/** 祝日・休日 */
export const OFF_HOLIDAY = 0x04;
/** 12/29〜1/3（官公庁・多くの会社） */
export const OFF_YEAREND = 0x08;
/** 12/31〜1/3（銀行） */
export const OFF_BANK = 0x10;

/** 休みが続きすぎる設定で止まらないための上限 */
const MAX_CONSECUTIVE_OFF = 366;

/**
 * 営業日のカレンダー。変更できない（作ったあとで中身は変わらない）。
 *
 * ```ts
 * const cal = BusinessCalendar.STANDARD;                       // 土日祝休み
 * const company = BusinessCalendar.GOVERNMENT                  // ＋年末年始
 *   .withClosedDays(['2026-08-13']);                           // ＋会社の休み
 * const d = cal.addBusinessDays('2026-12-25', 3);              // '2026-12-30'
 * ```
 *
 * 日付は 'YYYY-MM-DD' の文字列か `{ year, month, day }` で渡し、結果は 'YYYY-MM-DD' の文字列。
 */
export class BusinessCalendar {
  /** 土日祝休み */
  static readonly STANDARD: BusinessCalendar = BusinessCalendar.of(OFF_SAT | OFF_SUN | OFF_HOLIDAY);
  /** 土日祝と 12/29〜1/3 が休み */
  static readonly GOVERNMENT: BusinessCalendar = BusinessCalendar.of(OFF_SAT | OFF_SUN | OFF_HOLIDAY | OFF_YEAREND);
  /** 土日祝と 12/31〜1/3 が休み（銀行） */
  static readonly BANK: BusinessCalendar = BusinessCalendar.of(OFF_SAT | OFF_SUN | OFF_HOLIDAY | OFF_BANK);

  private readonly flagBits: number;
  private readonly closed: ReadonlySet<number>;

  private constructor(flags: number, closed: ReadonlySet<number>) {
    this.flagBits = flags;
    this.closed = closed;
  }

  /** OFF_* の組み合わせから作る */
  static of(flags: number): BusinessCalendar {
    return new BusinessCalendar(flags, new Set<number>());
  }

  /** 会社独自の休み（創立記念日・夏季休業など）を足したカレンダーを返す */
  withClosedDays(days: Iterable<DateInput>): BusinessCalendar {
    const s = new Set<number>(this.closed);
    for (const d of days) {
      s.add(parseInput(d));
    }
    return new BusinessCalendar(this.flagBits, s);
  }

  /** OFF_* の組み合わせ */
  get flags(): number {
    return this.flagBits;
  }

  /** 営業日なら true。祝日を見る設定で範囲外の年は RANGE */
  isBusinessDay(date: DateInput): boolean {
    try {
      return this.isBusinessDays(parseInput(date));
    } catch (err) {
      throw lookAt(err, ec.LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY, [lookDate(date)]);
    }
  }

  private isBusinessDays(n: number): boolean {
    const w = weekday(n);
    const c = fromDays(n);
    const f = this.flagBits;
    if ((f & OFF_SAT) !== 0 && w === 6) {
      return false;
    }
    if ((f & OFF_SUN) !== 0 && w === 0) {
      return false;
    }
    if ((f & OFF_YEAREND) !== 0 && ((c.m === 12 && c.d >= 29) || (c.m === 1 && c.d <= 3))) {
      return false;
    }
    if ((f & OFF_BANK) !== 0 && ((c.m === 12 && c.d === 31) || (c.m === 1 && c.d <= 3))) {
      return false;
    }
    if ((f & OFF_HOLIDAY) !== 0 && nameOfDays(n) !== null) {
      return false;
    }
    return !this.closed.has(n);
  }

  private step(n: number, step: number): number {
    let d = n;
    for (let i = 0; i < MAX_CONSECUTIVE_OFF; i++) {
      d += step;
      const y = fromDays(d).y;
      if (y < 1 || y > 9999) {
        throw new HikariKitDateError('RANGE', '日付が範囲外になりました', ec.DATE_OUT_OF_RANGE);
      }
      if (this.isBusinessDays(d)) {
        return d;
      }
    }
    throw new HikariKitDateError('INVALID', '営業日が見つかりません（休みが続きすぎます）', ec.NO_BUSINESS_DAY);
  }

  /** n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ） */
  addBusinessDays(date: DateInput, n: number): string {
    try {
      let d = parseInput(date);
      if (!Number.isInteger(n)) {
        throw new HikariKitDateError('INVALID', '営業日数は整数で指定してください');
      }
      const s = n >= 0 ? 1 : -1;
      for (let i = 0, cnt = Math.abs(n); i < cnt; i++) {
        d = this.step(d, s);
      }
      return formatDays(d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS, [lookDate(date), n]);
    }
  }

  /** 休みの日を営業日に寄せる。営業日ならそのまま。mode は Adjust か、0〜4 の番号 */
  adjust(date: DateInput, mode: Adjust | number): string {
    try {
      const n = parseInput(date);
      const m: Adjust = typeof mode === 'number' ? adjustOfCode(mode) : mode;
      return formatDays(this.adjustDays(n, m));
    } catch (err) {
      throw lookAt(err, ec.LOOK_BUSINESS_CALENDAR_ADJUST, [lookDate(date), lookEnum(mode, [[0, 'NONE'], [1, 'FOLLOWING'], [2, 'PRECEDING'], [3, 'MODIFIED_FOLLOWING'], [4, 'MODIFIED_PRECEDING']])]);
    }
  }

  private adjustDays(n: number, mode: Adjust): number {
    if (mode === 'NONE' || this.isBusinessDays(n)) {
      return n;
    }
    switch (mode) {
      case 'FOLLOWING':
        return this.step(n, 1);
      case 'PRECEDING':
        return this.step(n, -1);
      case 'MODIFIED_FOLLOWING': {
        const f = this.step(n, 1);
        return fromDays(f).m === fromDays(n).m ? f : this.step(n, -1);
      }
      case 'MODIFIED_PRECEDING': {
        const p = this.step(n, -1);
        return fromDays(p).m === fromDays(n).m ? p : this.step(n, 1);
      }
      default:
        throw new HikariKitDateError('INVALID', '寄せ方が不正です: ' + String(mode));
    }
  }

  /** from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ） */
  countBusinessDays(from: DateInput, to: DateInput): number {
    try {
      let a = parseInput(from);
      let b = parseInput(to);
      let sign = 1;
      if (a > b) {
        const t = a;
        a = b;
        b = t;
        sign = -1;
      }
      let c = 0;
      for (let d = a; d <= b; d++) {
        if (this.isBusinessDays(d)) {
          c++;
        }
      }
      return c * sign;
    } catch (err) {
      throw lookAt(err, ec.LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS, [lookDate(from), lookDate(to)]);
    }
  }

  /**
   * 締め日・支払日の計算（例: 20日締め翌月10日払い）。
   *
   * @param date        取引日（納品日・請求日など）
   * @param closingDay  締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
   * @param monthsAfter 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）
   * @param payDay      支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
   * @param mode        支払日が休みのときの寄せ方（既定は寄せない）
   */
  paymentDate(date: DateInput, closingDay: number, monthsAfter: number, payDay: number,
              mode: Adjust | number = 'NONE'): string {
    try {
      const n = parseInput(date);
      if (!Number.isInteger(closingDay) || !Number.isInteger(monthsAfter) || !Number.isInteger(payDay)
          || closingDay < 0 || (closingDay > 31 && closingDay !== 99) || payDay < 0 || (payDay > 31 && payDay !== 99) || monthsAfter < 0 || monthsAfter > 120) {
        throw new HikariKitDateError('INVALID', '締め日・支払日の指定が不正です', ec.BAD_PAYMENT_TERMS);
      }
      const m: Adjust = typeof mode === 'number' ? adjustOfCode(mode) : mode;
      const c = fromDays(n);
      let y = c.y;
      let mo = c.m;
      const len = daysInMonth(y, mo);
      const close = (closingDay === 0 || closingDay > len) ? len : closingDay;
      let add = monthsAfter;
      if (c.d > close) {
        add++;
      }
      const total = y * 12 + (mo - 1) + add;
      y = Math.floor(total / 12);
      mo = (total % 12) + 1;
      if (y > 9999) {
        throw new HikariKitDateError('RANGE', '日付が範囲外になりました', ec.DATE_OUT_OF_RANGE);
      }
      const plen = daysInMonth(y, mo);
      const pd = (payDay === 0 || payDay > plen) ? plen : payDay;
      return formatDays(this.adjustDays(toDays(y, mo, pd), m));
    } catch (err) {
      throw lookAt(err, ec.LOOK_BUSINESS_CALENDAR_PAYMENT_DATE, [lookDate(date), closingDay, monthsAfter, payDay, lookEnum(mode, [[0, 'NONE'], [1, 'FOLLOWING'], [2, 'PRECEDING'], [3, 'MODIFIED_FOLLOWING'], [4, 'MODIFIED_PRECEDING']])]);
    }
  }

  /**
   * その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
   * n=0 や、その月の営業日の数を超える n は INVALID。
   */
  nthBusinessDayOfMonth(year: number, month: number, n: number): string {
    try {
      if (!Number.isInteger(n) || !Number.isInteger(month) || !Number.isInteger(year) || n === 0 || month < 1 || month > 12) {
        throw new HikariKitDateError('INVALID', 'n または月が不正です', ec.BAD_NTH_OR_MONTH);
      }
      if (year < 1 || year > 9999) {
        throw new HikariKitDateError('RANGE', '年は 1〜9999 だけ扱えます', ec.YEAR_OUT_OF_RANGE);
      }
      const len = daysInMonth(year, month);
      let count = 0;
      const target = Math.abs(n);
      for (let i = 1; i <= len; i++) {
        const d = toDays(year, month, n > 0 ? i : len + 1 - i);
        if (this.isBusinessDays(d) && ++count === target) {
          return formatDays(d);
        }
      }
      throw new HikariKitDateError('INVALID', year + '年' + month + '月の営業日は ' + count + ' 日しかありません', ec.NOT_ENOUGH_BUSINESS_DAYS);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH, [year, month, n]);
    }
  }

  /** その月の最初の営業日 */
  firstBusinessDayOfMonth(year: number, month: number): string {
    return this.nthBusinessDayOfMonth(year, month, 1);
  }

  /** その月の最後の営業日（月末の営業日） */
  lastBusinessDayOfMonth(year: number, month: number): string {
    return this.nthBusinessDayOfMonth(year, month, -1);
  }
}
