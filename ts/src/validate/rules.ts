// 検査の種類（規則）の一覧と、理由の番号・日本語、値 1 つの検査（仕様は 説明書_入力の検査モジュール.md）。
import { invalid, rangeError } from '../bizcore/index.js';
import { DateText } from '../dates_text/index.js';
import { MAX_COLS, MAX_LEN, decCmp, isCatch, isDig, parseBool, readNumber, strip, textLength } from '../migrate/core.js';
import { CheckDigits, PhoneNumbers } from '../number/index.js';
import { ValueCheck, dateParts, maskParse } from './value.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

// ---------------------------------------------------------------- 理由の番号
export const REASONS: ReadonlyMap<number, string> = new Map([
  [101, '必須項目が空です'],
  [111, '整数ではありません'],
  [112, '小数の形（桁数・小数点以下の桁数）が違います'],
  [113, '日付として読めません'],
  [114, '時刻として読めません'],
  [115, '年月として読めません'],
  [116, '真偽の値として読めません'],
  [117, '郵便番号の形ではありません'],
  [118, '電話番号として読めません'],
  [119, 'メールアドレスの形ではありません'],
  [120, '使えない文字が含まれています'],
  [121, 'CP932 で表せない文字が含まれています'],
  [131, '個人番号として正しくありません'],
  [132, '法人番号として正しくありません'],
  [133, '適格請求書発行事業者の登録番号として正しくありません'],
  [134, 'GTIN（JAN）として正しくありません'],
  [135, '検査数字（Luhn）が合いません'],
  [141, '長すぎます'],
  [142, '短すぎます'],
  [143, '長さが決まりと違います'],
  [151, '最小値より小さいです'],
  [152, '最大値より大きいです'],
  [153, '日付が早すぎます'],
  [154, '日付が遅すぎます'],
  [161, '形式（マスク）に合いません'],
  [162, '先頭が決まりと違います'],
  [163, '末尾が決まりと違います'],
  [171, '選べる値にありません'],
  [172, '使えない値です'],
  [181, '前の列が後の列より大きいです'],
  [182, '前の列が後の列以上です'],
  [183, '2 つの列が同じではありません'],
  [184, '2 つの列が同じです'],
  [185, '値を比べられません'],
  [186, '合計が各列の和と合いません'],
  [187, '合計が積と合いません'],
  [188, '条件の列が決まった値のとき、必須の列が空です'],
  [189, 'どの列も空です（どれか 1 つは必要）'],
  [191, '参照先にありません'],
  [201, '合計が明細の和と合いません'],
  [202, '明細に対応する合計がありません'],
  [203, '金額として読めません'],
]);

export const reasonText = (code: number): string => REASONS.get(code)!;

function lenOf(v: string, unit: number): number | null {
  try {
    return textLength(v, unit);
  } catch (e) {
    /* node:coverage ignore next 4 */
    if (isCatch(e)) return null;
    throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
  }
}

/** 日付の読み取りで読めた日付（ISO）。読めなければ null */
export function dateIso(v: string): string | null {
  try {
    return DateText.parseDate(strip(v));
  } catch (e) {
    /* node:coverage ignore next 4 */
    if (isCatch(e)) return null;
    throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
  }
}

function boolOk(v: string): boolean {
  try {
    return parseBool(v) !== null;
  } catch (e) {
    /* node:coverage ignore next 4 */
    if (isCatch(e)) return false;
    throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
  }
}

function numCmp(v: string, bound: readonly [bigint, number]): number | null {
  try {
    return decCmp(readNumber(v, 0), bound);
  } catch (e) {
    /* node:coverage ignore next 4 */
    if (isCatch(e)) return null;
    throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
  }
}

type Sp =
  | { t: 'int'; lo: number; hi: number; d: number | null }
  | { t: 'str'; d: string | null; empty: boolean }
  | 'dec' | 'date' | 'mask' | 'list';

const I = (lo: number, hi: number, d: number | null = null): Sp => ({ t: 'int', lo, hi, d });
const SN = (): Sp => ({ t: 'str', d: null, empty: false });

type Param = number | string | [bigint, number];

interface Rule {
  spec: Sp[];
  code: number;
  fn: ((v: string, ...p: any[]) => boolean) | null; // eslint-disable-line @typescript-eslint/no-explicit-any
}

// 種類 -> (引数の仕様, 理由の番号, 検査 f(値, 引数…) -> 真なら合格)。in / notin は引数が 1 個以上の可変長
export const RULES: Record<string, Rule> = {
  required: { spec: [], code: 101, fn: null },
  int: { spec: [], code: 111, fn: (v) => ValueCheck.isInteger(v) },
  decimal: { spec: [I(1, 38), I(0, 38)], code: 112, fn: (v, p: number, s: number) => ValueCheck.isDecimal(v, p, s) },
  date: { spec: [I(0, 2, 0)], code: 113, fn: (v, m: number) => ValueCheck.isDate(v, m) },
  time: { spec: [I(0, 2, 0)], code: 114, fn: (v, m: number) => ValueCheck.isTime(v, m) },
  yearmonth: { spec: [], code: 115, fn: (v) => ValueCheck.isYearMonth(v) },
  bool: { spec: [], code: 116, fn: boolOk },
  postal: { spec: [I(0, 1, 0)], code: 117, fn: (v, m: number) => ValueCheck.isPostal(v, m) },
  phone: { spec: [], code: 118, fn: (v) => PhoneNumbers.isValidPhone(v) },
  email: { spec: [I(0, 1, 0)], code: 119, fn: (v, m: number) => ValueCheck.isEmail(v, m) },
  charset: { spec: [I(1, 2047)], code: 120, fn: (v, c: number) => ValueCheck.isCharset(v, c) },
  cp932: { spec: [], code: 121, fn: (v) => lenOf(v, 1) !== null },
  mynumber: { spec: [], code: 131, fn: (v) => CheckDigits.isValidMyNumber(v) },
  corpno: { spec: [], code: 132, fn: (v) => CheckDigits.isValidCorporateNumber(v) },
  invoice: { spec: [], code: 133, fn: (v) => CheckDigits.isValidInvoiceNumber(v) },
  gtin: { spec: [], code: 134, fn: (v) => CheckDigits.isValidGtin(v) },
  luhn: { spec: [], code: 135, fn: (v) => CheckDigits.isValidLuhn(v) },
  maxlen: { spec: [I(0, MAX_LEN), I(0, 2, 0)], code: 141, fn: (v, n: number, u: number) => { const l = lenOf(v, u); return l !== null && l <= n; } },
  minlen: { spec: [I(0, MAX_LEN), I(0, 2, 0)], code: 142, fn: (v, n: number, u: number) => { const l = lenOf(v, u); return l !== null && l >= n; } },
  len: { spec: [I(0, MAX_LEN), I(0, 2, 0)], code: 143, fn: (v, n: number, u: number) => lenOf(v, u) === n },
  min: { spec: ['dec'], code: 151, fn: (v, b: [bigint, number]) => { const c = numCmp(v, b); return c === 0 || c === 1; } },
  max: { spec: ['dec'], code: 152, fn: (v, b: [bigint, number]) => { const c = numCmp(v, b); return c === -1 || c === 0; } },
  datemin: { spec: ['date'], code: 153, fn: (v, b: string) => { const d = dateIso(v); return d !== null && d >= b; } },
  datemax: { spec: ['date'], code: 154, fn: (v, b: string) => { const d = dateIso(v); return d !== null && d <= b; } },
  mask: { spec: ['mask'], code: 161, fn: (v, m: string) => ValueCheck.matchesMask(v, m) },
  prefix: { spec: [SN()], code: 162, fn: (v, p: string) => v.startsWith(p) },
  suffix: { spec: [SN()], code: 163, fn: (v, p: string) => v.endsWith(p) },
  in: { spec: ['list'], code: 171, fn: (v, ...xs: string[]) => xs.includes(v) },
  notin: { spec: ['list'], code: 172, fn: (v, ...xs: string[]) => !xs.includes(v) },
};

const hasRule = (k: string): boolean => Object.prototype.hasOwnProperty.call(RULES, k);

export function normRuleParams(kind: string, params: readonly string[]): Param[] {
  if (!hasRule(kind)) throw invalid(null, '検査の種類がありません', ec.UNKNOWN_RULE);
  const spec = RULES[kind]!.spec;
  if (spec.length === 1 && spec[0] === 'list') {
    if (params.length === 0) throw invalid(null, '検査の引数が不正です', ec.BAD_RULE_PARAM);
    return [...params];
  }
  if (params.length > spec.length) throw invalid(null, '検査の引数が不正です', ec.BAD_RULE_PARAM);
  const out: Param[] = [];
  spec.forEach((sp, i) => {
    if (i >= params.length) {
      if (typeof sp === 'object' && sp.t === 'int' && sp.d !== null) {
        out.push(sp.d);
        return;
      }
      throw invalid(null, '検査の引数が不正です', ec.BAD_RULE_PARAM);
    }
    const p = params[i]!;
    if (sp === 'dec') {
      out.push(readNumber(p, 0));
    } else if (sp === 'date') {
      if (!dateParts(p, '-')) throw invalid(null, '検査の引数が不正です', ec.BAD_RULE_PARAM);
      out.push(p);
    } else if (sp === 'mask') {
      maskParse(p);
      if (p === '') throw invalid(null, 'マスクの指定が不正です', ec.BAD_MASK);
      out.push(p);
    } else if (typeof sp === 'object' && sp.t === 'int') {
      if (!isDig(p) || p.length > 9 || !(sp.lo <= Number(p) && Number(p) <= sp.hi)) throw invalid(null, '検査の引数が不正です', ec.BAD_RULE_PARAM);
      out.push(Number(p));
    } else {
      const s = sp as { t: 'str'; empty: boolean };
      if (p === '' && !s.empty) throw invalid(null, '検査の引数が不正です', ec.BAD_RULE_PARAM);
      out.push(p);
    }
  });
  if (kind === 'decimal' && (out[1] as number) > (out[0] as number)) throw invalid(null, '検査の引数が不正です', ec.BAD_RULE_PARAM);
  return out;
}

export function runRule(kind: string, v: string, p: readonly Param[]): boolean {
  return RULES[kind]!.fn!(v, ...p);
}

export function prepRules(rules: readonly (readonly string[])[]): Map<number, Array<[string, Param[]]>> {
  if (rules.length > 10000) throw rangeError('規則の行が多すぎます', ec.TOO_MANY_RULES);
  const cols = new Map<number, Array<[string, Param[]]>>();
  rules.forEach((r, idx) => {
    const w = 'rules:' + (idx + 1);
    if (r.length < 2 || !isDig(r[0]!) || r[0]!.length > 4 || r[0]![0] === '0' || Number(r[0]) > MAX_COLS) throw invalid(w, '規則の行の形が不正です', ec.BAD_RULE_ROW);
    let p: Param[];
    try {
      p = normRuleParams(r[1]!, r.slice(2));
    } catch (e) {
      /* node:coverage ignore next 4 */
      if (isCatch(e)) throw invalid(w, '不正な値です', e.kind === 'INVALID' ? e.errorCode : ec.BAD_RULE_ROW);
      throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
    }
    const c = Number(r[0]);
    const l = cols.get(c);
    if (l === undefined) cols.set(c, [[r[1]!, p]]);
    else l.push([r[1]!, p]);
  });
  return cols;
}

/** 検査の種類（規則）による値の検査と、検査の定義の確認（関数 id `validate.rule.*`） */
export class RuleCheck {
  /** 理由の番号と日本語の一覧 */
  static reasons(): string[][] {
    return [...REASONS.keys()].sort((a, b) => a - b).map((k) => [String(k), REASONS.get(k)!]);
  }

  /** 値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号） */
  static checkValue(text: string, kind: string, params: readonly string[]): number {
    try {
      const p = normRuleParams(kind, params);
      if (kind === 'required') return strip(text) === '' ? 101 : 0;
      if (strip(text) === '') return 0;
      let ok: boolean;
      try {
        ok = runRule(kind, text, p);
        /* node:coverage ignore next 6 */
      } catch (e) {
        if (!isCatch(e)) throw e; // 各規則の関数が読み取りの失敗を自分で偽にするので、ここまで例外は来ない
        ok = false;
      }
      return ok ? 0 : RULES[kind]!.code;
    } catch (err) {
      throw lookAt(err, ec.LOOK_RULE_CHECK_VALUE, [text, kind, params]);
    }
  }

  /** 検査の定義の誤りを調べる */
  static checkRules(rules: readonly (readonly string[])[]): number {
    try {
      prepRules(rules);
      return rules.length;
    } catch (err) {
      throw lookAt(err, ec.LOOK_RULE_CHECK_RULES, [rules]);
    }
  }
}
