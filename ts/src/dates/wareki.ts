/**
 * 和暦（元号）の変換。
 *
 * 対応範囲は 1873-01-01（明治6年＝グレゴリオ暦の採用）から。
 * 「元年」表記・英字表記・全角入力の読み取り・元号の期間外の厳密なエラーに対応する。
 * 日付は 'YYYY-MM-DD' の文字列か `{ year, month, day }` で渡し、結果は 'YYYY-MM-DD' の文字列。
 */
import { daysInMonth, formatDays, fromDays, parseInput, toDays } from './civil.js';
import type { DateInput } from './civil.js';
import { ERAS } from './era.js';
import type { Era } from './era.js';
import { HikariKitDateError } from './error.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt, lookDate, lookEnum } from '../com_error_detail.js';

/**
 * 書式。
 * - `'KANJI'` 令和元年5月1日
 * - `'KANJI_NUM'` 令和1年5月1日
 * - `'ALPHA'` R1.5.1
 * - `'ALPHA_PAD'` R01.05.01
 */
export type WarekiStyle = 'KANJI' | 'KANJI_NUM' | 'ALPHA' | 'ALPHA_PAD';

/** 扱う最初の日 */
export const MIN_DATE = '1873-01-01';
const MIN_DAYS = toDays(1873, 1, 1);
const SHORT_KANJI = ['明', '大', '昭', '平', '令'];

function eraOfDays(days: number, text: string): Era {
  if (days < MIN_DAYS) {
    throw new HikariKitDateError('RANGE', '1873-01-01 より前は扱えません', ec.WAREKI_OUT_OF_RANGE);
  }
  for (let i = ERAS.length - 1; i >= 0; i--) {
    if (days >= ERAS[i]!.startDays) {
      return ERAS[i]!;
    }
  }
  throw new Error('到達しない');
}

/** 日付の元号。範囲外は RANGE */
export function eraOf(date: DateInput): Era {
  const n = parseInput(date);
  return eraOfDays(n, formatDays(n));
}

/** 和暦の年（元年は 1） */
export function eraYear(date: DateInput): number {
  const n = parseInput(date);
  return fromDays(n).y - eraOfDays(n, formatDays(n)).startYear + 1;
}

/**
 * 元号・和暦年・月・日 → 日付（'YYYY-MM-DD'）。
 * その元号の期間に無い日付（平成31年5月1日 など）は INVALID。
 */
export function toDate(era: Era, year: number, month: number, day: number): string {
  if (!Number.isInteger(year) || !Number.isInteger(month) || !Number.isInteger(day)
      || year < 1 || year > 9999 - era.startYear + 1) {
    throw invalid('和暦の年が不正です', ec.BAD_ERA_YEAR);
  }
  const y = era.startYear + year - 1;
  if (month < 1 || month > 12 || day < 1 || day > daysInMonth(y, month)) {
    throw invalid('存在しない日付です', com.NO_SUCH_DATE);
  }
  const n = toDays(y, month, day);
  if (n < MIN_DAYS) {
    throw new HikariKitDateError('RANGE', '1873-01-01 より前は扱えません', ec.WAREKI_OUT_OF_RANGE);
  }
  if (eraOfDays(n, formatDays(n)) !== era) {
    throw invalid(era.kanji + 'の期間外です', ec.OUTSIDE_ERA);
  }
  return formatDays(n);
}

function pad2(n: number): string {
  return n < 10 ? '0' + n : String(n);
}

/** 和暦の文字列にする（書式の既定は 'KANJI'） */
export function format(date: DateInput, style: WarekiStyle = 'KANJI'): string {
  try {
    const n = parseInput(date);
    const era = eraOfDays(n, formatDays(n));
    const c = fromDays(n);
    const ey = c.y - era.startYear + 1;
    switch (style) {
      case 'KANJI':
        return era.kanji + (ey === 1 ? '元' : String(ey)) + '年' + c.m + '月' + c.d + '日';
      case 'KANJI_NUM':
        return era.kanji + ey + '年' + c.m + '月' + c.d + '日';
      case 'ALPHA':
        return era.letter + ey + '.' + c.m + '.' + c.d;
      case 'ALPHA_PAD':
        return era.letter + pad2(ey) + '.' + pad2(c.m) + '.' + pad2(c.d);
      default:
        throw invalid('書式が不正です: ' + String(style));
    }
  } catch (err) {
    throw lookAt(err, ec.LOOK_WAREKI_FORMAT, [lookDate(date), lookEnum(style, [[0, 'KANJI'], [1, 'KANJI_NUM'], [2, 'ALPHA'], [3, 'ALPHA_PAD']])]);
  }
}

/**
 * 和暦の文字列を読む。
 *
 *     令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日
 *     R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１（全角も可・空白は無視）
 *
 * 読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。
 * 結果は 'YYYY-MM-DD'。
 */
export function parse(text: string): string {
  try {
    if (typeof text !== 'string') {
      throw parseError(text, ec.WAREKI_UNREADABLE);
    }
    let s = normalize(text);
    if (/^[1-5][0-9]{6}$/.test(s)) {
      // 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
      s = `${ERAS[Number(s[0]) - 1]!.letter}${s.slice(1, 3)}.${s.slice(3, 5)}.${s.slice(5, 7)}`;
    }
    const pos = { p: 0 };

    let era: Era | null = null;
    for (const e of ERAS) {
      if (s.startsWith(e.kanji)) {
        era = e;
        pos.p = e.kanji.length;
        break;
      }
    }
    for (let i = 0; era === null && i < ERAS.length; i++) {
      if (s.startsWith(SHORT_KANJI[i]!)) {
        era = ERAS[i]!;
        pos.p = 1;
      }
    }
    if (era === null && s.length > 0 && s.charCodeAt(0) < 0x80) {
      const c = s.charAt(0).toUpperCase();
      for (const e of ERAS) {
        if (c === e.letter) {
          era = e;
          pos.p = 1;
          break;
        }
      }
    }
    if (era === null) {
      throw parseError(text, ec.WAREKI_UNREADABLE);
    }

    let ey: number;
    if (s.startsWith('元', pos.p)) {
      ey = 1;
      pos.p++;
    } else {
      ey = readNumber(s, pos, text);
    }
    const sep1 = readSeparator(s, pos, '年');
    if (sep1 === 0) {
      throw parseError(text, ec.WAREKI_UNREADABLE);
    }
    const m = readNumber(s, pos, text);
    const sep2 = readSeparator(s, pos, '月');
    if (sep2 === 0 || sep1 !== sep2) {
      throw parseError(text, ec.WAREKI_UNREADABLE);
    }
    const d = readNumber(s, pos, text);
    if (sep1 === 1 && s.startsWith('日', pos.p)) {
      pos.p++;
    }
    if (pos.p !== s.length) {
      throw parseError(text, ec.WAREKI_UNREADABLE);
    }
    return toDate(era, ey, m, d);
  } catch (err) {
    throw lookAt(err, ec.LOOK_WAREKI_PARSE, [text]);
  }
}

/** 全角英数記号→半角、空白を除く */
function normalize(text: string): string {
  let sb = '';
  for (let i = 0; i < text.length; i++) {
    let c = text.charCodeAt(i);
    if (c === 0x20 || c === 0x09 || c === 0x0d || c === 0x0a || c === 0x3000) {
      continue;
    }
    if (c >= 0xff01 && c <= 0xff5e) {
      c = c - 0xff01 + 0x21;
    }
    sb += String.fromCharCode(c);
  }
  return sb;
}

function readNumber(s: string, pos: { p: number }, original: string): number {
  let p = pos.p;
  let v = 0;
  let n = 0;
  while (p < s.length && s.charAt(p) >= '0' && s.charAt(p) <= '9') {
    if (n >= 4) {
      throw parseError(original, ec.WAREKI_UNREADABLE);
    }
    v = v * 10 + (s.charCodeAt(p) - 48);
    p++;
    n++;
  }
  if (n === 0) {
    throw parseError(original, ec.WAREKI_UNREADABLE);
  }
  pos.p = p;
  return v;
}

/** 1=漢字, 2=記号, 0=なし */
function readSeparator(s: string, pos: { p: number }, kanji: string): number {
  if (pos.p >= s.length) {
    return 0;
  }
  const c = s.charAt(pos.p);
  if (c === kanji) {
    pos.p++;
    return 1;
  }
  if (c === '.' || c === '/' || c === '-') {
    pos.p++;
    return 2;
  }
  return 0;
}

function parseError(text: unknown, errorCode: string | null = null): HikariKitDateError {
  return new HikariKitDateError('PARSE', '和暦として読めません', errorCode);
}

function invalid(message: string, errorCode: string | null = null): HikariKitDateError {
  return new HikariKitDateError('INVALID', message, errorCode);
}
