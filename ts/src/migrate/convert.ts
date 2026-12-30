// 変換の種類（kind）を名前で選ぶ値・列・表の一括変換と、桁あふれの検出（仕様は 説明書_データ移行モジュール.md）。
//
// 既存のモジュール（カナ・名寄せ・電話番号・和暦・日付の読み書き・CP932・検査数字）の関数を、種類の名前で呼べる。
import { invalid, rangeError } from '../bizcore/index.js';
import { Wareki } from '../dates/index.js';
import { DateText } from '../dates_text/index.js';
import { Nayose } from '../nayose/index.js';
import { CheckDigits, PhoneNumbers } from '../number/index.js';
import { Cp932, Kana } from '../text/index.js';
import {
  MAX_COLS, MAX_LEN, asciiLower, at, cell, checkTable, codeOf, foldWidth, isBlank, isCatch, isDig, lib, needCol, optInt, parseBool,
  parseOpts, strip, surrogateFree, textLength, width,
} from './core.js';
import type { Caught } from './core.js';
import { MigrateValue } from './value.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

type Param = string | number;

/** 引数の仕様: int（下・上・既定）・str（既定・空を許すか）・enum（候補・既定） */
type Spec =
  | { t: 'int'; lo: number; hi: number; d: number | null }
  | { t: 'str'; d: string | null; empty: boolean }
  | { t: 'enum'; c: readonly string[]; d: string | null };

const I = (lo: number, hi: number, d: number | null = null): Spec => ({ t: 'int', lo, hi, d });
/** 文字列（空を許す） */
const S = (d: string | null = null): Spec => ({ t: 'str', d, empty: true });
/** 文字列（空は不可） */
const SN = (d: string | null = null): Spec => ({ t: 'str', d, empty: false });
const E = (c: readonly string[], d: string | null = null): Spec => ({ t: 'enum', c, d });

interface Kind {
  spec: Spec[];
  /** 読み取りの種類か（空のゆれなら空にする） */
  read: boolean;
  fn: ((t: string, ...p: any[]) => string) | null; // eslint-disable-line @typescript-eslint/no-explicit-any
}

const parseDateIso = (t: string): string => DateText.parseDate(strip(t));

const WSTYLES = ['KANJI', 'KANJI_NUM', 'ALPHA', 'ALPHA_PAD'] as const;

const KINDS: Record<string, Kind> = {
  copy: { spec: [], read: false, fn: (t) => t },
  trim: { spec: [], read: false, fn: (t) => strip(t) },
  const: { spec: [S()], read: false, fn: (_t, v: string) => v },
  default: { spec: [S()], read: false, fn: (t, v: string) => (isBlank(t) ? v : t) },
  blank: { spec: [], read: false, fn: (t) => (isBlank(t) ? '' : t) },
  upper: { spec: [], read: false, fn: (t) => Array.from(t, (c) => (c >= 'a' && c <= 'z' ? String.fromCharCode(c.charCodeAt(0) - 32) : c)).join('') },
  lower: { spec: [], read: false, fn: (t) => asciiLower(t) },
  substr: { spec: [I(1, MAX_LEN), I(0, MAX_LEN)], read: false, fn: (t, a: number, n: number) => MigrateValue.substr(t, a, n) },
  split: { spec: [SN(), I(1, MAX_LEN)], read: false, fn: (t, d: string, i: number) => MigrateValue.splitPart(t, d, i) },
  pad: {
    spec: [I(0, MAX_LEN), S('0'), E(['L', 'R'], 'L')],
    read: false,
    fn: (t, w: number, fch: string, side: string) => MigrateValue.pad(t, w, fch, side === 'L' ? 0 : 1),
  },
  replace: { spec: [SN(), S()], read: false, fn: (t, a: string, b: string) => t.replaceAll(a, b) },
  digits: { spec: [], read: false, fn: (t) => Array.from(foldWidth(t)).filter((c) => c >= '0' && c <= '9').join('') },
  fit: {
    spec: [I(1, MAX_LEN), E(['chars', 'cp932', 'utf8'], 'chars'), E(['cut', 'error'], 'cut')],
    read: false,
    fn: (t, mx: number, unit: string, mode: string) => MigrateValue.fitText(t, mx, ['chars', 'cp932', 'utf8'].indexOf(unit), ['cut', 'error'].indexOf(mode)),
  },
  bool: {
    spec: [S('true'), S('false')],
    read: true,
    fn: (t, yes: string, no: string) => (parseBool(t) ? yes : no),
  },
  number: { spec: [I(0, 2, 0)], read: true, fn: (t, mode: number) => MigrateValue.parseNumber(t, mode) },
  scale: { spec: [I(0, 18), I(0, 3, 1)], read: true, fn: (t, s: number, m: number) => MigrateValue.setScale(t, s, m) },
  decimal: {
    spec: [I(1, 38), I(0, 38), I(0, 3, 1)],
    read: true,
    fn: (t, p: number, s: number, m: number) => MigrateValue.fitDecimal(t, p, s, m),
  },
  int: {
    spec: [E(['8', '16', '32', '64'], '64'), E(['0', '1'], '1')],
    read: true,
    fn: (t, b: string, sg: string) => MigrateValue.fitInt(t, Number(b), sg === '1'),
  },
  date: { spec: [], read: true, fn: (t) => parseDateIso(t) },
  wareki: { spec: [], read: true, fn: (t) => lib(() => Wareki.parse(strip(t))) },
  date_format: { spec: [SN()], read: true, fn: (t, p: string) => DateText.formatDate(parseDateIso(t), p) },
  year_month: { spec: [], read: true, fn: (t) => DateText.parseYearMonth(strip(t)) },
  wareki_format: {
    spec: [I(0, 3, 0)],
    read: true,
    fn: (t, style: number) => {
      const d = parseDateIso(t);
      return lib(() => Wareki.format(d, WSTYLES[style]!));
    },
  },
  hankaku: { spec: [I(0, 15, 15)], read: false, fn: (t, f: number) => lib(() => Kana.toHankaku(t, f)) },
  zenkaku: { spec: [I(0, 15, 15)], read: false, fn: (t, f: number) => lib(() => Kana.toZenkaku(t, f)) },
  hira2kata: { spec: [], read: false, fn: (t) => lib(() => Kana.hiraganaToKatakana(t)) },
  kata2hira: { spec: [], read: false, fn: (t) => lib(() => Kana.katakanaToHiragana(t)) },
  nayose_text: { spec: [I(0, 255, 63)], read: false, fn: (t, f: number) => lib(() => Nayose.normalizeText(t, f)) },
  nayose_company: { spec: [I(0, 255, 63), I(0, 2, 0)], read: false, fn: (t, f: number, c: number) => lib(() => Nayose.normalizeCompany(t, f, c)) },
  nayose_person: { spec: [I(0, 255, 63)], read: false, fn: (t, f: number) => lib(() => Nayose.normalizePerson(t, f)) },
  nayose_kana: { spec: [I(0, 255, 63)], read: false, fn: (t, f: number) => lib(() => Nayose.normalizeKana(t, f)) },
  nayose_address: { spec: [I(0, 255, 63)], read: false, fn: (t, f: number) => lib(() => Nayose.normalizeAddress(t, f)) },
  kanji: { spec: [], read: false, fn: (t) => lib(() => Nayose.standardKanji(t)) },
  phone: { spec: [], read: true, fn: (t) => lib(() => PhoneNumbers.formatPhone(strip(t))) },
  postal: { spec: [], read: true, fn: (t) => lib(() => PhoneNumbers.formatPostalCode(strip(t))) },
  cp932_safe: { spec: [], read: false, fn: (t) => lib(() => Cp932.toCp932Safe(t)) },
  code_normalize: { spec: [], read: false, fn: (t) => lib(() => CheckDigits.normalize(t)) },
  concat: { spec: [S('')], read: false, fn: null }, // 複数の元の列をつなぐ（apply だけ）
};

const has = (k: string): boolean => Object.prototype.hasOwnProperty.call(KINDS, k);

/** 引数の並びを検査して、既定値を補った型つきの並びにする。誤りは !INVALID */
export function normParams(kind: string, params: readonly string[]): Param[] {
  if (!has(kind)) throw invalid(null, '変換の引数が不正です', ec.BAD_PARAM);
  const spec = KINDS[kind]!.spec;
  if (params.length > spec.length) throw invalid(null, '変換の引数が不正です', ec.BAD_PARAM);
  const out: Param[] = [];
  spec.forEach((sp, i) => {
    if (i < params.length) {
      const p = params[i]!;
      if (sp.t === 'int') {
        if (!isDig(p) || p.length > 9 || !(sp.lo <= Number(p) && Number(p) <= sp.hi)) throw invalid(null, '変換の引数が不正です', ec.BAD_PARAM);
        out.push(Number(p));
      } else if (sp.t === 'enum') {
        if (!sp.c.includes(p)) throw invalid(null, '変換の引数が不正です', ec.BAD_PARAM);
        out.push(p);
      } else {
        if (p === '' && !sp.empty) throw invalid(null, '変換の引数が不正です', ec.BAD_PARAM);
        out.push(p);
      }
    } else {
      const d = sp.d;
      if (d === null) throw invalid(null, '変換の引数が不正です', ec.BAD_PARAM);
      out.push(d);
    }
  });
  if (kind === 'decimal' && (out[1] as number) > (out[0] as number)) throw invalid(null, '変換の引数が不正です', ec.BAD_PARAM);
  return out;
}

export function convertValue(text: string, kind: string, params: readonly string[]): string {
  const p = normParams(kind, params);
  const k = KINDS[kind]!;
  if (k.fn === null) throw invalid(null, 'concat は表の変換だけで使えます', ec.CONCAT_NEEDS_TABLE);
  if (k.read && isBlank(text)) return '';
  surrogateFree(text);
  return k.fn(text, ...p);
}

export type Rule = [name: string, srcs: number[], kind: string, params: Param[]];

// ---- 定義の表 `新しい列の名前|元の列|種類|引数…`
export function prepDefs(defs: readonly (readonly string[])[], ncols: number): Rule[] {
  if (defs.length > MAX_COLS) throw rangeError('定義の行が多すぎます', ec.TOO_MANY_RULES);
  if (defs.length === 0) throw invalid('defs:0', '定義の表が空です', ec.EMPTY_DEFS);
  const rules: Rule[] = [];
  defs.forEach((r, idx) => {
    const w = 'defs:' + (idx + 1);
    if (r.length < 3) throw invalid(w, '定義の行の形が不正です', ec.BAD_DEF_ROW);
    const [name, src, kind] = [r[0]!, r[1]!, r[2]!];
    if (!has(kind)) throw invalid(w, '定義の行の形が不正です', ec.BAD_DEF_ROW);
    const srcs: number[] = [];
    if (src === '0') {
      if (kind !== 'const') throw invalid(w, '定義の行の形が不正です', ec.BAD_DEF_ROW);
    } else {
      const parts = src.split('+');
      if (parts.length > 1 && kind !== 'concat') throw invalid(w, '定義の行の形が不正です', ec.BAD_DEF_ROW);
      for (const p of parts) {
        if (!isDig(p) || p.length > 4 || p[0] === '0' || Number(p) > MAX_COLS) throw invalid(w, '定義の元の列が不正です', ec.BAD_DEF_SOURCE);
        if (ncols && Number(p) > ncols) throw invalid(w, '定義の元の列が不正です', ec.BAD_DEF_SOURCE);
        srcs.push(Number(p));
      }
      if (parts.length > MAX_LEN) throw invalid(w, '定義の元の列が不正です', ec.BAD_DEF_SOURCE);
    }
    let params: Param[];
    try {
      params = normParams(kind, r.slice(3));
    } catch (e) {
      /* node:coverage ignore next 4 */
      if (isCatch(e)) throw invalid(w, '不正な値です', e.errorCode);
      throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
    }
    rules.push([name, srcs, kind, params]);
  });
  return rules;
}

function applyRule(row: readonly string[], rule: Rule): string {
  const [, srcs, kind, params] = rule;
  if (kind === 'concat') {
    for (const c of srcs) surrogateFree(cell(row, c));
    return srcs.map((c) => cell(row, c)).join(params[0] as string);
  }
  const text = srcs.length > 0 ? cell(row, srcs[0]!) : '';
  const k = KINDS[kind]!;
  if (k.read && isBlank(text)) return '';
  surrogateFree(text);
  return k.fn!(text, ...params);
}

function convertTable(table: readonly (readonly string[])[], rules: readonly Rule[], header: number, onError: number, errs: string[][] | null): string[][] {
  checkTable(table);
  const out: string[][] = [];
  if (header && table.length > 0) out.push(rules.map((r) => r[0]));
  table.forEach((row, idx) => {
    const ri = idx + 1;
    if (header && ri === 1) return;
    const nw: string[] = [];
    rules.forEach((rule, kk) => {
      const k = kk + 1;
      try {
        nw.push(applyRule(row, rule));
      } catch (e) {
        /* node:coverage ignore next 2 */
        if (!isCatch(e)) throw e;
        if (errs !== null) {
          const src = rule[1].length > 0 ? cell(row, rule[1][0]!) : '';
          errs.push([String(ri), String(k), rule[0], codeOf(e as Caught), src]);
        }
        if (errs === null && onError === 0) throw at(e as Caught, `${ri}:${k}`);
        if (onError === 2 && rule[1].length > 0) nw.push(cell(row, rule[1][0]!));
        else nw.push('');
      }
    });
    out.push(nw);
  });
  return out;
}

function convOpts(options: string): [number, number] {
  const o = parseOpts(options, ['header', 'on_error']);
  return [optInt(o, 'header', 0, 1, 0), optInt(o, 'on_error', 0, 2, 0)];
}

// ---- 桁あふれ・文字数あふれの検出
const LIMIT_KINDS: Record<string, number> = { chars: 1, cp932: 1, utf8: 1, decimal: 2, int: 2 };

function prepLimits(limits: readonly (readonly string[])[]): Array<[number, string, number[]]> {
  if (limits.length > MAX_COLS) throw rangeError('定義の行が多すぎます', ec.TOO_MANY_RULES);
  const out: Array<[number, string, number[]]> = [];
  limits.forEach((r, idx) => {
    const w = 'limits:' + (idx + 1);
    if (r.length < 3 || !isDig(r[0]!) || r[0]!.length > 4 || r[0]![0] === '0' || Number(r[0]) > MAX_COLS) throw invalid(w, '桁あふれの定義の行が不正です', ec.BAD_LIMIT_ROW);
    const k = r[1]!;
    if (!Object.prototype.hasOwnProperty.call(LIMIT_KINDS, k) || r.length !== 2 + LIMIT_KINDS[k]! || !r.slice(2).every((x) => isDig(x) && x.length <= 9)) throw invalid(w, '桁あふれの定義の行が不正です', ec.BAD_LIMIT_ROW);
    const a = r.slice(2).map((x) => Number(x));
    if ((k === 'chars' || k === 'cp932' || k === 'utf8') && !(a[0]! >= 1 && a[0]! <= MAX_LEN)) throw invalid(w, '桁あふれの定義の行が不正です', ec.BAD_LIMIT_ROW);
    if (k === 'decimal' && !(a[0]! >= 1 && a[0]! <= 38 && a[1]! >= 0 && a[1]! <= a[0]!)) throw invalid(w, '桁あふれの定義の行が不正です', ec.BAD_LIMIT_ROW);
    if (k === 'int' && !([8, 16, 32, 64].includes(a[0]!) && (a[1] === 0 || a[1] === 1))) throw invalid(w, '桁あふれの定義の行が不正です', ec.BAD_LIMIT_ROW);
    out.push([Number(r[0]), k, a]);
  });
  return out;
}

/** 変換の種類・定義の表による値・列・表の一括変換（関数 id `migrate.convert.*`） */
export class MigrateConvert {
  /** 値を 1 つ、名前で選んだ変換にかける */
  static value(text: string, kind: string, params: readonly string[]): string {
    try {
      return convertValue(text, kind, params);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CONVERT_VALUE, [text, kind, params]);
    }
  }

  /** 変換の種類の一覧 */
  static kinds(): string[] {
    return Object.keys(KINDS).sort();
  }

  /** 表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する */
  static apply(table: readonly (readonly string[])[], defs: readonly (readonly string[])[], options: string): string[][] {
    try {
      const [header, onError] = convOpts(options);
      const rules = prepDefs(defs, width(table));
      return convertTable(table, rules, header, onError, null);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CONVERT_APPLY, [table, defs, options]);
    }
  }

  /** 変換の定義の誤りを調べる */
  static checkDefs(defs: readonly (readonly string[])[], ncols: number): number {
    try {
      if (ncols < 0) throw invalid(null, '引数の指定が不正です', ec.BAD_ARGUMENT);
      return prepDefs(defs, ncols).length;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CONVERT_CHECK_DEFS, [defs, ncols]);
    }
  }

  /** 変換で誤りになったセルの一覧（移行の報告書の材料） */
  static errors(table: readonly (readonly string[])[], defs: readonly (readonly string[])[], options: string): string[][] {
    try {
      const [header] = convOpts(options);
      const rules = prepDefs(defs, width(table));
      const errs: string[][] = [];
      convertTable(table, rules, header, 1, errs);
      return errs;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CONVERT_ERRORS, [table, defs, options]);
    }
  }

  /** 表の 1 列だけを変換する */
  static applyColumn(table: readonly (readonly string[])[], col: number, kind: string, params: readonly string[], options: string): string[][] {
    try {
      const [header, onError] = convOpts(options);
      needCol(col);
      normParams(kind, params);
      if (KINDS[kind]!.fn === null) throw invalid(null, 'concat は表の変換だけで使えます', ec.CONCAT_NEEDS_TABLE);
      checkTable(table);
      const out: string[][] = [];
      table.forEach((row0, idx) => {
        const ri = idx + 1;
        const row = [...row0];
        if (!(header && ri === 1)) {
          const text = cell(row, col);
          let v: string;
          try {
            v = convertValue(text, kind, params);
          } catch (e) {
            /* node:coverage ignore next 2 */
            if (!isCatch(e)) throw e;
            if (onError === 0) throw at(e as Caught, `${ri}:${col}`);
            v = onError === 2 ? text : '';
          }
          while (row.length < col) row.push('');
          row[col - 1] = v;
        }
        out.push(row);
      });
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CONVERT_APPLY_COLUMN, [table, col, kind, params, options]);
    }
  }

  /** 桁あふれ・文字数あふれのセルを探す */
  static findOverflow(table: readonly (readonly string[])[], limits: readonly (readonly string[])[], options: string): string[][] {
    try {
      const o = parseOpts(options, ['header']);
      const header = optInt(o, 'header', 0, 1, 0);
      const lim = prepLimits(limits);
      checkTable(table);
      const out: string[][] = [];
      table.forEach((row, idx) => {
        const ri = idx + 1;
        if (header && ri === 1) return;
        for (const [col, k, a] of lim) {
          const t = cell(row, col);
          if (isBlank(t) && (k === 'decimal' || k === 'int')) continue;
          if (t === '' && (k === 'chars' || k === 'cp932' || k === 'utf8')) continue;
          if (k === 'chars' || k === 'cp932' || k === 'utf8') {
            const unit = ['chars', 'cp932', 'utf8'].indexOf(k);
            let n: number;
            try {
              n = textLength(t, unit);
            } catch (e) {
              /* node:coverage ignore next 2 */
              if (!isCatch(e)) throw e;
              out.push([String(ri), String(col), k, '-', String(a[0])]);
              continue;
            }
            if (n > a[0]!) out.push([String(ri), String(col), k, String(n), String(a[0])]);
          } else if (k === 'decimal') {
            try {
              MigrateValue.fitDecimal(t, a[0]!, a[1]!, 0); // 小数点以下は切り捨てて入るか（整数部の桁あふれ・読めない値を見る）
            } catch (e) {
              /* node:coverage ignore next 2 */
              if (!isCatch(e)) throw e;
              out.push([String(ri), String(col), k, t, `${a[0]},${a[1]}`]);
            }
          } else {
            try {
              MigrateValue.fitInt(t, a[0]!, a[1] === 1);
            } catch (e) {
              /* node:coverage ignore next 2 */
              if (!isCatch(e)) throw e;
              out.push([String(ri), String(col), k, t, (a[1] ? 's' : 'u') + String(a[0])]);
            }
          }
        }
      });
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CONVERT_FIND_OVERFLOW, [table, limits, options]);
    }
  }
}
