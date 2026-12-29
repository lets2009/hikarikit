/**
 * 日付の読み書き：いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。
 *
 * 読み取りの誤りは、読めない形が PARSE、形は読めるが存在しない日・元号の期間外・曜日の食い違いが INVALID、
 * 範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が RANGE。仕様は docs/dates-ext.md。関数 id は `dates.text.*`。
 * 全角の英数・記号（U+FF01〜U+FF5E）だけ半角にする（Unicode の正規化は使わない）。数字は半角 0〜9 と漢数字だけ。
 */
import {
  ERAS, WAREKI_MAX_ORD, WAREKI_MIN_ORD, WD_EN, WD_EN3, WD_KANJI, dateOf, dim, eraParts, fmtYm, fromOrd, invalid,
  isDig, isoWd, ordOf, pad, parseError, parseYm, rangeError, toOrd,
} from '../dates_calc/core.js';
import type { DateInput, EraRow } from '../dates_calc/core.js';
import * as com from '../com_error_codes.js';
import * as dtec from '../dates/error_codes.js';
import * as cec from '../dates_calc/error_codes.js';
import * as ec from './error_codes.js';
import { lookAt, lookDate } from '../com_error_detail.js';

/** format_range の書式 */
export const RANGE_SEIREKI = 0; // 2026年4月1日〜2027年3月31日
export const RANGE_SEIREKI_SHORT = 1; // 2026年4月1日〜30日（同じ年・月を省く）
export const RANGE_WAREKI = 2; // 令和8年4月1日〜令和9年3月31日
export const RANGE_WAREKI_SHORT = 3;
/** format_year_month の書式 */
export const YM_SEIREKI = 0; // 2026年12月
export const YM_WAREKI = 1; // 令和8年12月
export const YM_ABBR = 2; // R8.12
export const YM_ABBR_ZERO = 3; // R08.12

const WS = ' \t\r\n　';

/** 全角の記号・英数（U+FF01〜U+FF5E）を半角にする。 */
function norm(text: string): string {
  let out = '';
  for (let i = 0; i < text.length; i++) {
    const o = text.charCodeAt(i);
    out += o >= 0xff01 && o <= 0xff5e ? String.fromCharCode(o - 0xfee0) : text[i];
  }
  return out;
}

function isWs(c: string): boolean {
  return c !== '' && WS.includes(c);
}

function stripWs(s: string): string {
  let i = 0;
  let j = s.length;
  while (i < j && isWs(s[i]!)) i++;
  while (j > i && isWs(s[j - 1]!)) j--;
  return s.slice(i, j);
}

/** ASCII だけ小文字にする */
function asciiLower(s: string): string {
  let out = '';
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i);
    out += c >= 65 && c <= 90 ? String.fromCharCode(c + 32) : s[i];
  }
  return out;
}

/** 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば null */
function weekdayToken(tok: string): number | null {
  if (tok.length === 1 && WD_KANJI.includes(tok)) return WD_KANJI.indexOf(tok) + 1;
  if (tok.length === 3 && WD_KANJI.includes(tok[0]!) && tok.slice(1) === '曜日') return WD_KANJI.indexOf(tok[0]!) + 1;
  const low = asciiLower(tok);
  for (let i = 0; i < 7; i++) {
    if (low === asciiLower(WD_EN3[i]!) || low === asciiLower(WD_EN[i]!)) return i + 1;
  }
  return null;
}

const KPOS = '〇一二三四五六七八九';
const KALL = KPOS + '十百千';

function isKall(c: string | undefined): boolean {
  return c !== undefined && c !== '' && KALL.includes(c);
}
function isDigit1(c: string | undefined): boolean {
  return c !== undefined && c.length === 1 && c >= '0' && c <= '9';
}

/** 語と語の間の空白（半角・全角・複数・タブ）を取り除く。数字の途中（`20 26`）に空白があれば PARSE。 */
function squeezeWs(s: string): string {
  let out = '';
  for (let i = 0; i < s.length; i++) {
    const c = s[i]!;
    if (isWs(c)) {
      if (i > 0 && i < s.length - 1) {
        const a = s[i - 1]!;
        let j = i + 1;
        while (j < s.length && isWs(s[j]!)) j++;
        const b = s[j]!; // 前後の空白は取り除いてあるので、空白の並びは文字列の最後まで続かない
        if ((isDigit1(a) || isKall(a)) && (isDigit1(b) || isKall(b))) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
      }
      continue;
    }
    out += c;
  }
  return out;
}

/**
 * 末尾の曜日を取り除く。[残り, ISO の曜日 or null]。決め: `(月)` `(月曜日)` `(Mon)` `(Monday)` のかっこつきと、
 * かっこなしの `月曜日` だけ。日付と曜日の間の空白は可。大文字小文字は区別しない（英語）。
 */
function stripWeekday(s: string): [string, number | null] {
  if (s.endsWith(')')) {
    const i = s.lastIndexOf('(');
    if (i >= 0) {
      const w = weekdayToken(s.slice(i + 1, -1));
      if (w !== null) return [stripWs(s.slice(0, i)), w];
    }
  }
  if (s.length >= 3 && s.endsWith('曜日') && WD_KANJI.includes(s[s.length - 3]!)) {
    return [stripWs(s.slice(0, -3)), WD_KANJI.indexOf(s[s.length - 3]!) + 1];
  }
  return [s, null];
}

type NumForm = ['pos', number] | ['place', boolean];
interface NumTok {
  kind: 'a' | 'k';
  value: number;
  form: NumForm | number; // 'a' のときは桁数
  next: number;
}

/**
 * 漢数字の並びの値。[値, 形] 形は ['pos', 文字数] か ['place', 千があるか]。読めなければ null。
 * 位取り（二千二十六・十二）と、〇 の並べ書き（二〇二六・一二）の両方。両方の混在は読めない。
 */
function kanjiValue(tok: string): [number, NumForm] | null {
  let allPos = true;
  for (const c of tok) {
    if (!KPOS.includes(c)) allPos = false;
  }
  if (allPos) {
    let v = 0;
    for (const c of tok) v = v * 10 + KPOS.indexOf(c);
    return [v, ['pos', tok.length]];
  }
  const nonZero = '一二三四五六七八九';
  let pos = 0;
  let total = 0;
  let hasSen = false;
  const units: Array<[string, number]> = [['千', 1000], ['百', 100], ['十', 10]];
  for (const [unit, mult] of units) {
    if (pos + 1 < tok.length && nonZero.includes(tok[pos]!) && tok[pos + 1] === unit) {
      total += KPOS.indexOf(tok[pos]!) * mult;
      pos += 2;
      hasSen = hasSen || unit === '千';
    } else if (pos < tok.length && tok[pos] === unit) {
      total += mult;
      pos += 1;
      hasSen = hasSen || unit === '千';
    }
  }
  if (pos < tok.length && nonZero.includes(tok[pos]!)) {
    total += KPOS.indexOf(tok[pos]!);
    pos += 1;
  }
  if (pos !== tok.length) return null;
  return [total, ['place', hasSen]];
}

/** 数を読む。数でなければ null。漢数字の文法違反は PARSE。 */
function readNum(s: string, i: number): NumTok | null {
  if (i >= s.length) return null;
  const c = s[i]!;
  if (isDigit1(c)) {
    let j = i;
    while (j < s.length && isDigit1(s[j])) j++;
    return { kind: 'a', value: Number(s.slice(i, j)), form: j - i, next: j };
  }
  if (isKall(c)) {
    let j = i;
    while (j < s.length && isKall(s[j])) j++;
    const r = kanjiValue(s.slice(i, j));
    if (r === null) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
    return { kind: 'k', value: r[0], form: r[1], next: j };
  }
  return null;
}

/** 元号の書き出し。[元号, 読んだ長さ] か [null, 0] */
function readEraPrefix(s: string): [EraRow | null, number] {
  for (const e of ERAS) {
    if (s.startsWith(e.name)) return [e, 2];
  }
  for (const e of ERAS) {
    if (s.startsWith(e.one)) return [e, 1];
  }
  if (s.length > 0) {
    const c = s.charCodeAt(0);
    if ((c >= 65 && c <= 90) || (c >= 97 && c <= 122)) {
      const up = String.fromCharCode(c >= 97 ? c - 32 : c);
      for (const e of ERAS) {
        if (up === e.abbr) return [e, 1];
      }
    }
  }
  return [null, 0];
}

/** 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り（2 桁・3 桁の年はあいまい → PARSE） */
function gregYearOk(tok: NumTok): boolean {
  if (tok.kind === 'a') return tok.form === 4;
  const f = tok.form as NumForm;
  return (f[0] === 'pos' && f[1] === 4) || (f[0] === 'place' && f[1]);
}

interface Scanned {
  era: EraRow | null;
  y: number;
  m: number;
  d: number | null;
}

/** 日付（年月日）か年月の書き方を読む。意味の検査はしない。 */
function scan(s: string, withDay: boolean): Scanned {
  if (withDay && s.length === 8 && isDig(s)) {
    return { era: null, y: Number(s.slice(0, 4)), m: Number(s.slice(4, 6)), d: Number(s.slice(6)) };
  }
  if (!withDay && s.length === 6 && isDig(s)) {
    return { era: null, y: Number(s.slice(0, 4)), m: Number(s.slice(4)), d: null };
  }
  const [era, k] = readEraPrefix(s);
  let i = k;
  let gan = false;
  let yv: number;
  let ykind: string;
  if (era !== null) {
    if (s.startsWith('元', i)) {
      gan = true;
      yv = 1;
      ykind = 'g';
      i += 1;
    } else {
      const t = readNum(s, i);
      if (t === null) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
      if (t.kind === 'a' && (t.form as number) > 3) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
      ykind = t.kind;
      yv = t.value;
      i = t.next;
    }
  } else {
    const t = readNum(s, i);
    if (t === null || !gregYearOk(t)) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
    ykind = t.kind;
    yv = t.value;
    i = t.next;
  }
  if (i >= s.length) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
  const sep = s[i]!;
  let marker: boolean;
  if (sep === '年') {
    marker = true;
  } else if ((sep === '.' || sep === '/' || sep === '-') && !gan && ykind === 'a') {
    marker = false; // 記号の区切りは半角の数だけ
  } else {
    throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
  }
  i += 1;
  let t = readNum(s, i);
  if (t === null || (t.kind === 'a' && (t.form as number) > 2) || (!marker && t.kind !== 'a')) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
  const mv = t.value;
  i = t.next;
  let dv: number | null = null;
  if (marker) {
    if (!s.startsWith('月', i)) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
    i += 1;
    if (withDay) {
      t = readNum(s, i);
      if (t === null || (t.kind === 'a' && (t.form as number) > 2)) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
      dv = t.value;
      i = t.next;
      if (!s.startsWith('日', i)) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
      i += 1;
    }
  } else if (withDay) {
    if (!s.startsWith(sep, i)) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
    t = readNum(s, i + 1);
    if (t === null || t.kind !== 'a' || (t.form as number) > 2) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
    dv = t.value;
    i = t.next;
  }
  if (i !== s.length) throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
  return { era, y: yv, m: mv, d: dv };
}

function resolveDate(era: EraRow | null, yv: number, m: number, d: number): number {
  if (era === null) {
    if (m < 1 || m > 12 || d < 1 || d > dim(yv, m)) throw invalid('存在しない日付です', com.NO_SUCH_DATE);
    if (yv < 1 || yv > 9999) throw rangeError('年が 1〜9999 の外です', dtec.YEAR_OUT_OF_RANGE);
    return toOrd(yv, m, d);
  }
  if (yv < 1) throw invalid('和暦の年が不正です', dtec.BAD_ERA_YEAR);
  const gy = fromOrd(era.first)[0] + yv - 1;
  if (m < 1 || m > 12 || d < 1 || d > dim(gy, m)) throw invalid('存在しない日付です', com.NO_SUCH_DATE);
  const n = toOrd(gy, m, d);
  if (n < WAREKI_MIN_ORD) throw rangeError('和暦で扱えない年です', dtec.WAREKI_OUT_OF_RANGE);
  if (n < era.first || (era.last !== null && n > era.last)) throw invalid('その元号の期間にない日です', dtec.OUTSIDE_ERA);
  if (n > WAREKI_MAX_ORD) throw rangeError('和暦で扱えない年です', dtec.WAREKI_OUT_OF_RANGE);
  return n;
}

function parseDateOrd(text: string): number {
  let s = stripWs(norm(text));
  const [rest, wd] = stripWeekday(s);
  s = rest;
  if (s === '') throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
  s = squeezeWs(s);
  const r = scan(s, true);
  const n = resolveDate(r.era, r.y, r.m, r.d!);
  if (wd !== null && isoWd(n) !== wd) throw invalid('日付と曜日が合いません', ec.WEEKDAY_MISMATCH); // 曜日が日付と合わない
  return n;
}

function fmtEraYear(ey: number, gan: boolean): string {
  return gan && ey === 1 ? '元' : String(ey);
}

const TOKENS = ['yyyy', 'dddd', 'aaaa', 'ggg', 'ddd', 'aaa', 'yy', 'mm', 'dd', 'gg', 'ee', 'm', 'd', 'g', 'e', 'E'];

function formatDateOrd(n: number, pattern: string): string {
  const [y, m, d] = fromOrd(n);
  const wd = isoWd(n) - 1;
  let out = '';
  let i = 0;
  while (i < pattern.length) {
    const c = pattern[i]!;
    if (c === '"') {
      const j = pattern.indexOf('"', i + 1);
      if (j < 0) throw invalid('表示形式の引用符が閉じていません', ec.UNCLOSED_QUOTE); // 決め: 閉じていない引用符は INVALID
      out += pattern.slice(i + 1, j);
      i = j + 1;
      continue;
    }
    let tok: string | null = null;
    for (const t of TOKENS) {
      if (pattern.startsWith(t, i)) {
        tok = t;
        break;
      }
    }
    if (tok === null) {
      out += c;
      i += 1;
      continue;
    }
    i += tok.length;
    switch (tok) {
      case 'yyyy': out += pad(y, 4); break;
      case 'yy': out += pad(y % 100, 2); break;
      case 'm': out += String(m); break;
      case 'mm': out += pad(m, 2); break;
      case 'd': out += String(d); break;
      case 'dd': out += pad(d, 2); break;
      case 'dddd': out += WD_EN[wd]; break;
      case 'ddd': out += WD_EN3[wd]; break;
      case 'aaaa': out += WD_KANJI[wd] + '曜日'; break;
      case 'aaa': out += WD_KANJI[wd]; break;
      default: {
        const [e, ey] = eraParts(n);
        if (tok === 'ggg') out += e.name;
        else if (tok === 'gg') out += e.one;
        else if (tok === 'g') out += e.abbr;
        else if (tok === 'e') out += String(ey);
        else if (tok === 'ee') out += pad(ey, 2);
        else out += fmtEraYear(ey, true);
      }
    }
  }
  return out;
}

function formatRangeOrd(a: number, b: number, style: number): string {
  if (style !== 0 && style !== 1 && style !== 2 && style !== 3) throw invalid('区分の番号が表にありません', com.BAD_ENUM);
  if (a > b) throw invalid('終了日が開始日より前です', cec.END_BEFORE_START);
  if (style === 0 || style === 1) {
    const [ay, am, ad] = fromOrd(a);
    const [by, bm, bd] = fromOrd(b);
    const left = `${ay}年${am}月${ad}日`;
    if (style === 1 && a === b) return left; // 同じ日なら日付 1 つだけ
    let right: string;
    if (style === 0 || ay !== by) right = `${by}年${bm}月${bd}日`;
    else if (am !== bm) right = `${bm}月${bd}日`;
    else right = `${bd}日`;
    return left + '〜' + right;
  }
  const [ea, eya] = eraParts(a);
  const [eb, eyb] = eraParts(b);
  const [, am, ad] = fromOrd(a);
  const [, bm, bd] = fromOrd(b);
  const left = `${ea.name}${fmtEraYear(eya, true)}年${am}月${ad}日`;
  if (style === 3 && a === b) return left;
  let right: string;
  if (style === 2 || ea !== eb || eya !== eyb) right = `${eb.name}${fmtEraYear(eyb, true)}年${bm}月${bd}日`;
  else if (am !== bm) right = `${bm}月${bd}日`;
  else right = `${bd}日`;
  return left + '〜' + right;
}

function parseYearMonthText(text: string): string {
  let s = stripWs(norm(text));
  s = squeezeWs(s);
  if (s.length > 1 && (s[s.length - 1] === '分' || s[s.length - 1] === '度')) s = s.slice(0, -1); // 決め: `分` `度` はどの書き方の後ろにもつけてよい
  if (s === '') throw parseError('日付・年月の書き方が読み取れません', ec.UNREADABLE);
  const r = scan(s, false);
  const m = r.m;
  if (m < 1 || m > 12) throw invalid('月が 1〜12 の外です', cec.BAD_MONTH);
  if (r.era === null) {
    if (r.y < 1 || r.y > 9999) throw rangeError('年が 1〜9999 の外です', dtec.YEAR_OUT_OF_RANGE);
    return fmtYm(r.y, m);
  }
  if (r.y < 1) throw invalid('和暦の年が不正です', dtec.BAD_ERA_YEAR);
  const gy = fromOrd(r.era.first)[0] + r.y - 1;
  const first = toOrd(gy, m, 1);
  const last = toOrd(gy, m, dim(gy, m));
  if (last < WAREKI_MIN_ORD) throw rangeError('和暦で扱えない年です', dtec.WAREKI_OUT_OF_RANGE);
  if (last < r.era.first || (r.era.last !== null && first > r.era.last)) throw invalid('その元号の期間にない日です', dtec.OUTSIDE_ERA); // その元号の日が 1 日も無い月
  if (first > WAREKI_MAX_ORD) throw rangeError('和暦で扱えない年です', dtec.WAREKI_OUT_OF_RANGE);
  return fmtYm(gy, m);
}

function formatYearMonthText(ym: string, style: number): string {
  const [y, m] = parseYm(ym);
  if (style === 0) return `${y}年${m}月`;
  if (style !== 1 && style !== 2 && style !== 3) throw invalid('区分の番号が表にありません', com.BAD_ENUM);
  const last = toOrd(y, m, dim(y, m)); // 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
  const [e, ey] = eraParts(last);
  if (style === 1) return `${e.name}${fmtEraYear(ey, true)}年${m}月`;
  if (style === 2) return `${e.abbr}${ey}.${m}`;
  return `${e.abbr}${pad(ey, 2)}.${pad(m, 2)}`;
}

/** 西暦・和暦・漢数字・曜日つきの日付を読んで 'YYYY-MM-DD' にする。 */
export function parseDate(text: string): string {
  try {
    return dateOf(parseDateOrd(text));
  } catch (err) {
    throw lookAt(err, ec.LOOK_TEXT_PARSE_DATE, [text]);
  }
}

/** Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く。 */
export function formatDate(date: DateInput, pattern: string): string {
  try {
    return formatDateOrd(ordOf(date), pattern);
  } catch (err) {
    throw lookAt(err, ec.LOOK_TEXT_FORMAT_DATE, [lookDate(date), pattern]);
  }
}

/** 期間を文字にする。from が後なら INVALID。 */
export function formatRange(from: DateInput, to: DateInput, style: number = 0): string {
  try {
    const a = ordOf(from);
    return formatRangeOrd(a, ordOf(to), style);
  } catch (err) {
    throw lookAt(err, ec.LOOK_TEXT_FORMAT_RANGE, [lookDate(from), lookDate(to), style]);
  }
}

/** 年月を読んで `YYYY-MM` にする。 */
export function parseYearMonth(text: string): string {
  try {
    return parseYearMonthText(text);
  } catch (err) {
    throw lookAt(err, ec.LOOK_TEXT_PARSE_YEAR_MONTH, [text]);
  }
}

/** `YYYY-MM` を文字にする（元号をまたぐ月は月末の日の元号）。 */
export function formatYearMonth(ym: string, style: number = 0): string {
  try {
    return formatYearMonthText(ym, style);
  } catch (err) {
    throw lookAt(err, ec.LOOK_TEXT_FORMAT_YEAR_MONTH, [ym, style]);
  }
}
