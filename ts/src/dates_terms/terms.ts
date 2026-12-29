// 締めと支払いの書き方・締めの期間と月度・支払日・手形のサイト（関数 id `dates.terms.parse` ほか）。
import { invalid, parseError, parseSpec, rangeError, specInt } from '../bizcore/index.js';
import { addMonthsOrd } from '../dates_calc/calc.js';
import { chk, dateOf, fmtYm, fromOrd, ordOf, parseYm, ymAdd } from '../dates_calc/core.js';
import {
  MONTH_LIMIT, SITE_DAYS_MAX, SITE_MONTHS_MAX, adjustDay, closeOf, closingOrd, digitsAt, needEnum, parseCalendar, squash,
} from './util.js';
import * as dtec from '../dates/error_codes.js';
import * as ec from './error_codes.js';
import { lookAt, lookDate } from '../com_error_detail.js';

/** close: 締め日（0 は月末）。after と pay: 締めの月から何か月後の何日（0 は月末）か。days: 締め日から何日後か（どちらか一方） */
export class TermsDef {
  constructor(readonly close: number, readonly after: number | null = null, readonly pay: number | null = null,
    readonly days: number | null = null) {}

  spec(): string {
    if (this.days !== null) return `close=${this.close};days=${this.days}`;
    return `close=${this.close};after=${this.after};pay=${this.pay}`;
  }

  japanese(): string {
    const c = this.close === 0 ? '月末' : `${this.close}日`;
    if (this.days !== null) return `${c}締め${this.days}日後払い`;
    const p = this.pay === 0 ? '末' : `${this.pay}日`;
    const after = this.after as number;
    const a = after <= 2 ? ['当月', '翌月', '翌々月'][after]! : `${after}か月後の`;
    return `${c}締め${a}${p}払い`;
  }
}

const day31 = (v: number): number => (v === 31 ? 0 : v);

function specTerms(text: string): TermsDef {
  const spec = parseSpec(text, ['close', 'after', 'pay', 'days']);
  const close = Number(specInt(spec, 'close', { lo: 0, hi: 31 }));
  if (spec.has('days')) {
    for (const k of ['after', 'pay']) if (spec.has(k)) throw invalid(k, '一緒に使えない名前が書かれています', ec.SPEC_KEY_NOT_ALLOWED);
    return new TermsDef(day31(close), null, null, Number(specInt(spec, 'days', { lo: 1, hi: SITE_DAYS_MAX })));
  }
  const after = Number(specInt(spec, 'after', { lo: 0, hi: 120 }));
  const pay = Number(specInt(spec, 'pay', { lo: 0, hi: 31 }));
  return new TermsDef(day31(close), after, day31(pay));
}

const KA = 'かヶケカヵ箇';
const PAY_SUFFIX = ['', 'お支払い', 'お支払', '支払い', '支払', '払い', '払', '振込み', '振込'];

/** `月末日` `月末` `末日` `末` `N日` を読む → [日・0 は月末, 次の位置]。読めなければ null */
function dayAt(s: string, i: number): [number, number] | null {
  for (const w of ['月末日', '月末', '末日', '末']) {
    if (s.startsWith(w, i)) return [0, i + w.length];
  }
  if (i < s.length && s[i]! >= '0' && s[i]! <= '9') {
    const [n, j] = digitsAt(s, i, 3);
    if (j < s.length && s[j] === '日') {
      if (n < 1 || n > 31) throw invalid(null, '日は 1〜31 です', ec.BAD_CLOSING_DAY);
      return [day31(n), j + 1];
    }
  }
  return null;
}

function phrasePay(s: string, i: number, close: number, after: number): TermsDef {
  const got = dayAt(s, i);
  if (got === null) throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
  const [pay, j] = got;
  if (!PAY_SUFFIX.includes(s.slice(j))) throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
  return new TermsDef(close, after, pay);
}

function phraseTerms(text: string): TermsDef {
  let s = squash(text).replaceAll('〆', '締め');
  if (s.startsWith('毎月')) s = s.slice(2);
  const got = dayAt(s, 0);
  if (got === null) throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
  const close = got[0];
  let i = got[1];
  if (s.startsWith('締め', i)) i += 2;
  else if (s.startsWith('締', i)) i += 1;
  else throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
  // N日後払い・N日サイト
  if (i < s.length && s[i]! >= '0' && s[i]! <= '9') {
    const [n, j0] = digitsAt(s, i, 4);
    let j = j0;
    if (j < s.length && s[j] === '日' && (s.startsWith('後', j + 1) || s.startsWith('サイト', j + 1))) {
      if (n < 1 || n > SITE_DAYS_MAX) throw invalid(null, '日数は 1〜3650 です', ec.BAD_TERM_LENGTH);
      j = s.startsWith('後', j + 1) ? j + 2 : j + 4;
      if (!PAY_SUFFIX.includes(s.slice(j))) throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
      return new TermsDef(close, null, null, n);
    }
    if (j < s.length && KA.includes(s[j]!) && s.startsWith('月後', j + 1)) {
      if (n < 1 || n > 120) throw invalid(null, '月数は 1〜120 です', ec.BAD_TERM_LENGTH);
      const after = n;
      i = j + 3;
      if (s.startsWith('の', i)) i += 1;
      return phrasePay(s, i, close, after);
    }
  }
  for (const [w, a] of [['翌々月', 2], ['翌翌月', 2], ['翌月', 1], ['当月', 0]] as const) {
    if (s.startsWith(w, i)) return phrasePay(s, i + w.length, close, a);
  }
  throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
}

/** 締めと支払いの書き方（日本語か `close=…;after=…;pay=…` の spec）を読む */
export function readTerms(text: string): TermsDef {
  return text.includes('=') ? specTerms(text) : phraseTerms(text);
}

function needClose(c: number): void {
  if (c < 0 || c > 31) throw invalid(null, '締め日は 0〜31 です（0 と 31 は月末）', ec.BAD_CLOSING_DAY);
}

/** y 年 m 月の締めの期間の初日（前の月の締め日の翌日） */
function prevCloseNextDay(y: number, m: number, c: number): number {
  if (y === 1 && m === 1) {
    if (c === 0 || c >= 31) return 1;
    throw rangeError('0001-01 より前の締め日は扱えません', dtec.DATE_OUT_OF_RANGE);
  }
  const [py, pm] = ymAdd(y, m, -1);
  return closeOf(py, pm, c) + 1;
}

function payOrd(n: number, t: TermsDef): number {
  const e = closingOrd(n, t.close);
  if (t.days !== null) return chk(e + t.days);
  const [y, m] = fromOrd(e);
  const [y2, m2] = ymAdd(y, m, t.after as number);
  return closeOf(y2, m2, t.pay as number);
}

function needNamingEnum(naming: number): void {
  needEnum(naming, [0, 1]);
}

/** 期間の始まりの月で名づけるのは締め日 0〜28 だけ */
function needNaming(c: number, naming: number): void {
  if (naming === 1 && c > 28) throw invalid(null, '期間の始まりの月で名づけるのは締め日 0〜28 だけです', ec.NAMING_CLOSING_DAY);
}

/**
 * 締めと支払い（関数 id `dates.terms.*` のうち締め・支払日・サイト）。
 * 締め日 closingDay は 0〜31（0 と 31 は月末）。カレンダー calendar は `dates_calendar` の定義の文字列。
 * 休みの日の寄せ方 adjust: 0 そのまま・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌）。
 * 月度の名づけ naming: 0 期間の終わりの月・1 期間の始まりの月（締め日 0〜28 だけ）。
 */
export class Terms {
  /** 締めと支払いの書き方を spec（`close=20;after=1;pay=10`）にする */
  static parse(text: string): string {
    try {
      return readTerms(text).spec();
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_PARSE, [text]);
    }
  }

  /** 書き方か spec を日本語の書き方（`20日締め翌月10日払い`）にする */
  static format(text: string): string {
    try {
      return readTerms(text).japanese();
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_FORMAT, [text]);
    }
  }

  /** date を含む締めの期間の締め日 */
  static closingDate(date: string, closingDay: bigint): string {
    try {
      const c = closeArg(closingDay);
      return dateOf(closingOrd(ordOf(date), c));
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_CLOSING_DATE, [lookDate(date), closingDay]);
    }
  }

  /** date を含む締めの期間 [初日, 締め日] */
  static closingPeriod(date: string, closingDay: bigint): string[] {
    try {
      const c = closeArg(closingDay);
      const e = closingOrd(ordOf(date), c);
      const [y, m] = fromOrd(e);
      return [dateOf(prevCloseNextDay(y, m, c)), dateOf(e)];
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_CLOSING_PERIOD, [lookDate(date), closingDay]);
    }
  }

  /** 年月 fromYm〜toYm（`YYYY-MM`）の月ごとの締め日の一覧。1,200 か月まで */
  static closingDates(fromYm: string, toYm: string, closingDay: number): string[] {
    try {
      const [ya, ma] = parseYm(fromYm);
      const [yb, mb] = parseYm(toYm);
      needClose(closingDay);
      const cnt = yb * 12 + mb - (ya * 12 + ma) + 1;
      if (cnt > MONTH_LIMIT) throw rangeError('月の一覧は 1200 か月までです', ec.TOO_MANY_MONTHS);
      const out: string[] = [];
      for (let k = 0; k < Math.max(cnt, 0); k++) {
        const [y, m] = ymAdd(ya, ma, k);
        out.push(dateOf(closeOf(y, m, closingDay)));
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_CLOSING_DATES, [fromYm, toYm, closingDay]);
    }
  }

  /** date の月度（`YYYY-MM`）。naming 0 は期間の終わりの月、1 は期間の始まりの月（締め日 0〜28 だけ） */
  static fiscalMonth(date: string, closingDay: number, naming: number): string {
    try {
      needNamingEnum(naming);
      needClose(closingDay);
      needNaming(closingDay, naming);
      let [y, m] = fromOrd(closingOrd(ordOf(date), closingDay));
      if (naming === 1 && closingDay !== 0) [y, m] = ymAdd(y, m, -1);
      return fmtYm(y, m);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_FISCAL_MONTH, [lookDate(date), closingDay, naming]);
    }
  }

  /** 月度 ym（`YYYY-MM`）の期間 [初日, 末日] */
  static fiscalMonthRange(ym: string, closingDay: number, naming: number): string[] {
    try {
      needNamingEnum(naming);
      const [y, m] = parseYm(ym);
      needClose(closingDay);
      needNaming(closingDay, naming);
      if (naming === 1 && closingDay !== 0) {
        const [y2, m2] = ymAdd(y, m, 1);
        return [dateOf(closeOf(y, m, closingDay) + 1), dateOf(closeOf(y2, m2, closingDay))];
      }
      return [dateOf(prevCloseNextDay(y, m, closingDay)), dateOf(closeOf(y, m, closingDay))];
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_FISCAL_MONTH_RANGE, [ym, closingDay, naming]);
    }
  }

  /** 取引日 date の支払日。terms は締めと支払いの書き方、calendar は会社のカレンダーの定義、adjust は休みの日の寄せ方（0〜4） */
  static paymentDate(date: string, terms: string, calendar: string, adjust: number): string {
    try {
      needEnum(adjust, [0, 1, 2, 3, 4]);
      const t = readTerms(terms);
      const cal = parseCalendar(calendar);
      return dateOf(adjustDay(cal, payOrd(ordOf(date), t), adjust));
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_PAYMENT_DATE, [lookDate(date), terms, calendar, adjust]);
    }
  }

  /** 年月 fromYm〜toYm の月ごとの支払日の一覧（その月の締め日の分）。1,200 か月まで */
  static paymentDates(fromYm: string, toYm: string, terms: string, calendar: string, adjust: number): string[] {
    try {
      needEnum(adjust, [0, 1, 2, 3, 4]);
      const [ya, ma] = parseYm(fromYm);
      const [yb, mb] = parseYm(toYm);
      const t = readTerms(terms);
      const cal = parseCalendar(calendar);
      const cnt = yb * 12 + mb - (ya * 12 + ma) + 1;
      if (cnt > MONTH_LIMIT) throw rangeError('月の一覧は 1200 か月までです', ec.TOO_MANY_MONTHS);
      const out: string[] = [];
      for (let k = 0; k < Math.max(cnt, 0); k++) {
        const [y, m] = ymAdd(ya, ma, k);
        out.push(dateOf(adjustDay(cal, payOrd(closeOf(y, m, t.close), t), adjust)));
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_PAYMENT_DATES, [fromYm, toYm, terms, calendar, adjust]);
    }
  }

  /** 手形のサイト（`90日`・`3か月`・`90d`・`3m`）の満期日。休みの日は adjust で寄せる */
  static billDueDate(date: string, site: string, calendar: string, adjust: number): string {
    try {
      needEnum(adjust, [0, 1, 2, 3, 4]);
      const s = squash(site);
      if (s === '') throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
      const [v, j] = digitsAt(s, 0, 6);
      const rest = s.slice(j);
      let kind: 'd' | 'm';
      if (['日', 'd', '日間'].includes(rest)) kind = 'd';
      else if (['m', 'か月', 'ヶ月', 'ケ月', 'カ月', 'ヵ月', '箇月', '月'].includes(rest)) kind = 'm';
      else throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
      if (v < 1) throw invalid(null, 'サイトは 1 以上です', ec.BAD_TERM_LENGTH);
      const cal = parseCalendar(calendar);
      const base = ordOf(date);
      let d: number;
      if (kind === 'd') {
        if (v > SITE_DAYS_MAX) throw rangeError('日数は 3650 までです', ec.TERM_TOO_LONG);
        d = chk(base + v);
      } else {
        if (v > SITE_MONTHS_MAX) throw rangeError('月数は 120 までです', ec.TERM_TOO_LONG);
        d = addMonthsOrd(base, v, 0);
      }
      return dateOf(adjustDay(cal, d, adjust));
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_BILL_DUE_DATE, [lookDate(date), site, calendar, adjust]);
    }
  }
}

/** closing_day は long の引数（0〜31 以外は !INVALID） */
function closeArg(v: bigint): number {
  if (v < 0n || v > 31n) throw invalid(null, '締め日は 0〜31 です（0 と 31 は月末）', ec.BAD_CLOSING_DAY);
  return Number(v);
}
