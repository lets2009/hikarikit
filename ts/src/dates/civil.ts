// 内部用: 年月日だけで日付を扱う（Date・時刻・タイムゾーンを使わない）。
// 日付は「1970-01-01 を 0 とする通算日数」（整数）で持ち、文字列 'YYYY-MM-DD' と相互に変換する。
import { HikariKitDateError } from './error.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';

/** 年・月・日の数値で日付を表す（月は 1〜12、日は 1〜31） */
export interface YearMonthDay {
  readonly year: number;
  readonly month: number;
  readonly day: number;
}

/**
 * 日付の渡し方。
 * - `'YYYY-MM-DD'` 形式の文字列（例 `'2026-12-09'`）
 * - `{ year, month, day }`（月は 1〜12）
 *
 * JavaScript の `Date` は受け取らない（時刻・タイムゾーンで日がずれるため）。
 * `Date` から変換するときは {@link fromJsDate} を使う。
 */
export type DateInput = string | YearMonthDay;

/** 扱える年の範囲 */
export const MIN_YEAR_SUPPORTED = 1;
export const MAX_YEAR_SUPPORTED = 9999;

export function isLeapYear(y: number): boolean {
  return (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;
}

export function daysInMonth(y: number, m: number): number {
  switch (m) {
    case 2:
      return isLeapYear(y) ? 29 : 28;
    case 4:
    case 6:
    case 9:
    case 11:
      return 30;
    default:
      return 31;
  }
}

/** 年月日 → 通算日数（1970-01-01 = 0。H. Hinnant の civil 変換。整数だけで計算） */
export function toDays(y: number, m: number, d: number): number {
  const yy = m <= 2 ? y - 1 : y;
  const era = Math.floor(yy / 400);
  const yoe = yy - era * 400;
  const doy = Math.floor((153 * (m + (m > 2 ? -3 : 9)) + 2) / 5) + d - 1;
  const doe = yoe * 365 + Math.floor(yoe / 4) - Math.floor(yoe / 100) + doy;
  return era * 146097 + doe - 719468;
}

/** 通算日数 → 年月日 */
export function fromDays(n: number): { y: number; m: number; d: number } {
  const z = n + 719468;
  const era = Math.floor(z / 146097);
  const doe = z - era * 146097;
  const yoe = Math.floor((doe - Math.floor(doe / 1460) + Math.floor(doe / 36524) - Math.floor(doe / 146096)) / 365);
  const doy = doe - (365 * yoe + Math.floor(yoe / 4) - Math.floor(yoe / 100));
  const mp = Math.floor((5 * doy + 2) / 153);
  const d = doy - Math.floor((153 * mp + 2) / 5) + 1;
  const m = mp < 10 ? mp + 3 : mp - 9;
  const y = yoe + era * 400 + (m <= 2 ? 1 : 0);
  return { y, m, d };
}

/** 曜日（0=日曜 … 6=土曜） */
export function weekday(days: number): number {
  return (((days + 4) % 7) + 7) % 7;
}

function pad(n: number, w: number): string {
  let s = String(n);
  while (s.length < w) {
    s = '0' + s;
  }
  return s;
}

/** 通算日数 → 'YYYY-MM-DD' */
export function formatDays(n: number): string {
  const { y, m, d } = fromDays(n);
  return pad(y, 4) + '-' + pad(m, 2) + '-' + pad(d, 2);
}

function invalid(message: string, errorCode: string | null = null): HikariKitDateError {
  return new HikariKitDateError('INVALID', message, errorCode);
}

/** 年月日の数値を検査して通算日数にする。存在しない日付は INVALID、年が 1〜9999 の外は RANGE */
export function ymdToDays(year: number, month: number, day: number): number {
  if (!Number.isInteger(year) || !Number.isInteger(month) || !Number.isInteger(day)) {
    throw invalid('年・月・日は整数で指定してください');
  }
  if (year < MIN_YEAR_SUPPORTED || year > MAX_YEAR_SUPPORTED) {
    throw new HikariKitDateError('RANGE', '年は 1〜9999 だけ扱えます: ' + year, ec.YEAR_OUT_OF_RANGE);
  }
  if (month < 1 || month > 12 || day < 1 || day > daysInMonth(year, month)) {
    throw invalid('存在しない日付です: ' + year + '-' + month + '-' + day, com.NO_SUCH_DATE);
  }
  return toDays(year, month, day);
}

/** DateInput を通算日数にする。形式の誤りは INVALID */
export function parseInput(date: DateInput): number {
  if (typeof date === 'string') {
    const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(date);
    if (m === null) {
      throw invalid("日付は 'YYYY-MM-DD' の形で指定してください: " + date);
    }
    return ymdToDays(Number(m[1]), Number(m[2]), Number(m[3]));
  }
  if (date !== null && typeof date === 'object') {
    return ymdToDays(date.year, date.month, date.day);
  }
  throw invalid("日付は 'YYYY-MM-DD' の文字列か { year, month, day } で指定してください");
}

/**
 * JavaScript の `Date` から年月日（'YYYY-MM-DD'）を取り出す。
 * 既定は実行環境のローカルの年月日。`utc` を true にすると UTC の年月日。
 * 時刻は捨てる。以降の計算は年月日だけで行うので、実行環境のタイムゾーンに左右されない。
 */
export function fromJsDate(date: Date, utc: boolean = false): string {
  const y = utc ? date.getUTCFullYear() : date.getFullYear();
  const m = (utc ? date.getUTCMonth() : date.getMonth()) + 1;
  const d = utc ? date.getUTCDate() : date.getDate();
  if (Number.isNaN(y)) {
    throw invalid('不正な Date です');
  }
  return formatDays(ymdToDays(y, m, d));
}
