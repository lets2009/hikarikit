// 日付の拡充（dates_calc・dates_text・dates_calendar・koyomi）の共通の部品。内部用（index からは公開しない）。
//
// 日付は 0001-01-01 を 1 とする通日（整数）で計算する（先発グレゴリオ暦。浮動小数点・Date には頼らない）。
// 公開の関数は 'YYYY-MM-DD' の文字列（または { year, month, day }）で受け渡し、境目（ordOf・dateOf）だけで通日と変換する。
// エラーは日付モジュールと同じ HikariKitDateError（kind が RANGE / INVALID / PARSE）。
import { parseInput } from '../dates/civil.js';
import type { DateInput } from '../dates/civil.js';
import { HikariKitDateError } from '../dates/error.js';
import type { DateErrorKind } from '../dates/error.js';
import { nameOfDays } from '../dates/holidays.js';
import * as com from '../com_error_codes.js';
import * as dtec from '../dates/error_codes.js';
import * as ec from './error_codes.js';

export { HikariKitDateError };
export type { DateErrorKind, DateInput };

/** 一覧の要素・営業日を探す日数の上限 */
export const LIST_LIMIT = 3700;
/** 祝日の範囲（年） */
export const HOL_MIN = 1955;
export const HOL_MAX = 2099;
/** 和暦の範囲（年） */
export const WAREKI_MIN_YEAR = 1873;
export const WAREKI_MAX_YEAR = 2099;

export const MIN_ORD = 1;
/** 9999-12-31 */
export const MAX_ORD = 3652059;
/** 通日 − 1970-01-01 からの日数 */
const EPOCH_OFFSET = 719163;
const CUM = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];

export function rangeError(message = '日付が範囲外です', errorCode: string | null = dtec.DATE_OUT_OF_RANGE): HikariKitDateError {
  return new HikariKitDateError('RANGE', message, errorCode);
}
export function invalid(message = '不正な値です', errorCode: string | null = null): HikariKitDateError {
  return new HikariKitDateError('INVALID', message, errorCode);
}
export function parseError(message = '読み取れません', errorCode: string | null = null): HikariKitDateError {
  return new HikariKitDateError('PARSE', message, errorCode);
}

/** 切り下げの割り算（b > 0。浮動小数点の除算を使わない） */
export function fdiv(a: number, b: number): number {
  return (a - mod(a, b)) / b;
}
/** 0 の方へ切り捨てる割り算 */
export function tdiv(a: number, b: number): number {
  return (a - (a % b)) / b;
}
/** 割る数と同じ符号の余り（b > 0 なら 0 以上） */
export function mod(a: number, b: number): number {
  const r = a % b;
  return r < 0 ? r + b : r;
}

export function isLeap(y: number): boolean {
  return (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;
}

export function dim(y: number, m: number): number {
  if (m === 2) return isLeap(y) ? 29 : 28;
  return m === 4 || m === 6 || m === 9 || m === 11 ? 30 : 31;
}

/** 年月日 → 通日（0001-01-01 = 1） */
export function toOrd(y: number, m: number, d: number): number {
  const y1 = y - 1;
  return y1 * 365 + fdiv(y1, 4) - fdiv(y1, 100) + fdiv(y1, 400) + CUM[m - 1]! + (m > 2 && isLeap(y) ? 1 : 0) + d;
}

/** 通日 → [年, 月, 日] */
export function fromOrd(n: number): [number, number, number] {
  let r = n - 1;
  const q400 = fdiv(r, 146097);
  r -= q400 * 146097;
  const q100 = Math.min(fdiv(r, 36524), 3);
  r -= q100 * 36524;
  const q4 = fdiv(r, 1461);
  r -= q4 * 1461;
  const q1 = Math.min(fdiv(r, 365), 3);
  r -= q1 * 365;
  const y = q400 * 400 + q100 * 100 + q4 * 4 + q1 + 1;
  let m = 1;
  while (r >= dim(y, m)) {
    r -= dim(y, m);
    m++;
  }
  return [y, m, r + 1];
}

/** ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜 */
export function isoWd(n: number): number {
  return mod(n - 1, 7) + 1;
}

/** 通日が 0001-01-01〜9999-12-31 の中か確かめる（外なら RANGE） */
export function chk(n: number): number {
  if (!(n >= MIN_ORD && n <= MAX_ORD)) throw rangeError();
  return n;
}

/** DateInput（'YYYY-MM-DD' か { year, month, day }）→ 通日。形の誤り・存在しない日は INVALID、年が 1〜9999 の外は RANGE */
export function ordOf(date: DateInput): number {
  return parseInput(date) + EPOCH_OFFSET;
}

export function pad(n: number, w: number): string {
  let s = String(n);
  while (s.length < w) s = '0' + s;
  return s;
}

export function fmtDate(n: number): string {
  const [y, m, d] = fromOrd(n);
  return pad(y, 4) + '-' + pad(m, 2) + '-' + pad(d, 2);
}

/** 通日 → 'YYYY-MM-DD'（範囲外は RANGE） */
export function dateOf(n: number): string {
  chk(n);
  return fmtDate(n);
}

/** 半角数字だけの（空でない）文字列か */
export function isDig(s: string): boolean {
  if (s.length === 0) return false;
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i);
    if (c < 48 || c > 57) return false;
  }
  return true;
}

/** `YYYY-MM-DD`（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID。 */
export function parseIso(s: string): number {
  if (s.length !== 10 || s[4] !== '-' || s[7] !== '-' || !isDig(s.slice(0, 4)) || !isDig(s.slice(5, 7))
      || !isDig(s.slice(8))) {
    throw invalid('YYYY-MM-DD の形ではありません', ec.DATE_FORMAT);
  }
  const y = Number(s.slice(0, 4));
  const m = Number(s.slice(5, 7));
  const d = Number(s.slice(8));
  if (y < 1 || m < 1 || m > 12 || d < 1 || d > dim(y, m)) throw invalid('存在しない日付です', com.NO_SUCH_DATE);
  return toOrd(y, m, d);
}

/** `YYYY-MM` → [年, 月]。形の誤り・月が 1〜12 以外は INVALID、0000 年は RANGE。 */
export function parseYm(s: string): [number, number] {
  if (s.length !== 7 || s[4] !== '-' || !isDig(s.slice(0, 4)) || !isDig(s.slice(5))) {
    throw invalid('YYYY-MM の形ではありません', ec.YEAR_MONTH_FORMAT);
  }
  const y = Number(s.slice(0, 4));
  const m = Number(s.slice(5));
  if (m < 1 || m > 12) throw invalid('月は 1〜12 です', ec.BAD_MONTH);
  if (y < 1) throw rangeError();
  return [y, m];
}

export function fmtYm(y: number, m: number): string {
  return pad(y, 4) + '-' + pad(m, 2);
}

export function ymAdd(y: number, m: number, k: number): [number, number] {
  const t = y * 12 + (m - 1) + k;
  const y2 = fdiv(t, 12);
  const m2 = mod(t, 12) + 1;
  if (!(y2 >= 1 && y2 <= 9999)) throw rangeError();
  return [y2, m2];
}

export function needYear(y: number): void {
  if (!(y >= 1 && y <= 9999)) throw rangeError('年は 1〜9999 です', dtec.YEAR_OUT_OF_RANGE);
}

export function needMonth(m: number): void {
  if (!(m >= 1 && m <= 12)) throw invalid('月は 1〜12 です', ec.BAD_MONTH);
}

// ---- 曜日の名前
export const WD_KANJI = '月火水木金土日';
export const WD_EN3 = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
export const WD_EN = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/** 元号（名前・略記の英字・1 文字・初日・末日 または null） */
export interface EraRow {
  readonly name: string;
  readonly abbr: string;
  readonly one: string;
  readonly first: number;
  readonly last: number | null;
}

export const ERAS: readonly EraRow[] = [
  { name: '明治', abbr: 'M', one: '明', first: toOrd(1868, 1, 25), last: toOrd(1912, 7, 29) },
  { name: '大正', abbr: 'T', one: '大', first: toOrd(1912, 7, 30), last: toOrd(1926, 12, 24) },
  { name: '昭和', abbr: 'S', one: '昭', first: toOrd(1926, 12, 25), last: toOrd(1989, 1, 7) },
  { name: '平成', abbr: 'H', one: '平', first: toOrd(1989, 1, 8), last: toOrd(2019, 4, 30) },
  { name: '令和', abbr: 'R', one: '令', first: toOrd(2019, 5, 1), last: null },
];
export const WAREKI_MIN_ORD = toOrd(WAREKI_MIN_YEAR, 1, 1);
export const WAREKI_MAX_ORD = toOrd(WAREKI_MAX_YEAR, 12, 31);

/** 通日の元号の行（1873-01-01〜2099-12-31 の外は RANGE） */
export function eraOfOrd(n: number): EraRow {
  if (n < WAREKI_MIN_ORD || n > WAREKI_MAX_ORD) throw rangeError('和暦は 1873-01-01〜2099-12-31 だけです', dtec.WAREKI_OUT_OF_RANGE);
  for (let i = ERAS.length - 1; i >= 0; i--) {
    if (n >= ERAS[i]!.first) return ERAS[i]!;
  }
  throw new Error('到達しない');
}

/** [元号の行, 元号の年] */
export function eraParts(n: number): [EraRow, number] {
  const e = eraOfOrd(n);
  return [e, fromOrd(n)[0] - fromOrd(e.first)[0] + 1];
}

// ---- 祝日（既存の日付モジュールの表。範囲外は RANGE）
const holCache = new Map<number, string | null>();

/** 祝日の名前。祝日でなければ null。1955〜2099 年の外は RANGE。 */
export function holidayName(n: number): string | null {
  const hit = holCache.get(n);
  if (hit !== undefined) return hit;
  const y = fromOrd(n)[0];
  if (y < HOL_MIN || y > HOL_MAX) throw rangeError('祝日は 1955〜2099 年だけです', dtec.HOLIDAY_YEAR_OUT_OF_RANGE);
  if (holCache.size > 20000) holCache.clear();
  const v = nameOfDays(n - EPOCH_OFFSET);
  holCache.set(n, v);
  return v;
}
