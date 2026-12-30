/**
 * 会社のカレンダー：文字で書いた定義（`base=std;weekly=wed;dates=…`）から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧。
 *
 * 定義の書き方・誤りの場所つきの INVALID（HikariKitCalendarError の where）は 説明書_日付の拡充モジュール.md。
 * 祝日を使う定義（`holiday=jp`・`base` が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。
 * 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
 * 最後の引数 `calendar` が定義の文字列。関数 id は `dates.calendar.*`。
 */
import {
  HOL_MIN, HOL_MAX, HikariKitDateError, LIST_LIMIT, MAX_ORD, MIN_ORD, WD_KANJI, chk, dateOf, dim, fdiv, fmtDate,
  fromOrd, holidayName, isDig, isoWd, needMonth, needYear, ordOf, pad, parseIso, rangeError, toOrd,
} from '../dates_calc/core.js';
import type { DateInput } from '../dates_calc/core.js';
import { invalidAt } from './error.js';
import * as com from '../com_error_codes.js';
import * as dtec from '../dates/error_codes.js';
import * as cec from '../dates_calc/error_codes.js';
import * as ec from './error_codes.js';
import { lookAt, lookDate } from '../com_error_detail.js';

/** adjust の寄せ方（既存の dates の Adjust と同じ番号） */
export const ADJUST_NONE = 0;
export const ADJUST_NEXT = 1;
export const ADJUST_PREV = 2;
export const ADJUST_NEXT_OR_PREV = 3; // 翌営業日（月をまたぐなら前営業日）
export const ADJUST_PREV_OR_NEXT = 4; // 前営業日（月をまたぐなら翌営業日）

const WS = ' \t\r\n　';
const CAL_WD = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
const CAL_NAMES = ['base', 'weekly', 'nth', 'yearly', 'holiday', 'dates', 'work'];
const CAL_BASES = ['none', 'std', 'bank', 'gov'];
const NTH_HEADS = ['1', '2', '3', '4', '5', '-1', '-2', '-3', '-4', '-5'];

type Range = [number, number];

/** 読み込んだカレンダーの定義 */
interface Cal {
  base: string;
  weekly: Set<number>; // ISO の曜日
  nth: Array<[number, number]>; // (n, 曜日)
  yearly: Array<[number, number]>; // (月*100+日 の始め, 終わり)
  holiday: string;
  dates: Range[];
  work: Range[];
  text: string;
  usesHoliday: boolean;
}

function items(value: string): string[] {
  return value !== '' ? value.split(',') : [];
}

function parseMd(t: string, name: string, idx: number): number {
  if (t.length !== 5 || t[2] !== '-' || !isDig(t.slice(0, 2)) || !isDig(t.slice(3))) throw invalidAt(`${name}:${idx}`, '毎年の休みの日付が不正です', ec.BAD_YEARLY_ITEM);
  const m = Number(t.slice(0, 2));
  const d = Number(t.slice(3));
  if (m < 1 || m > 12 || d < 1 || d > dim(2000, m)) throw invalidAt(`${name}:${idx}`, '毎年の休みの日付が不正です', ec.BAD_YEARLY_ITEM); // 2/29 は書いてよい
  return m * 100 + d;
}

function parseDateItem(t: string, name: string, idx: number): Range {
  const parts = t.split('..');
  if (parts.length > 2) throw invalidAt(`${name}:${idx}`, 'dates・work の日付の指定が不正です', ec.BAD_DATE_ITEM);
  let a: number;
  let b: number;
  try {
    a = parseIso(parts[0]!);
    b = parts.length === 1 ? a : parseIso(parts[1]!);
  } catch (e) {
    /* node:coverage ignore next 2 */
    if (!(e instanceof HikariKitDateError)) throw e;
    throw invalidAt(`${name}:${idx}`, 'dates・work の日付の指定が不正です', ec.BAD_DATE_ITEM);
  }
  if (a > b) throw invalidAt(`${name}:${idx}`, 'dates・work の日付の指定が不正です', ec.BAD_DATE_ITEM);
  return [a, b];
}

function fmtMd(v: number): string {
  return pad(fdiv(v, 100), 2) + '-' + pad(v % 100, 2);
}

function uniqSorted(list: Range[]): Range[] {
  const seen = new Set<string>();
  const out: Range[] = [];
  for (const r of list) {
    const k = r[0] + ',' + r[1];
    if (!seen.has(k)) {
      seen.add(k);
      out.push(r);
    }
  }
  return out.sort((x, y) => x[0] - y[0] || x[1] - y[1]);
}

/**
 * カレンダーの定義を読む。決め: 空の区切り（末尾の `;` など）は無視。`名前` だけで `=` が無いものは INVALID@名前。
 * 値が空の `weekly=` などの並びは「なし」、`base=`・`holiday=` は INVALID@名前。
 */
function parseCalendarUncached(text: string): Cal {
  const cal: Cal = {
    base: 'none', weekly: new Set(), nth: [], yearly: [], holiday: 'none', dates: [], work: [], text: '',
    usesHoliday: false,
  };
  let s = '';
  for (const c of text) {
    if (!WS.includes(c)) s += c;
  }
  const seen = new Set<string>();
  for (const seg of s.split(';')) {
    if (seg === '') continue;
    const k = seg.indexOf('=');
    const name = k < 0 ? seg : seg.slice(0, k);
    const value = k < 0 ? '' : seg.slice(k + 1);
    if (!CAL_NAMES.includes(name)) throw invalidAt(name, '定義の項目の名前が不正です', ec.UNKNOWN_OR_DUPLICATE_NAME);
    if (seen.has(name)) throw invalidAt(name, '定義の項目の名前が不正です', ec.UNKNOWN_OR_DUPLICATE_NAME);
    seen.add(name);
    if (k < 0) throw invalidAt(name, '定義の項目に「=」がありません', ec.MISSING_EQUALS);
    if (name === 'base') {
      if (!CAL_BASES.includes(value)) throw invalidAt(name, 'base か holiday の値が不正です', ec.BAD_BASE_OR_HOLIDAY);
      cal.base = value;
    } else if (name === 'holiday') {
      if (value !== 'jp' && value !== 'none') throw invalidAt(name, 'base か holiday の値が不正です', ec.BAD_BASE_OR_HOLIDAY);
      cal.holiday = value;
    } else if (name === 'weekly') {
      items(value).forEach((t, i) => {
        const w = CAL_WD.indexOf(t);
        if (w < 0) throw invalidAt(`weekly:${i + 1}`, '毎週・第何曜日の指定が不正です', ec.BAD_WEEKLY_OR_NTH);
        cal.weekly.add(w + 1);
      });
    } else if (name === 'nth') {
      const got = new Map<string, [number, number]>();
      items(value).forEach((t, i) => {
        const w = t.slice(-3);
        const head = t.slice(0, -3);
        if (!CAL_WD.includes(w) || !NTH_HEADS.includes(head)) throw invalidAt(`nth:${i + 1}`, '毎週・第何曜日の指定が不正です', ec.BAD_WEEKLY_OR_NTH);
        const e: [number, number] = [Number(head), CAL_WD.indexOf(w) + 1];
        got.set(e[0] + ',' + e[1], e);
      });
      cal.nth = [...got.values()].sort((x, y) => x[1] - y[1] || x[0] - y[0]);
    } else if (name === 'yearly') {
      const got: Range[] = [];
      items(value).forEach((t, i) => {
        const parts = t.split('..');
        if (parts.length > 2) throw invalidAt(`yearly:${i + 1}`, '毎年の休みの日付が不正です', ec.BAD_YEARLY_ITEM);
        const a = parseMd(parts[0]!, 'yearly', i + 1);
        const b = parts.length === 1 ? a : parseMd(parts[1]!, 'yearly', i + 1);
        got.push([a, b]);
      });
      cal.yearly = uniqSorted(got);
    } else {
      // dates / work
      const got: Range[] = [];
      items(value).forEach((t, i) => {
        got.push(parseDateItem(t, name, i + 1));
      });
      if (name === 'dates') cal.dates = uniqSorted(got);
      else cal.work = uniqSorted(got);
    }
  }
  cal.usesHoliday = cal.base !== 'none' || cal.holiday === 'jp';
  // 決まった形
  const parts: string[] = [];
  if (seen.has('base')) parts.push('base=' + cal.base);
  if (cal.weekly.size > 0) parts.push('weekly=' + [...cal.weekly].sort((a, b) => a - b).map((w) => CAL_WD[w - 1]).join(','));
  if (cal.nth.length > 0) parts.push('nth=' + cal.nth.map(([n, w]) => `${n}${CAL_WD[w - 1]}`).join(','));
  if (cal.yearly.length > 0) {
    parts.push('yearly=' + cal.yearly.map(([a, b]) => (a === b ? fmtMd(a) : fmtMd(a) + '..' + fmtMd(b))).join(','));
  }
  if (seen.has('holiday')) parts.push('holiday=' + cal.holiday);
  for (const nm of ['dates', 'work'] as const) {
    const v = cal[nm];
    if (v.length > 0) parts.push(nm + '=' + v.map(([a, b]) => (a === b ? fmtDate(a) : fmtDate(a) + '..' + fmtDate(b))).join(','));
  }
  cal.text = parts.join(';');
  return cal;
}

const calCache = new Map<string, Cal>();

/** 定義を読む（同じ定義の読み直しを避ける小さな入れ物つき）。 */
function parseCalendar(text: string): Cal {
  let cal = calCache.get(text);
  if (cal === undefined) {
    cal = parseCalendarUncached(text);
    if (calCache.size >= 256) calCache.clear();
    calCache.set(text, cal);
  }
  return cal;
}

function inRanges(n: number, rs: Range[]): boolean {
  for (const [a, b] of rs) {
    if (a <= n && n <= b) return true;
  }
  return false;
}

function closedReasonOf(cal: Cal, n: number): string | null {
  if (inRanges(n, cal.work)) return null; // 決め: work に当たれば祝日の範囲も見ずに営業日
  const [y, m, d] = fromOrd(n);
  if (cal.usesHoliday && (y < HOL_MIN || y > HOL_MAX)) throw rangeError('祝日の表にない年です', dtec.HOLIDAY_YEAR_OUT_OF_RANGE);
  const w = isoWd(n);
  if (cal.base !== 'none') {
    if (w === 6) return '土曜';
    if (w === 7) return '日曜';
  }
  if (cal.usesHoliday) {
    const h = holidayName(n);
    if (h !== null) return h;
  }
  if (cal.base === 'bank' && ((m === 12 && d === 31) || (m === 1 && d <= 3))) return '年末年始';
  if (cal.base === 'gov' && ((m === 12 && d >= 29) || (m === 1 && d <= 3))) return '年末年始';
  if (cal.weekly.has(w)) return '毎週';
  if (cal.nth.length > 0) {
    const k = fdiv(d - 1, 7) + 1;
    const back = fdiv(dim(y, m) - d, 7) + 1;
    for (const [nn, ww] of cal.nth) {
      if (ww === w && (k === nn || back === -nn)) {
        if (nn > 0) return `第${nn}${WD_KANJI[w - 1]}曜`;
        if (nn === -1) return `最終${WD_KANJI[w - 1]}曜`;
        return `後ろから第${-nn}${WD_KANJI[w - 1]}曜`;
      }
    }
  }
  const md = m * 100 + d;
  for (const [a, b] of cal.yearly) {
    if (a <= b ? a <= md && md <= b : md >= a || md <= b) return '毎年';
  }
  if (inRanges(n, cal.dates)) return '指定日';
  return null;
}

function isBd(cal: Cal, n: number): boolean {
  return closedReasonOf(cal, n) === null;
}

/** n の次（direction=1）か前（-1）の営業日。LIST_LIMIT 日探して無ければ RANGE */
function step(cal: Cal, n: number, direction: number): number {
  let c = n;
  for (let i = 0; i < LIST_LIMIT; i++) {
    c += direction;
    if (c < MIN_ORD || c > MAX_ORD) throw rangeError('日付が扱える範囲の外です', dtec.DATE_OUT_OF_RANGE);
    if (isBd(cal, c)) return c;
  }
  throw rangeError('3,700 日探しても営業日がありません', ec.NO_BUSINESS_DAY_IN_LIMIT);
}

/** 定義を検査して決まった形に並べ直す。誤りは HikariKitCalendarError（where に場所）。 */
export function normalize(calendar: string): string {
  try {
    return parseCalendar(calendar).text;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_NORMALIZE, [calendar]);
  }
}

export function isBusinessDay(date: DateInput, calendar: string): boolean {
  try {
    const n = ordOf(date);
    return isBd(parseCalendar(calendar), n);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_IS_BUSINESS_DAY, [lookDate(date), calendar]);
  }
}

/** 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら null。 */
export function closedReason(date: DateInput, calendar: string): string | null {
  try {
    const n = ordOf(date);
    return closedReasonOf(parseCalendar(calendar), n);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_CLOSED_REASON, [lookDate(date), calendar]);
  }
}

export function nextBusinessDay(date: DateInput, calendar: string): string {
  try {
    const n = ordOf(date);
    return dateOf(step(parseCalendar(calendar), n, 1));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_NEXT_BUSINESS_DAY, [lookDate(date), calendar]);
  }
}

export function prevBusinessDay(date: DateInput, calendar: string): string {
  try {
    const n = ordOf(date);
    return dateOf(step(parseCalendar(calendar), n, -1));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_PREV_BUSINESS_DAY, [lookDate(date), calendar]);
  }
}

/** n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）。 */
export function addBusinessDays(date: DateInput, n: number, calendar: string): string {
  try {
    let cur = ordOf(date);
    const cal = parseCalendar(calendar);
    const s = n >= 0 ? 1 : -1;
    const cnt = Math.abs(n);
    for (let i = 0; i < cnt; i++) cur = step(cal, cur, s);
    return dateOf(cur);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_ADD_BUSINESS_DAYS, [lookDate(date), n, calendar]);
  }
}

export function adjust(date: DateInput, mode: number, calendar: string): string {
  try {
    const n = ordOf(date);
    if (mode !== 0 && mode !== 1 && mode !== 2 && mode !== 3 && mode !== 4) throw invalidAt(null, '区分の番号が表にありません', com.BAD_ENUM); // 列挙の番号の誤りは、定義の誤りより先
    const cal = parseCalendar(calendar);
    if (mode === 0 || isBd(cal, n)) return dateOf(n);
    if (mode === 1) return dateOf(step(cal, n, 1));
    if (mode === 2) return dateOf(step(cal, n, -1));
    const [y, m] = fromOrd(n);
    const sameMonth = (x: number): boolean => {
      const t = fromOrd(x);
      return t[0] === y && t[1] === m;
    };
    if (mode === 3) {
      const f = step(cal, n, 1);
      return dateOf(sameMonth(f) ? f : step(cal, n, -1));
    }
    const p = step(cal, n, -1);
    return dateOf(sameMonth(p) ? p : step(cal, n, 1));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_ADJUST, [lookDate(date), mode, calendar]);
  }
}

/** 両端を含む営業日数。from が後なら負。 */
export function countBusinessDays(from: DateInput, to: DateInput, calendar: string): number {
  try {
    let a = ordOf(from);
    let b = ordOf(to);
    const cal = parseCalendar(calendar);
    let sign = 1;
    if (a > b) {
      [a, b] = [b, a];
      sign = -1;
    }
    let c = 0;
    for (let n = a; n <= b; n++) {
      if (isBd(cal, n)) c++;
    }
    return c * sign;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_COUNT_BUSINESS_DAYS, [lookDate(from), lookDate(to), calendar]);
  }
}

export function listBusinessDays(from: DateInput, to: DateInput, calendar: string): string[] {
  try {
    const a = ordOf(from);
    const b = ordOf(to);
    const cal = parseCalendar(calendar);
    const out: string[] = [];
    for (let n = a; n <= b; n++) {
      if (isBd(cal, n)) {
        out.push(fmtDate(n));
        if (out.length > LIST_LIMIT) throw rangeError('一覧が 3,700 個を超えます', cec.LIST_TOO_LONG);
      }
    }
    return out;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_LIST_BUSINESS_DAYS, [lookDate(from), lookDate(to), calendar]);
  }
}

/** 休みの日と理由の表 `[[YYYY-MM-DD, 理由], ...]`。 */
export function listClosedDays(from: DateInput, to: DateInput, calendar: string): string[][] {
  try {
    const a = ordOf(from);
    const b = ordOf(to);
    const cal = parseCalendar(calendar);
    const out: string[][] = [];
    for (let n = a; n <= b; n++) {
      const r = closedReasonOf(cal, n);
      if (r !== null) {
        out.push([fmtDate(n), r]);
        if (out.length > LIST_LIMIT) throw rangeError('一覧が 3,700 個を超えます', cec.LIST_TOO_LONG);
      }
    }
    return out;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_LIST_CLOSED_DAYS, [lookDate(from), lookDate(to), calendar]);
  }
}

function monthFirst(y: number, m: number): [number, number] {
  needMonth(m);
  needYear(y);
  const first = toOrd(y, m, 1);
  return [first, first + dim(y, m)];
}

export function businessDaysInMonth(year: number, month: number, calendar: string): number {
  try {
    const cal = parseCalendar(calendar);
    const [lo, hi] = monthFirst(year, month);
    let c = 0;
    for (let n = lo; n < hi; n++) {
      if (isBd(cal, n)) c++;
    }
    return c;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH, [year, month, calendar]);
  }
}

function nthBd(cal: Cal, y: number, m: number, k: number): number {
  if (k === 0) throw invalidAt(null, '何番目か、月の指定が不正です', dtec.BAD_NTH_OR_MONTH);
  const [lo, hi] = monthFirst(y, m);
  let c = 0;
  if (k > 0) {
    for (let n = lo; n < hi; n++) {
      if (isBd(cal, n)) {
        c++;
        if (c === k) return n;
      }
    }
  } else {
    for (let n = hi - 1; n >= lo; n--) {
      if (isBd(cal, n)) {
        c++;
        if (c === -k) return n;
      }
    }
  }
  throw invalidAt(null, 'その月に、指定した番目の営業日はありません', dtec.NOT_ENOUGH_BUSINESS_DAYS);
}

/** 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID。 */
export function nthBusinessDay(year: number, month: number, n: number, calendar: string): string {
  try {
    return dateOf(nthBd(parseCalendar(calendar), year, month, n));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_NTH_BUSINESS_DAY, [year, month, n, calendar]);
  }
}

export function lastBusinessDay(year: number, month: number, calendar: string): string {
  try {
    return dateOf(nthBd(parseCalendar(calendar), year, month, -1));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_LAST_BUSINESS_DAY, [year, month, calendar]);
  }
}

// ---- 営業時間
export function hm(t: string, allow24: boolean, code: string): number {
  const cs = Array.from(t); // 手本（Python）は文字（コードポイント）で数える
  if (cs.length !== 5 || cs[2] !== ':' || !isDig(cs.slice(0, 2).join('')) || !isDig(cs.slice(3).join(''))) throw invalidAt(null, 'HH:MM の形ではありません', code);
  const h = Number(cs.slice(0, 2).join(''));
  const mi = Number(cs.slice(3).join(''));
  if (mi > 59 || h > 24 || (h === 24 && (mi !== 0 || !allow24))) throw invalidAt(null, '時刻が不正です', code);
  return h * 60 + mi;
}

/**
 * 営業時間の定義 `09:00-12:00,13:00-18:00` → [[開始の分, 終了の分], …]。誤りは INVALID。
 * 決め: 空白は許さない（空白があれば INVALID）。時間帯が接している（09:00-12:00,12:00-13:00）のは可。
 */
function parseHours(text: string): Array<[number, number]> {
  if (text === '') throw invalidAt(null, '営業時間の指定が不正です', ec.BAD_HOURS);
  const out: Array<[number, number]> = [];
  for (const part of text.split(',')) {
    if (part.length !== 11 || part[5] !== '-') throw invalidAt(null, '営業時間の指定が不正です', ec.BAD_HOURS);
    const a = hm(part.slice(0, 5), false, ec.BAD_HOURS);
    const b = hm(part.slice(6), true, ec.BAD_HOURS);
    if (a >= b || (out.length > 0 && a < out[out.length - 1]![1])) throw invalidAt(null, '営業時間の指定が不正です', ec.BAD_HOURS);
    out.push([a, b]);
  }
  return out;
}

/** `YYYY-MM-DD HH:MM` → [通日, 0 時からの分]。形の誤りは INVALID */
function parseDt(s: string): [number, number] {
  const cs = Array.from(s); // 手本（Python）は文字（コードポイント）で数える
  if (cs.length !== 16 || cs[10] !== ' ') throw invalidAt(null, '日時が YYYY-MM-DD HH:MM の形ではありません', ec.BAD_DATETIME);
  const n = parseIso(cs.slice(0, 10).join(''));
  return [n, hm(cs.slice(11).join(''), false, ec.BAD_DATETIME)];
}

function fmtDt(n: number, t: number): string {
  if (t >= 1440) {
    n += 1;
    t -= 1440;
    chk(n);
  }
  return `${fmtDate(n)} ${pad(fdiv(t, 60), 2)}:${pad(t % 60, 2)}`;
}

/** 営業時間だけを数えて minutes 分後の日時（`YYYY-MM-DD HH:MM`）。hours は `09:00-12:00,13:00-18:00` の形。 */
export function addBusinessMinutes(datetime: string, minutes: number, hours: string, calendar: string): string {
  try {
    const [n, t0] = parseDt(datetime);
    if (minutes < 0) throw invalidAt(null, '分に負の数は渡せません', ec.NEGATIVE_MINUTES);
    const periods = parseHours(hours);
    const cal = parseCalendar(calendar);
    let day = n;
    let t = t0;
    if (!isBd(cal, day)) {
      day = step(cal, day, 1);
      t = 0;
    }
    let remaining = minutes;
    for (;;) {
      for (const [s, e] of periods) {
        if (e <= t) continue; // もう終わった時間帯
        const start = Math.max(s, t);
        if (remaining <= e - start) return fmtDt(day, start + remaining);
        remaining -= e - start;
      }
      day = step(cal, day, 1);
      t = 0;
    }
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_ADD_BUSINESS_MINUTES, [datetime, minutes, hours, calendar]);
  }
}

/** 2 つの日時の間の営業時間（分）。from が後なら負。 */
export function businessMinutesBetween(fromDatetime: string, toDatetime: string, hours: string, calendar: string): number {
  try {
    let a = parseDt(fromDatetime);
    let b = parseDt(toDatetime);
    const periods = parseHours(hours);
    const cal = parseCalendar(calendar);
    let sign = 1;
    if (a[0] > b[0] || (a[0] === b[0] && a[1] > b[1])) {
      [a, b] = [b, a];
      sign = -1;
    }
    let total = 0;
    for (let n = a[0]; n <= b[0]; n++) {
      if (!isBd(cal, n)) continue;
      const lo = n === a[0] ? a[1] : 0;
      const hi = n === b[0] ? b[1] : 1440;
      for (const [s, e] of periods) total += Math.max(0, Math.min(e, hi) - Math.max(s, lo));
    }
    return total * sign;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN, [fromDatetime, toDatetime, hours, calendar]);
  }
}

// 内部 API（拡充の dates_terms・kessai・tsuhan・yoyaku が使う。index からは公開しない。Python 版の company_calendar の _is_bd・_step・parse_calendar・parse_hours・_hm・_parse_dt に当たる）
export { fmtDt, isBd, nthBd, parseCalendar, parseDt, parseHours, step };
export type { Cal };
