// 締め・支払い・契約の内部の部品。日付は 0001-01-01 を 1 とする通日（整数）で計算する。
import { fullwidthAsciiToHalf, invalid, parseError } from '../bizcore/index.js';
import { dim, fromOrd, toOrd, ymAdd } from '../dates_calc/core.js';
import { isBd, parseCalendar, step } from '../dates_calendar/calendar.js';
import type { Cal } from '../dates_calendar/calendar.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';

export { parseCalendar };
export type { Cal };

/** 一覧の要素の上限 */
export const LIST_LIMIT = 3700;
/** 月の一覧の上限（100 年） */
export const MONTH_LIMIT = 1200;
/** 更新の回数の上限 */
export const RENEW_LIMIT = 10000;
/** 期間の上限（1,000 年） */
export const TERM_MONTHS_MAX = 12000;
export const TERM_DAYS_MAX = 3660000;
export const SITE_DAYS_MAX = 3650;
export const SITE_MONTHS_MAX = 120;

const WS = ' \t\r\n';

/** 全角英数を半角にして、空白（全角も）を全部取る。書き方（締めと支払い・期間・サイト）を読む前の整形 */
export function squash(text: string): string {
  let out = '';
  for (const c of fullwidthAsciiToHalf(text)) if (!WS.includes(c)) out += c;
  return out;
}

/** s の i から ASCII の数字を読む → [値, 次の位置]。数字が無い・maxlen 桁を超えるときは !PARSE */
export function digitsAt(s: string, i: number, maxlen: number): [number, number] {
  let j = i;
  while (j < s.length && s[j]! >= '0' && s[j]! <= '9') j++;
  if (j === i || j - i > maxlen) throw parseError('締め・支払い・期間・サイトの書き方が読み取れません', null, ec.UNREADABLE);
  return [Number(s.slice(i, j)), j];
}

/** y 年 m 月の締め日（c=0 や月の日数以上は月末）の通日 */
export function closeOf(y: number, m: number, c: number): number {
  const dm = dim(y, m);
  return toOrd(y, m, c === 0 || c >= dm ? dm : c);
}

/** n 日を含む締めの期間の締め日（通日） */
export function closingOrd(n: number, c: number): number {
  const [y, m] = fromOrd(n);
  const e = closeOf(y, m, c);
  if (n <= e) return e;
  const [y2, m2] = ymAdd(y, m, 1);
  return closeOf(y2, m2, c);
}

/** 列挙の番号の確かめ（範囲の検査より先に行う。boundary-rules §4） */
export function needEnum(value: number, allowed: readonly number[]): void {
  if (!allowed.includes(value)) throw invalid(null, '番号が不正です', com.BAD_ENUM);
}

function sameYm(a: number, b: number): boolean {
  const x = fromOrd(a);
  const y = fromOrd(b);
  return x[0] === y[0] && x[1] === y[1];
}

/**
 * 休みの日の寄せ方（dates.calendar.adjust と同じ。定義は読み込み済み）。0 そのまま・1 翌営業日・2 前営業日・
 * 3 翌営業日（月をまたぐなら前営業日）・4 前営業日（月をまたぐなら翌営業日）。
 */
export function adjustDay(cal: Cal, n: number, mode: number): number {
  if (mode === 0 || isBd(cal, n)) return n;
  if (mode === 1) return step(cal, n, 1);
  if (mode === 2) return step(cal, n, -1);
  if (mode === 3) {
    const f = step(cal, n, 1);
    return sameYm(f, n) ? f : step(cal, n, -1);
  }
  const p = step(cal, n, -1);
  return sameYm(p, n) ? p : step(cal, n, 1);
}

export function isBusinessDay(cal: Cal, n: number): boolean {
  return isBd(cal, n);
}
