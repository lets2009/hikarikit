// 移行・変換の共通の部品（migrate・codemap・reconcile_totals・delta・validate が使う内部のモジュール）。
//
// 数のゆれの読み取り（readNumber）・空と真偽のゆれ・全角半角のゆれの吸収・長さの数え方・spec（オプション）の読み取りの補助・表の補助。
// 浮動小数点は使わない。エラーは bizcore の HikariKitError（日付の部品のエラー HikariKitDateError はそのまま通す）。
import {
  HikariKitError, fullwidthAsciiToHalf, invalid, parseError, parseSpec, rangeError, roundDiv, specInt,
} from '../bizcore/index.js';
import type { ErrorKind, Spec } from '../bizcore/index.js';
import { HikariKitDateError } from '../dates/error.js';
import { Cp932 } from '../text/index.js';
import * as ec from './error_codes.js';

/** 表の行数 */
export const MAX_ROWS = 2000000;
/** 列番号・定義の規則の数 */
export const MAX_COLS = 1000;
/** 長さ・幅・桁位置の引数 */
export const MAX_LEN = 1000000;
/** 小数の桁数の合計 */
export const MAX_DIGITS = 38;
/** 合計の小数点以下の桁数 */
export const MAX_SCALE_SUM = 9;
/** 64 ビット符号つき整数の最大（合計の答えの範囲） */
export const I63 = (1n << 63n) - 1n;
/** 一覧の要素数 */
export const MAX_LIST = 1000000;
/** 空白として扱う文字（前後を取る・空の判定） */
const WS = ' \t\r\n　';

/** 実行役の取り決めで !RANGE などに書き直されるエラー（このモジュールの例外と、日付の部品の例外） */
export type Caught = HikariKitError | HikariKitDateError;

export function isCatch(e: unknown): e is Caught {
  return e instanceof HikariKitError || e instanceof HikariKitDateError;
}

/** エラーを実行役の書き方（`!INVALID@場所` など）にする */
export function codeOf(e: Caught): string {
  const where = (e as { where?: string | null }).where;
  /* node:coverage ignore next 2 */
  return '!' + e.kind + (typeof where === 'string' ? '@' + where : ''); // 変換の規則が呼ぶ部品の例外に場所は付かない（場所つきは at() で付ける表の行・列の位置だけ）
}

/**
 * 表の where 番目（行:列）で起きたエラー e を、場所つきのエラーにする。
 * !RANGE は場所を付けない。!PARSE（欄の中身が読めない）は !INVALID@場所（docs/boundary-rules.md §1.2・§2.1: 場所 @ は !INVALID だけ）。
 */
export function at(e: Caught, where: string): HikariKitError {
  let kind: ErrorKind = e.kind as ErrorKind;
  let code = e.errorCode;
  if (kind === 'RANGE') return new HikariKitError('RANGE', '', null, code);
  if (kind === 'PARSE') {
    // 種類が !INVALID に変わるので、元の番号（!PARSE の番号）は引き継げない（番号の種類は 1 つ）
    kind = 'INVALID';
    code = ec.CELL_UNREADABLE;
  }
  return new HikariKitError(kind, '', where, code);
}

/** 既存のモジュールの関数を呼ぶ。そのモジュールの例外は !INVALID にする（日付・このモジュールの例外はそのまま） */
export function lib<T>(f: () => T): T {
  try {
    return f();
  } catch (e) {
    if (isCatch(e)) throw e;
    /* node:coverage ignore next 4 */
    if (e instanceof Error && e.name.startsWith('HikariKit')) throw invalid(null, '不正な値です', (e as { errorCode?: string | null }).errorCode ?? null);
    throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
  }
}

export const foldWidth = fullwidthAsciiToHalf;

/** `名前=値;…`（bizcore の parseSpec と同じ決まり） */
export function parseOpts(spec: string, allowed: readonly string[], required: readonly string[] = []): Spec {
  return parseSpec(spec, allowed, required);
}

/** spec の整数（`-?[0-9]+`・18 桁まで）。無ければ default。形・範囲の誤りは !INVALID@名前 */
export function optInt(o: Spec, name: string, lo: number, hi: number, dflt: number): number {
  return Number(specInt(o, name, { lo, hi, default: BigInt(dflt) }));
}

/** `1,3,5` の列番号の並び（1〜1000・重なりなし）。無ければ null。誤りは !INVALID@名前 */
export function optCols(o: Spec, name: string, maxn = 100): number[] | null {
  const v = o.get(name);
  if (v === undefined) return null;
  return parseCols(v, name, maxn);
}

export function isDig(s: string): boolean {
  if (s.length === 0) return false;
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i);
    if (c < 48 || c > 57) return false;
  }
  return true;
}

export function strip(s: string): string {
  let a = 0;
  let b = s.length;
  while (a < b && WS.includes(s[a]!)) a++;
  while (b > a && WS.includes(s[b - 1]!)) b--;
  return s.slice(a, b);
}

export function asciiLower(s: string): string {
  let out = '';
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i);
    out += c >= 65 && c <= 90 ? String.fromCharCode(c + 32) : s[i];
  }
  return out;
}

/** 照合のためのキーのゆれの吸収。flags: 1 前後の空白を取る・2 全角の英数記号を半角に・4 英大文字を小文字に（この順に適用: 2 → 1 → 4） */
export function foldKey(s0: string, flags: number): string {
  let s = s0;
  if (flags & 2) s = foldWidth(s);
  if (flags & 1) s = strip(s);
  if (flags & 4) s = asciiLower(s);
  return s;
}

export function parseCols(v: string, where: string, maxn = 100): number[] {
  const parts = v.split(',');
  if (parts.length > maxn) throw invalid(where, '列番号の指定が不正です', ec.BAD_COLUMN_LIST);
  const out: number[] = [];
  for (const p of parts) {
    if (!isDig(p) || p.length > 4 || p[0] === '0') throw invalid(where, '列番号の指定が不正です', ec.BAD_COLUMN_LIST);
    const n = Number(p);
    if (n < 1 || n > MAX_COLS || out.includes(n)) throw invalid(where, '列番号の指定が不正です', ec.BAD_COLUMN_LIST);
    out.push(n);
  }
  return out;
}

export function checkTable(t: readonly unknown[]): void {
  if (t.length > MAX_ROWS) throw rangeError('表の行が多すぎます', ec.TOO_MANY_ROWS);
}

/** 1 始まりの列番号のセル。行が短ければ空 */
export function cell(row: readonly string[], c: number): string {
  return c <= row.length ? row[c - 1]! : '';
}

export function width(t: readonly (readonly string[])[]): number {
  let m = 0;
  for (const r of t) if (r.length > m) m = r.length;
  return m;
}

export function needCol(c: number): number {
  if (c < 1) throw invalid(null, '列番号が 1 未満です', ec.BAD_COLUMN_NUMBER);
  if (c > MAX_COLS) throw rangeError('列番号が大きすぎます', ec.COLUMN_TOO_LARGE);
  return c;
}

// ---------------------------------------------------------------- 10 進数（整数部 × 10^-scale の整数で持つ）
const babs = (a: bigint): bigint => (a < 0n ? -a : a);

/**
 * 数のゆれを読んで [符号つき整数, 小数点以下の桁数] にする。
 *
 * 受ける形（前後の空白は無視。全角の数字・記号は半角と同じ）: `1234` `1,234`（3 桁区切りだけ）`12.50` `+5` `-5` `−5` `△5` `▲5`
 * `(1,234)` `¥1,234` `1,234円` `5-`（末尾のマイナス）`-¥5`。負の印は 1 つだけ。読めないと !PARSE、桁が 38 を超えると !RANGE。
 * mode 0 そのまま・1 整数だけ（小数点以下がすべて 0 なら落とす。0 以外があれば !INVALID）・2 小数点以下の末尾の 0 を落とす。
 */
export function readNumber(text: string, mode = 0): [bigint, number] {
  let s = foldWidth(text);
  s = s.replaceAll('－', '-').replaceAll('−', '-').replaceAll('￥', '¥').replaceAll('，', ',');
  s = strip(s);
  let neg = 0;
  if (s.startsWith('(') && s.endsWith(')') && s.length >= 2) {
    neg += 1;
    s = strip(s.slice(1, -1));
  }
  if (s.startsWith('△') || s.startsWith('▲')) {
    neg += 1;
    s = strip(s.slice(1));
  }
  if (s.startsWith('+') || s.startsWith('-')) {
    if (s[0] === '-') neg += 1;
    s = strip(s.slice(1));
  }
  if (s.startsWith('¥')) {
    s = strip(s.slice(1));
    if (s.startsWith('+') || s.startsWith('-')) {
      if (s[0] === '-') neg += 1;
      s = strip(s.slice(1));
    }
  }
  if (s.endsWith('円')) s = strip(s.slice(0, -1));
  if (s.endsWith('-')) {
    neg += 1;
    s = strip(s.slice(0, -1));
  }
  if (neg > 1 || s === '') throw parseError('数として読めません', null, ec.NUMBER_UNREADABLE);
  let ip: string;
  let fp: string;
  const dot = s.indexOf('.');
  if (dot >= 0) {
    ip = s.slice(0, dot);
    fp = s.slice(dot + 1);
    if (!isDig(fp)) throw parseError('数として読めません', null, ec.NUMBER_UNREADABLE);
  } else {
    ip = s;
    fp = '';
  }
  if (ip.includes(',')) {
    const g = ip.split(',');
    if (!(g[0]!.length >= 1 && g[0]!.length <= 3 && g.slice(1).every((x) => x.length === 3) && g.every(isDig))) throw parseError('数として読めません', null, ec.NUMBER_UNREADABLE);
    ip = g.join('');
  }
  if (!isDig(ip)) throw parseError('数として読めません', null, ec.NUMBER_UNREADABLE);
  ip = ip.replace(/^0+/, '') || '0';
  if (mode === 2) {
    fp = fp.replace(/0+$/, '');
  } else if (mode === 1) {
    if (fp.replace(/^0+|0+$/g, '') !== '') throw invalid(null, '整数にできません', ec.NOT_WHOLE_NUMBER);
    fp = '';
  }
  if ((ip === '0' ? 0 : ip.length) + fp.length > MAX_DIGITS) throw rangeError('数の桁が多すぎます', ec.NUMBER_TOO_LONG); // 整数部が 0 だけなら 0 桁と数える
  const v = BigInt(ip + fp);
  return [neg > 0 && v !== 0n ? -v : v, fp.length];
}

export function fmtDec(v: bigint, scale: number): string {
  const a = babs(v);
  const s = a.toString().padStart(scale + 1, '0');
  const body = scale === 0 ? s : s.slice(0, s.length - scale) + '.' + s.slice(s.length - scale);
  return v < 0n ? '-' + body : body;
}

export function rescale(v: bigint, s: number, nw: number, mode: number): bigint {
  if (nw >= s) return v * 10n ** BigInt(nw - s);
  return roundDiv(v, 10n ** BigInt(s - nw), mode);
}

export function ndigits(v: bigint): number {
  return babs(v).toString().length;
}

export function decCmp(a: readonly [bigint, number], b: readonly [bigint, number]): number {
  const [va, sa] = a;
  const [vb, sb] = b;
  const s = Math.max(sa, sb);
  const x = va * 10n ** BigInt(s - sa);
  const y = vb * 10n ** BigInt(s - sb);
  return (x > y ? 1 : 0) - (x < y ? 1 : 0);
}

// ---------------------------------------------------------------- 空・真偽のゆれ
export const BLANK_TOKENS = ['', 'null', 'nil', 'n/a', '-', '--', '\\n'];
export const TRUE_TOKENS = ['1', 'y', 'yes', 'true', 't', 'on', '有', '有り', 'あり', '○', '〇', '◯', '◎', 'はい', '要', '真'];
export const FALSE_TOKENS = ['0', 'n', 'no', 'false', 'f', 'off', '無', '無し', 'なし', '×', '✕', 'いいえ', '不要', '偽'];

const tok = (s: string): string => asciiLower(strip(foldWidth(s)));

export function isBlank(text: string): boolean {
  return BLANK_TOKENS.includes(tok(text));
}

/** 真偽のゆれ。空のゆれは null、読めなければ !INVALID */
export function parseBool(text: string): boolean | null {
  const t = tok(text);
  if (BLANK_TOKENS.includes(t)) return null;
  if (TRUE_TOKENS.includes(t)) return true;
  if (FALSE_TOKENS.includes(t)) return false;
  throw invalid(null, '真偽として読めません', ec.BAD_BOOL);
}

// ---------------------------------------------------------------- 長さ・文字
/** unit: 0 文字数・1 CP932 のバイト数・2 UTF-8 のバイト数。c は 1 文字のコードポイント */
export function charLen(o: number, unit: number): number {
  if (unit === 0) return 1;
  if (unit === 2) return o < 0x80 ? 1 : o < 0x800 ? 2 : o < 0x10000 ? 3 : 4;
  if (!Cp932.isCp932Char(o)) throw invalid(null, 'CP932 で表せない文字があります', ec.CHAR_NOT_CP932);
  return o <= 0x7f || (o >= 0xff61 && o <= 0xff9f) ? 1 : 2;
}

export function textLength(s: string, unit: number): number {
  let n = 0;
  for (const c of s) n += charLen(c.codePointAt(0)!, unit);
  return n;
}

export function surrogateFree(s: string): void {
  for (const c of s) {
    const o = c.codePointAt(0)!;
    if (o >= 0xd800 && o <= 0xdfff) throw invalid(null, '文字列に不正な文字が含まれています', ec.SURROGATE_CHAR);
  }
}

/**
 * (整数, 桁数) の並びの合計。桁数は最大の桁数にそろえる。桁数が 9 を超えると !RANGE。
 * check なら合計（桁をそろえた整数）が 64 ビット符号つき整数の範囲（±(2^63−1)）に入らないとき !RANGE（答えだけを確かめる。途中の値は見ない）。
 * check でない（等しいかを調べるだけの）ときは大きさを見ない。
 */
export function sumScaled(vals: readonly (readonly [bigint, number])[], check = true): [bigint, number] {
  let sc = 0;
  for (const [, s] of vals) if (s > sc) sc = s;
  if (sc > MAX_SCALE_SUM) throw rangeError('小数点以下の桁数が多すぎます', ec.SCALE_TOO_LARGE);
  let total = 0n;
  for (const [v, s] of vals) total += v * 10n ** BigInt(sc - s);
  if (check && babs(total) > I63) throw rangeError('合計が範囲の外です', ec.SUM_OUT_OF_RANGE);
  return [total, sc];
}

export function dataRows(table: readonly (readonly string[])[], header: boolean | number): Array<[number, readonly string[]]> {
  checkTable(table);
  const out: Array<[number, readonly string[]]> = [];
  table.forEach((r, i) => {
    if (!(header && i === 0)) out.push([i + 1, r]);
  });
  return out;
}

/** 文字列の比べ方（コードポイントの順。Python の文字列の大小と同じ。UTF-16 の並びとはサロゲートの扱いが違う） */
export function cmpStr(a: string, b: string): number {
  const x = Array.from(a);
  const y = Array.from(b);
  const n = Math.min(x.length, y.length);
  for (let i = 0; i < n; i++) {
    const p = x[i]!.codePointAt(0)!;
    const q = y[i]!.codePointAt(0)!;
    if (p !== q) return p < q ? -1 : 1;
  }
  return x.length === y.length ? 0 : x.length < y.length ? -1 : 1;
}

/** 文字列の並べ替え（コードポイントの順）。元の配列は変えない */
export function sortedStr(xs: Iterable<string>): string[] {
  return [...xs].sort(cmpStr);
}
