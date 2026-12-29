/**
 * 日付の計算：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
 *
 * 日付は 'YYYY-MM-DD' の文字列か `{ year, month, day }` で受け、結果は 'YYYY-MM-DD' の文字列。
 * 範囲は 0001-01-01〜9999-12-31（外は RANGE）。列挙の番号（曜日の番号・月末の扱いなど）の誤りは INVALID。
 * 仕様は docs/dates-ext.md。関数 id は `dates.calc.*`・`dates.wareki.era_*`・`dates.ages.school_grade`。
 */
import {
  ERAS, HikariKitDateError, LIST_LIMIT, WAREKI_MAX_YEAR, WAREKI_MIN_YEAR, WD_EN, WD_EN3, WD_KANJI, dateOf, dim,
  eraOfOrd, eraParts, fdiv, fmtDate, fmtYm, fromOrd, invalid, isLeap, isoWd, mod, needMonth, needYear, ordOf,
  parseError, parseIso, parseYm, rangeError, tdiv, toOrd, ymAdd,
} from './core.js';
import type { DateInput, EraRow } from './core.js';
import * as com from '../com_error_codes.js';
import * as dtec from '../dates/error_codes.js';
import * as ec from './error_codes.js';
import { lookAt, lookDate } from '../com_error_detail.js';

/** 曜日の番号の付け方 */
export const WEEKDAY_ISO = 0; // 1=月 … 7=日
export const WEEKDAY_SUN0 = 1; // 0=日 … 6=土
/** 曜日の名前の書式 */
export const NAME_SHORT = 0; // 月
export const NAME_LONG = 1; // 月曜日
export const NAME_EN3 = 2; // Mon
export const NAME_EN = 3; // Monday
/** 月末の扱い */
export const END_CLAMP = 0; // 丸める（1/31+1か月→2/28）
export const END_OVERFLOW = 1; // あふれる（1/31+1か月→3/3）
export const END_KEEP = 2; // 月末を保つ（2/28+1か月→3/31）
/** 2/29 の扱い */
export const LEAP_FEB28 = 0;
export const LEAP_MAR1 = 1;
/** 週の始まり */
export const WEEK_MON = 0;
export const WEEK_SUN = 1;

const STEMS = '甲乙丙丁戊己庚辛壬癸';
const BRANCHES = '子丑寅卯辰巳午未申酉戌亥';

/** 内部用: 月を足した通日 */
export function addMonthsOrd(n: number, k: number, mode: number): number {
  if (mode !== 0 && mode !== 1 && mode !== 2) throw invalid('月末の扱いは 0・1・2 です', com.BAD_ENUM);
  const [y, m, d] = fromOrd(n);
  const [y2, m2] = ymAdd(y, m, k);
  const dm = dim(y2, m2);
  if (mode === 1 && d > dm) return toOrd(y2, m2, dm) + (d - dm); // あふれた日数を翌月へ
  if (mode === 2 && d === dim(y, m)) return toOrd(y2, m2, dm);
  return toOrd(y2, m2, Math.min(d, dm));
}

function diffMonthsOrd(a: number, b: number): number {
  if (b < a) return -diffMonthsOrd(b, a);
  const [fy, fm] = fromOrd(a);
  const [ty, tm] = fromOrd(b);
  const m0 = ty * 12 + tm - (fy * 12 + fm);
  return addMonthsOrd(a, m0, 0) <= b ? m0 : m0 - 1;
}

/** 週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり） */
function weekOffset(n: number, start: number): number {
  if (start === 0) return isoWd(n) - 1;
  if (start === 1) return isoWd(n) % 7;
  throw invalid('週の始まりは 0（月曜）か 1（日曜）です', com.BAD_ENUM);
}

function needStart(sm: number): void {
  if (!(sm >= 1 && sm <= 12)) throw invalid('年度の始まりの月は 1〜12 です', ec.BAD_FISCAL_START_MONTH);
}

/** [年, 月, 年度の最初の月から何か月目か（0〜11）] */
function fiscalK(n: number, sm: number): [number, number, number] {
  const [y, m] = fromOrd(n);
  return [y, m, mod(m - sm, 12)];
}

function eraByName(tok: string): EraRow | null {
  for (const e of ERAS) {
    if (tok === e.name || tok === e.one) return e;
    if (tok.length === 1) {
      const c = tok.charCodeAt(0);
      const up = c >= 97 && c <= 122 ? c - 32 : c; // ASCII だけ大文字にする
      if (up >= 65 && up <= 90 && String.fromCharCode(up) === e.abbr) return e;
    }
  }
  return null;
}

/** 半角数字 width けたを確かめ、[元号の番号, 年] を返す（元号の番号は ERAS の並び順 + 1） */
function splitCode(text: unknown, width: number): [number, number] {
  if (typeof text !== 'string' || text.length !== width || !/^[0-9]+$/.test(text)) {
    throw parseError(`半角数字 ${width} けたで書いてください`, ec.CODE_DIGITS);
  }
  const g = Number(text.slice(0, 1));
  const yy = Number(text.slice(1, 3));
  if (g < 1 || g > 5 || yy < 1) throw invalid('元号の番号（1〜5）か年が不正です', ec.BAD_ERA_NUMBER_OR_YEAR);
  return [g, yy];
}

function needRule(rule: number): number {
  if (rule !== 0 && rule !== 1) throw invalid('rule は 0（法律どおり）か 1（年度で切り替え）です', com.BAD_ENUM);
  return rule;
}

/** 改元の日 start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年） */
function fiscalFirstYear(start: number): number {
  const [y, m, d] = fromOrd(start);
  return m < 4 || (m === 4 && d <= 1) ? y : y + 1;
}

/** 元号 g の、ルールでの [最初の年, 最後の年 or null] */
function eraYears(g: number, rule: number): [number, number | null] {
  const e = ERAS[g - 1]!;
  if (rule === 0) return [fromOrd(e.first)[0], e.last === null ? null : fromOrd(e.last)[0]];
  return [fiscalFirstYear(e.first), g === ERAS.length ? null : fiscalFirstYear(ERAS[g]!.first)];
}

function codeYear(g: number, yy: number, rule: number): number {
  const [first, last] = eraYears(g, rule);
  const gy = fromOrd(ERAS[g - 1]!.first)[0] + yy - 1;
  if (gy < first || (last !== null && gy > last)) throw invalid('その元号にない年です', ec.NO_SUCH_ERA_YEAR);
  if (gy < WAREKI_MIN_YEAR || gy > WAREKI_MAX_YEAR) throw rangeError('和暦は 1873〜2099 年だけです', dtec.WAREKI_OUT_OF_RANGE);
  return gy;
}

/** 通日 n の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は RANGE */
function eraIndex(n: number, rule: number): number {
  eraOfOrd(n); // 範囲の確かめ
  let k = n;
  if (rule === 1) {
    const [y, m] = fromOrd(n);
    k = toOrd(m >= 4 ? y : y - 1, 4, 1); // 年度の初日
  }
  let g = 1;
  ERAS.forEach((e, i) => {
    if (k >= e.first) g = i + 1;
  });
  return g;
}

function eraIndexYear(n: number, rule: number): [number, number] {
  const g = eraIndex(n, rule);
  return [g, fromOrd(n)[0] - fromOrd(ERAS[g - 1]!.first)[0] + 1];
}

// ---------------------------------------------------------------- 曜日
/** 曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土。 */
export function weekday(date: DateInput, style: number = 0): number {
  try {
    const w = isoWd(ordOf(date));
    if (style === 0) return w;
    if (style === 1) return w % 7;
    throw invalid('style は 0 か 1 です', com.BAD_ENUM);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_WEEKDAY, [lookDate(date), style]);
  }
}

/** 曜日の名前。style 0 `月`・1 `月曜日`・2 `Mon`・3 `Monday`。 */
export function weekdayName(date: DateInput, style: number = 0): string {
  try {
    const w = isoWd(ordOf(date)) - 1;
    if (style === 0) return WD_KANJI[w]!;
    if (style === 1) return WD_KANJI[w]! + '曜日';
    if (style === 2) return WD_EN3[w]!;
    if (style === 3) return WD_EN[w]!;
    throw invalid('style は 0〜3 です', com.BAD_ENUM);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_WEEKDAY_NAME, [lookDate(date), style]);
  }
}

export function isWeekend(date: DateInput): boolean {
  try {
    return isoWd(ordOf(date)) >= 6;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_IS_WEEKEND, [lookDate(date)]);
  }
}

/** その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める。 */
export function nextWeekday(date: DateInput, weekday: number, include: boolean = false): string {
  try {
    const n = ordOf(date);
    if (!(weekday >= 1 && weekday <= 7)) throw invalid('曜日は 1〜7 です', com.BAD_ENUM);
    let delta = mod(weekday - isoWd(n), 7);
    if (delta === 0 && !include) delta = 7;
    return dateOf(n + delta);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_NEXT_WEEKDAY, [lookDate(date), weekday, include]);
  }
}

export function prevWeekday(date: DateInput, weekday: number, include: boolean = false): string {
  try {
    const n = ordOf(date);
    if (!(weekday >= 1 && weekday <= 7)) throw invalid('曜日は 1〜7 です', com.BAD_ENUM);
    let delta = mod(isoWd(n) - weekday, 7);
    if (delta === 0 && !include) delta = 7;
    return dateOf(n - delta);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_PREV_WEEKDAY, [lookDate(date), weekday, include]);
  }
}

/** 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID。 */
export function nthWeekday(year: number, month: number, n: number, weekday: number): string {
  try {
    needMonth(month);
    if (!(weekday >= 1 && weekday <= 7) || n === 0 || !(n <= 5) || !(n >= -5)) throw invalid('n か曜日が範囲外です', ec.BAD_NTH_OR_WEEKDAY);
    needYear(year);
    const first = toOrd(year, month, 1);
    const dm = dim(year, month);
    const day = n > 0
      ? 1 + mod(weekday - isoWd(first), 7) + 7 * (n - 1)
      : dm - mod(isoWd(first + dm - 1) - weekday, 7) - 7 * (-n - 1);
    if (day < 1 || day > dm) throw invalid('その月に該当の日がありません', ec.NO_SUCH_WEEKDAY_IN_MONTH);
    return dateOf(first + day - 1);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_NTH_WEEKDAY, [year, month, n, weekday]);
  }
}

// ---------------------------------------------------------------- 足し引き
export function addDays(date: DateInput, n: number): string {
  try {
    return dateOf(ordOf(date) + n);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_ADD_DAYS, [lookDate(date), n]);
  }
}

export function addWeeks(date: DateInput, n: number): string {
  try {
    return dateOf(ordOf(date) + 7 * n);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_ADD_WEEKS, [lookDate(date), n]);
  }
}

export function addMonths(date: DateInput, n: number, endMode: number = 0): string {
  try {
    return dateOf(addMonthsOrd(ordOf(date), n, endMode));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_ADD_MONTHS, [lookDate(date), n, endMode]);
  }
}

/** 年を足す。2/29 だけ leapMode（0: 2/28、1: 3/1）で扱う。 */
export function addYears(date: DateInput, n: number, leapMode: number = 0): string {
  try {
    if (leapMode !== 0 && leapMode !== 1) throw invalid('leap_mode は 0 か 1 です', com.BAD_ENUM);
    const [y, m, d] = fromOrd(ordOf(date));
    const y2 = y + n;
    needYear(y2);
    if (m === 2 && d === 29 && !isLeap(y2)) return dateOf(leapMode === 0 ? toOrd(y2, 2, 28) : toOrd(y2, 3, 1));
    return dateOf(toOrd(y2, m, d));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_ADD_YEARS, [lookDate(date), n, leapMode]);
  }
}

export function addYmd(date: DateInput, years: number, months: number, days: number, endMode: number = 0): string {
  try {
    const r = addMonthsOrd(ordOf(date), years * 12 + months, endMode);
    return dateOf(r + days);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_ADD_YMD, [lookDate(date), years, months, days, endMode]);
  }
}

// ---------------------------------------------------------------- 差
export function diffDays(from: DateInput, to: DateInput): number {
  try {
    const a = ordOf(from);
    return ordOf(to) - a;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_DIFF_DAYS, [lookDate(from), lookDate(to)]);
  }
}

export function diffWeeks(from: DateInput, to: DateInput): number {
  try {
    const a = ordOf(from);
    return tdiv(ordOf(to) - a, 7);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_DIFF_WEEKS, [lookDate(from), lookDate(to)]);
  }
}

/** 満の月数（addMonths(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）。 */
export function diffMonths(from: DateInput, to: DateInput): number {
  try {
    const a = ordOf(from);
    return diffMonthsOrd(a, ordOf(to));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_DIFF_MONTHS, [lookDate(from), lookDate(to)]);
  }
}

export function diffYears(from: DateInput, to: DateInput): number {
  try {
    const a = ordOf(from);
    return tdiv(diffMonthsOrd(a, ordOf(to)), 12);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_DIFF_YEARS, [lookDate(from), lookDate(to)]);
  }
}

/** `[年, 月, 日]`。to が from より前なら INVALID。 */
export function diffYmd(from: DateInput, to: DateInput): number[] {
  try {
    const a = ordOf(from);
    const b = ordOf(to);
    if (b < a) throw invalid('終了日が開始日より前です', ec.END_BEFORE_START);
    const m = diffMonthsOrd(a, b);
    const base = addMonthsOrd(a, m, 0);
    return [fdiv(m, 12), mod(m, 12), b - base];
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_DIFF_YMD, [lookDate(from), lookDate(to)]);
  }
}

// ---------------------------------------------------------------- 月・年
export function firstOfMonth(date: DateInput): string {
  try {
    const [y, m] = fromOrd(ordOf(date));
    return dateOf(toOrd(y, m, 1));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_FIRST_OF_MONTH, [lookDate(date)]);
  }
}

export function endOfMonth(date: DateInput): string {
  try {
    const [y, m] = fromOrd(ordOf(date));
    return dateOf(toOrd(y, m, dim(y, m)));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_END_OF_MONTH, [lookDate(date)]);
  }
}

export function daysInMonth(year: number, month: number): number {
  try {
    needMonth(month);
    needYear(year);
    return dim(year, month);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_DAYS_IN_MONTH, [year, month]);
  }
}

export function isLeapYear(year: number): boolean {
  try {
    needYear(year);
    return isLeap(year);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_IS_LEAP_YEAR, [year]);
  }
}

export function dayOfYear(date: DateInput): number {
  try {
    const n = ordOf(date);
    return n - toOrd(fromOrd(n)[0], 1, 1) + 1;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_DAY_OF_YEAR, [lookDate(date)]);
  }
}

export function addYearMonth(ym: string, n: number): string {
  try {
    const [y, m] = parseYm(ym);
    const [y2, m2] = ymAdd(y, m, n);
    return fmtYm(y2, m2);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_ADD_YEAR_MONTH, [ym, n]);
  }
}

export function diffYearMonth(fromYm: string, toYm: string): number {
  try {
    const [fy, fm] = parseYm(fromYm);
    const [ty, tm] = parseYm(toYm);
    return ty * 12 + tm - (fy * 12 + fm);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_DIFF_YEAR_MONTH, [fromYm, toYm]);
  }
}

/** 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE。 */
export function listYearMonths(fromYm: string, toYm: string): string[] {
  try {
    const [fy, fm] = parseYm(fromYm);
    const [ty, tm] = parseYm(toYm);
    const cnt = ty * 12 + tm - (fy * 12 + fm) + 1;
    if (cnt <= 0) return [];
    if (cnt > LIST_LIMIT) throw rangeError('一覧が 3,700 個を超えます', ec.LIST_TOO_LONG);
    const out: string[] = [];
    for (let i = 0; i < cnt; i++) {
      const [y, m] = ymAdd(fy, fm, i);
      out.push(fmtYm(y, m));
    }
    return out;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_LIST_YEAR_MONTHS, [fromYm, toYm]);
  }
}

// ---------------------------------------------------------------- 週
export function weekStart(date: DateInput, start: number = 0): string {
  try {
    const n = ordOf(date);
    return dateOf(n - weekOffset(n, start));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_WEEK_START, [lookDate(date), start]);
  }
}

export function weekEnd(date: DateInput, start: number = 0): string {
  try {
    const n = ordOf(date);
    return dateOf(n - weekOffset(n, start) + 6);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_WEEK_END, [lookDate(date), start]);
  }
}

export function isoWeek(date: DateInput): number {
  try {
    const n = ordOf(date);
    const th = n - isoWd(n) + 4; // その週の木曜日
    const y = fromOrd(th)[0];
    return fdiv(th - toOrd(y, 1, 1), 7) + 1;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_ISO_WEEK, [lookDate(date)]);
  }
}

export function isoWeekYear(date: DateInput): number {
  try {
    const n = ordOf(date);
    return fromOrd(n - isoWd(n) + 4)[0];
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_ISO_WEEK_YEAR, [lookDate(date)]);
  }
}

/** 1 日を含む週を第 1 週として、何週目か。 */
export function weekOfMonth(date: DateInput, start: number = 0): number {
  try {
    const [y, m, d] = fromOrd(ordOf(date));
    const off = weekOffset(toOrd(y, m, 1), start);
    return fdiv(off + d - 1, 7) + 1;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_WEEK_OF_MONTH, [lookDate(date), start]);
  }
}

// ---------------------------------------------------------------- 年度・期
/** 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）。 */
export function fiscalYear(date: DateInput, startMonth: number = 4): number {
  try {
    needStart(startMonth);
    const [y, m] = fromOrd(ordOf(date));
    return m >= startMonth ? y : y - 1;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_FISCAL_YEAR, [lookDate(date), startMonth]);
  }
}

export function fiscalYearStart(fiscalYearNo: number, startMonth: number = 4): string {
  try {
    needStart(startMonth);
    needYear(fiscalYearNo);
    return dateOf(toOrd(fiscalYearNo, startMonth, 1));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_FISCAL_YEAR_START, [fiscalYearNo, startMonth]);
  }
}

export function fiscalYearEnd(fiscalYearNo: number, startMonth: number = 4): string {
  try {
    needStart(startMonth);
    needYear(fiscalYearNo);
    if (startMonth === 1) return dateOf(toOrd(fiscalYearNo, 12, 31));
    needYear(fiscalYearNo + 1);
    return dateOf(toOrd(fiscalYearNo + 1, startMonth, 1) - 1);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_FISCAL_YEAR_END, [fiscalYearNo, startMonth]);
  }
}

export function fiscalQuarter(date: DateInput, startMonth: number = 4): number {
  try {
    needStart(startMonth);
    return fdiv(fiscalK(ordOf(date), startMonth)[2], 3) + 1;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_FISCAL_QUARTER, [lookDate(date), startMonth]);
  }
}

export function quarterStart(date: DateInput, startMonth: number = 4): string {
  try {
    needStart(startMonth);
    const [y, m, k] = fiscalK(ordOf(date), startMonth);
    const [y2, m2] = ymAdd(y, m, -(k % 3));
    return dateOf(toOrd(y2, m2, 1));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_QUARTER_START, [lookDate(date), startMonth]);
  }
}

export function quarterEnd(date: DateInput, startMonth: number = 4): string {
  try {
    needStart(startMonth);
    const [y, m, k] = fiscalK(ordOf(date), startMonth);
    const [y2, m2] = ymAdd(y, m, 3 - (k % 3)); // 次の四半期の最初の月
    return dateOf(toOrd(y2, m2, 1) - 1);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_QUARTER_END, [lookDate(date), startMonth]);
  }
}

/** 1 上期・2 下期。 */
export function fiscalHalf(date: DateInput, startMonth: number = 4): number {
  try {
    needStart(startMonth);
    return fiscalK(ordOf(date), startMonth)[2] < 6 ? 1 : 2;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_FISCAL_HALF, [lookDate(date), startMonth]);
  }
}

// ---------------------------------------------------------------- 期間
export function overlaps(aFrom: DateInput, aTo: DateInput, bFrom: DateInput, bTo: DateInput): boolean {
  try {
    const af = ordOf(aFrom);
    const at = ordOf(aTo);
    const bf = ordOf(bFrom);
    const bt = ordOf(bTo);
    if (af > at || bf > bt) throw invalid('期間の始めが終わりより後です', ec.PERIOD_REVERSED);
    return Math.max(af, bf) <= Math.min(at, bt);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_OVERLAPS, [lookDate(aFrom), lookDate(aTo), lookDate(bFrom), lookDate(bTo)]);
  }
}

export function overlapDays(aFrom: DateInput, aTo: DateInput, bFrom: DateInput, bTo: DateInput): number {
  try {
    const af = ordOf(aFrom);
    const at = ordOf(aTo);
    const bf = ordOf(bFrom);
    const bt = ordOf(bTo);
    if (af > at || bf > bt) throw invalid('期間の始めが終わりより後です', ec.PERIOD_REVERSED);
    return Math.max(0, Math.min(at, bt) - Math.max(af, bf) + 1);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_OVERLAP_DAYS, [lookDate(aFrom), lookDate(aTo), lookDate(bFrom), lookDate(bTo)]);
  }
}

/** 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。 */
export function listDays(from: DateInput, to: DateInput, weekdays: number = 127): string[] {
  try {
    const f = ordOf(from);
    const t = ordOf(to);
    if (!(weekdays >= 1 && weekdays <= 127)) throw invalid('weekdays は 1〜127 です', ec.BAD_WEEKDAY_MASK);
    const out: string[] = [];
    for (let n = f; n <= t; n++) {
      if ((weekdays & (1 << (isoWd(n) - 1))) !== 0) {
        out.push(fmtDate(n));
        if (out.length > LIST_LIMIT) throw rangeError('一覧が 3,700 個を超えます', ec.LIST_TOO_LONG);
      }
    }
    return out;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_LIST_DAYS, [lookDate(from), lookDate(to), weekdays]);
  }
}

/** `YYYY-MM-DD`（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら true。 */
export function isValidDate(text: string): boolean {
  try {
    parseIso(text);
    return true;
  } catch (e) {
    /* node:coverage ignore next 4 */
    if (e instanceof HikariKitDateError) return false;
    throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
  }
}

// ---------------------------------------------------------------- 暦の周辺
/** 元号（令和 など）。1873-01-01〜2099-12-31 の外は RANGE。 */
export function eraOf(date: DateInput): string {
  try {
    return eraOfOrd(ordOf(date)).name;
  } catch (err) {
    throw lookAt(err, ec.LOOK_WAREKI_ERA_OF, [lookDate(date)]);
  }
}

/** 元号の年（元年は 1）。 */
export function eraYear(date: DateInput): number {
  try {
    return eraParts(ordOf(date))[1];
  } catch (err) {
    throw lookAt(err, ec.LOOK_WAREKI_ERA_YEAR, [lookDate(date)]);
  }
}

/** 元号の表 `[[元号, 略記, 初日, 末日], ...]`（末日の無い令和は空文字）。 */
export function eras(): string[][] {
  return ERAS.map((e) => [e.name, e.abbr, fmtDate(e.first), e.last === null ? '' : fmtDate(e.last)]);
}

/** 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE。 */
export function toSeireki(era: string, year: number): number {
  try {
    const e = eraByName(era);
    if (e === null || year < 1) throw invalid('元号か年が不正です', ec.BAD_ERA_NAME_OR_YEAR);
    const gy = fromOrd(e.first)[0] + year - 1;
    if (e.last !== null && gy > fromOrd(e.last)[0]) throw invalid('その元号にない年です', ec.NO_SUCH_ERA_YEAR);
    if (gy < WAREKI_MIN_YEAR || gy > WAREKI_MAX_YEAR) throw rangeError('和暦は 1873〜2099 年だけです', dtec.WAREKI_OUT_OF_RANGE);
    return gy;
  } catch (err) {
    throw lookAt(err, ec.LOOK_WAREKI_TO_SEIREKI, [era, year]);
  }
}

/** 元号の切り替わりのルール */
export const ERA_RULE_LAW = 0; // 法律どおり、改元の日に切り替える
export const ERA_RULE_FISCAL = 1; // 年度（4 月 1 日始まり）で切り替える

/**
 * 元号の番号つきの年 `GYY`（例 `"504"` = 令和 4 年）から西暦の年。
 * 元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。rule は 0 法律どおり・1 年度で切り替え。
 * 半角数字 3 けた以外は PARSE、番号が 1〜5 の外・年が 00・その元号に無い年・rule が 0/1 以外は INVALID、1873〜2099 年の外は RANGE。
 */
export function yearFromCode(text: string, rule: number = 0): number {
  try {
    const [g, yy] = splitCode(text, 3);
    return codeYear(g, yy, needRule(rule));
  } catch (err) {
    throw lookAt(err, ec.LOOK_WAREKI_YEAR_FROM_CODE, [text, rule]);
  }
}

/**
 * 元号の番号つきの日付 `GYYMMDD`（例 `"5040401"` = 令和 4 年 4 月 1 日）を日付にする。
 * 年までは yearFromCode と同じ決まり。存在しない日や、そのルールでその元号にならない日は INVALID。
 */
export function fromCode(text: string, rule: number = 0): string {
  try {
    const [g, yy] = splitCode(text, 7);
    const r = needRule(rule);
    const gy = codeYear(g, yy, r);
    const m = Number(text.slice(3, 5));
    const d = Number(text.slice(5, 7));
    if (m < 1 || m > 12 || d < 1 || d > dim(gy, m)) throw invalid('存在しない日です', com.NO_SUCH_DATE);
    const n = toOrd(gy, m, d);
    if (eraIndex(n, r) !== g) throw invalid('その元号の期間にない日です', dtec.OUTSIDE_ERA);
    return dateOf(n);
  } catch (err) {
    throw lookAt(err, ec.LOOK_WAREKI_FROM_CODE, [text, rule]);
  }
}

/** 日付を元号の番号つきの 7 けた `GYYMMDD` にする（例 2022-04-01 → `"5040401"`）。1873-01-01〜2099-12-31 の外は RANGE。 */
export function toCode(date: DateInput, rule: number = 0): string {
  try {
    const n = ordOf(date);
    eraOfOrd(n); // 1873〜2099 年の外は RANGE（rule より先）
    const r = needRule(rule);
    const [g, yy] = eraIndexYear(n, r);
    const [, m, d] = fromOrd(n);
    return `${g}${String(yy).padStart(2, '0')}${String(m).padStart(2, '0')}${String(d).padStart(2, '0')}`;
  } catch (err) {
    throw lookAt(err, ec.LOOK_WAREKI_TO_CODE, [lookDate(date), rule]);
  }
}

/** 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。決まりは fromCode と同じ。 */
export function codeToYmd(text: string, rule: number = 0): string {
  try {
    const [y, m, d] = fromOrd(ordOf(fromCode(text, rule)));
    return `${String(y).padStart(4, '0')}${String(m).padStart(2, '0')}${String(d).padStart(2, '0')}`;
  } catch (err) {
    throw lookAt(err, ec.LOOK_WAREKI_CODE_TO_YMD, [text, rule]);
  }
}

/**
 * 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
 * 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
 */
export function ymdToCode(text: string, rule: number = 0): string {
  try {
    if (typeof text !== 'string' || !/^[0-9]{8}$/.test(text)) throw parseError('半角数字 8 けたで書いてください', ec.CODE_DIGITS);
    const y = Number(text.slice(0, 4));
    const m = Number(text.slice(4, 6));
    const d = Number(text.slice(6, 8));
    if (y < 1 || m < 1 || m > 12 || d < 1 || d > dim(y, m)) throw invalid('存在しない日です', com.NO_SUCH_DATE);
    return toCode(dateOf(toOrd(y, m, d)), rule);
  } catch (err) {
    throw lookAt(err, ec.LOOK_WAREKI_YMD_TO_CODE, [text, rule]);
  }
}

/**
 * 元号の切り替わりのルールを選んで和暦の文字列にする。style は dates.wareki.format と同じ
 * （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。style・rule の範囲外は INVALID。
 */
export function formatWithRule(date: DateInput, style: number, rule: number): string {
  try {
    const n = ordOf(date);
    eraOfOrd(n); // 1873〜2099 年の外は RANGE（style・rule より先）
    if (!Number.isInteger(style) || style < 0 || style > 3) throw invalid('style は 0〜3 です', com.BAD_ENUM);
    const r = needRule(rule);
    const [g, ey] = eraIndexYear(n, r);
    const [, m, d] = fromOrd(n);
    const e = ERAS[g - 1]!;
    const p2 = (v: number): string => String(v).padStart(2, '0');
    if (style === 0) return `${e.name}${ey === 1 ? '元' : ey}年${m}月${d}日`;
    if (style === 1) return `${e.name}${ey}年${m}月${d}日`;
    if (style === 2) return `${e.abbr}${ey}.${m}.${d}`;
    return `${e.abbr}${p2(ey)}.${p2(m)}.${p2(d)}`;
  } catch (err) {
    throw lookAt(err, ec.LOOK_WAREKI_FORMAT_WITH_RULE, [lookDate(date), style, rule]);
  }
}

/** 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）。 */
export function etoOfYear(year: number): string {
  try {
    needYear(year);
    const i = mod(year - 4, 60); // 4 年が甲子
    return STEMS[i % 10]! + BRANCHES[i % 12]!;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_ETO_OF_YEAR, [year]);
  }
}

/** 日の干支（60 日の周期。2000-01-01 は戊午）。 */
export function etoOfDay(date: DateInput): string {
  try {
    const n = ordOf(date);
    const i = mod(n + 1721425 + 49, 60); // 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
    return STEMS[i % 10]! + BRANCHES[i % 12]!;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALC_ETO_OF_DAY, [lookDate(date)]);
  }
}

/** 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）。 */
export function schoolGrade(birth: DateInput, on: DateInput): number {
  try {
    const b = ordOf(birth);
    const o = ordOf(on);
    if (o < b) throw invalid('基準日が生年月日より前です', dtec.BASE_BEFORE_BIRTH);
    const [by, bm, bd] = fromOrd(b);
    const [oy, om] = fromOrd(o);
    const schoolYear = om >= 4 ? oy : oy - 1;
    const entry = bm < 4 || (bm === 4 && bd <= 1) ? by + 6 : by + 7;
    const g = schoolYear - entry + 1;
    if (g < 1) return 0;
    return g > 12 ? 13 : g;
  } catch (err) {
    throw lookAt(err, ec.LOOK_AGES_SCHOOL_GRADE, [lookDate(birth), lookDate(on)]);
  }
}
