// 値 1 つの形の検査: 整数・小数・日付・時刻・年月・郵便番号・メール・文字の種類・マスク・数の比較（仕様は 説明書_入力の検査モジュール.md）。
import { invalid } from '../bizcore/index.js';
import { dim } from '../dates_calc/core.js';
import { DateText } from '../dates_text/index.js';
import { decCmp, isCatch, isDig, readNumber } from '../migrate/core.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** [年, 月, 日]。形か日付が不正なら null */
export function dateParts(t: string, sep: string): [number, number, number] | null {
  let y: string;
  let m: string;
  let d: string;
  if (sep) {
    if (t.length !== 10 || t[4] !== sep || t[7] !== sep) return null;
    y = t.slice(0, 4);
    m = t.slice(5, 7);
    d = t.slice(8);
  } else {
    if (t.length !== 8) return null;
    y = t.slice(0, 4);
    m = t.slice(4, 6);
    d = t.slice(6);
  }
  if (!(isDig(y) && isDig(m) && isDig(d))) return null;
  const yy = Number(y);
  const mm = Number(m);
  const dd = Number(d);
  if (yy < 1 || mm < 1 || mm > 12 || dd < 1 || dd > dim(yy, mm)) return null;
  return [yy, mm, dd];
}

const ATEXT = new Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+/=?^_`{|}~.-");
const ALNUM = new Set('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789');

const CLASSES: ReadonlyArray<readonly [number, (o: number) => boolean]> = [
  [1, (o) => o >= 0x30 && o <= 0x39],
  [2, (o) => o >= 0x41 && o <= 0x5a],
  [4, (o) => o >= 0x61 && o <= 0x7a],
  [8, (o) => o >= 0x21 && o <= 0x7e && !(o >= 0x30 && o <= 0x39 || o >= 0x41 && o <= 0x5a || o >= 0x61 && o <= 0x7a)],
  [16, (o) => o === 0x20],
  [32, (o) => (o >= 0x30a1 && o <= 0x30f6) || o === 0x30fb || o === 0x30fc],
  [64, (o) => (o >= 0x3041 && o <= 0x3096) || o === 0x30fc],
  [128, (o) => o >= 0xff61 && o <= 0xff9f],
  [256, (o) => o === 0x3000],
  [512, (o) => (o >= 0xff10 && o <= 0xff19) || (o >= 0xff21 && o <= 0xff3a) || (o >= 0xff41 && o <= 0xff5a)],
  [1024, (o) => (o >= 0x4e00 && o <= 0x9fff) || (o >= 0x3400 && o <= 0x4dbf) || o === 0x3005 || o === 0x3006],
];

/** マスク → [[種類 'lit' か 'cls', 文字]]。末尾の `\` は !INVALID */
export function maskParse(mask: string): Array<['lit' | 'cls', string]> {
  const out: Array<['lit' | 'cls', string]> = [];
  const cs = Array.from(mask);
  let i = 0;
  while (i < cs.length) {
    const c = cs[i]!;
    if (c === '\\') {
      if (i + 1 >= cs.length) throw invalid(null, 'マスクの指定が不正です', ec.BAD_MASK);
      out.push(['lit', cs[i + 1]!]);
      i += 2;
    } else {
      out.push(['9AaZN*K'.includes(c) ? 'cls' : 'lit', c]);
      i += 1;
    }
  }
  return out;
}

function maskOk(kind: 'lit' | 'cls', ch: string, c: string): boolean {
  const o = c.codePointAt(0)!;
  if (kind === 'lit') return c === ch;
  switch (ch) {
    case '9': return o >= 0x30 && o <= 0x39;
    case 'A': return o >= 0x41 && o <= 0x5a;
    case 'a': return o >= 0x61 && o <= 0x7a;
    case 'Z': return (o >= 0x41 && o <= 0x5a) || (o >= 0x61 && o <= 0x7a);
    case 'N': return (o >= 0x30 && o <= 0x39) || (o >= 0x41 && o <= 0x5a) || (o >= 0x61 && o <= 0x7a);
    case '*': return true;
    default: return (o >= 0x30a1 && o <= 0x30f6) || o === 0x30fb || o === 0x30fc; // K
  }
}

/** 日付の読み取り（和暦・漢数字なども）で読めるか */
function dateOk(t: string): boolean {
  try {
    DateText.parseDate(t);
  } catch (e) {
    /* node:coverage ignore next 4 */
    if (isCatch(e)) return false;
    throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
  }
  return true;
}

const signed = (t: string): string => (t.startsWith('+') || t.startsWith('-') ? t.slice(1) : t);

/** 値 1 つの形の検査（関数 id `validate.value.*`） */
export class ValueCheck {
  /** 整数の形か調べる */
  static isInteger(t: string): boolean {
    const body = signed(t);
    return isDig(body) && body.length <= 38;
  }

  /** DECIMAL(全体の桁数, 小数点以下)に収まる小数の形か調べる */
  static isDecimal(t: string, prec: number, scale: number): boolean {
    try {
      if (prec < 1 || prec > 38 || scale < 0 || scale > prec) throw invalid(null, 'DECIMAL の桁数の指定が不正です', ec.BAD_DECIMAL_SPEC);
      const body = signed(t);
      const i = body.indexOf('.');
      const ip0 = i < 0 ? body : body.slice(0, i);
      const dot = i >= 0;
      const fp = i < 0 ? '' : body.slice(i + 1);
      if (!isDig(ip0) || (dot && !isDig(fp))) return false;
      const ip = ip0.replace(/^0+/, '');
      return fp.length <= scale && ip.length <= prec - scale;
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_IS_DECIMAL, [t, prec, scale]);
    }
  }

  /** 日付の形か調べる */
  static isDate(t: string, mode: number): boolean {
    try {
      if (mode !== 0 && mode !== 1 && mode !== 2) throw invalid(null, '区分の番号が表にありません', com.BAD_ENUM);
      if (mode === 2) return dateOk(t);
      if (dateParts(t, '-')) return true;
      return mode === 1 && (dateParts(t, '/') !== null || dateParts(t, '') !== null);
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_IS_DATE, [t, mode]);
    }
  }

  /** 時刻の形か調べる */
  static isTime(t: string, mode: number): boolean {
    try {
      if (mode !== 0 && mode !== 1 && mode !== 2) throw invalid(null, '区分の番号が表にありません', com.BAD_ENUM);
      const n = mode === 2 ? 8 : 5;
      if (t.length !== n || t[2] !== ':' || (mode === 2 && t[5] !== ':')) return false;
      const hh = t.slice(0, 2);
      const mm = t.slice(3, 5);
      const ss = mode === 2 ? t.slice(6) : '00';
      if (!(isDig(hh) && isDig(mm) && isDig(ss))) return false;
      const h = Number(hh);
      const m = Number(mm);
      const s = Number(ss);
      if (mode === 1 && h === 24) return m === 0;
      return h <= 23 && m <= 59 && s <= 59;
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_IS_TIME, [t, mode]);
    }
  }

  /** 年月（YYYY-MM）の形か調べる */
  static isYearMonth(t: string): boolean {
    if (t.length !== 7 || t[4] !== '-' || !isDig(t.slice(0, 4)) || !isDig(t.slice(5))) return false;
    return Number(t.slice(0, 4)) >= 1 && Number(t.slice(5)) >= 1 && Number(t.slice(5)) <= 12;
  }

  /** 郵便番号の形か調べる（存在は調べない） */
  static isPostal(t: string, mode: number): boolean {
    try {
      if (mode !== 0 && mode !== 1) throw invalid(null, '区分の番号が表にありません', com.BAD_ENUM);
      if (t.length === 8 && t[3] === '-') return isDig(t.slice(0, 3)) && isDig(t.slice(4));
      return mode === 1 && t.length === 7 && isDig(t);
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_IS_POSTAL, [t, mode]);
    }
  }

  /** メールアドレスの形か調べる */
  static isEmail(t: string, mode: number): boolean {
    try {
      if (mode !== 0 && mode !== 1) throw invalid(null, '区分の番号が表にありません', com.BAD_ENUM);
      if (Array.from(t).length > 254 || t.split('@').length - 1 !== 1) return false;
      const [local, domain] = t.split('@') as [string, string];
      const ll = Array.from(local).length;
      if (!(ll >= 1 && ll <= 64) || Array.from(local).some((c) => !ATEXT.has(c))) return false;
      if (mode === 0 && (local[0] === '.' || local[local.length - 1] === '.' || local.includes('..'))) return false;
      const labels = domain.split('.');
      if (labels.length < 2) return false;
      for (const lb of labels) {
        const n = Array.from(lb).length;
        if (!(n >= 1 && n <= 63) || lb[0] === '-' || lb[lb.length - 1] === '-' || Array.from(lb).some((c) => !ALNUM.has(c) && c !== '-')) return false;
      }
      return !isDig(labels[labels.length - 1]!);
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_IS_EMAIL, [t, mode]);
    }
  }

  /** 使える文字の種類だけでできているか調べる */
  static isCharset(t: string, classes: number): boolean {
    try {
      if (classes < 1 || classes > 2047) throw invalid(null, '文字の種類の指定が不正です', ec.BAD_CHARSET_CLASSES);
      const fs = CLASSES.filter(([bit]) => classes & bit).map(([, f]) => f);
      return Array.from(t).every((c) => fs.some((f) => f(c.codePointAt(0)!)));
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_IS_CHARSET, [t, classes]);
    }
  }

  /** 型（マスク）に合うか調べる（999-9999 など） */
  static matchesMask(t: string, mask: string): boolean {
    try {
      const m = maskParse(mask);
      if (m.length === 0) throw invalid(null, 'マスクの指定が不正です', ec.BAD_MASK);
      const cs = Array.from(t);
      if (cs.length !== m.length) return false;
      return m.every(([k, ch], i) => maskOk(k, ch, cs[i]!));
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_MATCHES_MASK, [t, mask]);
    }
  }

  /** 2 つの数を比べる（-1・0・1） */
  static compareDecimal(a: string, b: string): number {
    try {
      return decCmp(readNumber(a, 0), readNumber(b, 0));
    } catch (err) {
      throw lookAt(err, ec.LOOK_VALUE_COMPARE_DECIMAL, [a, b]);
    }
  }
}
