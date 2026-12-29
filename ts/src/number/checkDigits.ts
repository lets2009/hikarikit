/**
 * 番号の検査用数字（チェックデジット）。
 *
 * `isValid*` は形式の検査だけを行う（実在する番号かどうかは分からない）。
 * 桁数違い・数字以外を含む入力（null・undefined を含む）は false。入力の空白やハイフンは取り除かないので、
 * 必要なら先に {@link normalize} を通す。
 *
 * `*CheckDigit` は検査用数字を除いた部分から検査用数字（0〜9）を計算する。
 * 不正な入力は {@link HikariKitNumberError}。
 */
import { HikariKitNumberError } from './error.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

// ---- 個人番号（マイナンバー） ------------------------------------------

/**
 * 個人番号の検査用数字（番号法施行令 第 8 条）。
 * @param body 先頭 11 桁
 */
export function myNumberCheckDigit(body: string): number {
  try {
    requireDigits(body, 11, '個人番号の先頭 11 桁');
    let sum = 0;
    for (let n = 1; n <= 11; n++) {
      const p = body.charCodeAt(11 - n) - 48;
      const q = n <= 6 ? n + 1 : n - 5;
      sum += p * q;
    }
    const r = sum % 11;
    return r <= 1 ? 0 : 11 - r;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT, [body]);
  }
}

/** 個人番号（12 桁）として正しいか */
export function isValidMyNumber(s: string | null | undefined): boolean {
  return isDigits(s, 12) && myNumberCheckDigit(s.substring(0, 11)) === s.charCodeAt(11) - 48;
}

// ---- 法人番号 -----------------------------------------------------------

/**
 * 法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。法人番号では先頭の 1 桁になる。
 * @param body 基礎番号 12 桁
 */
export function corporateNumberCheckDigit(body: string): number {
  try {
    requireDigits(body, 12, '法人番号の基礎番号 12 桁');
    let sum = 0;
    for (let n = 1; n <= 12; n++) {
      const p = body.charCodeAt(12 - n) - 48;
      sum += p * (n % 2 === 1 ? 1 : 2);
    }
    return 9 - (sum % 9);
  } catch (err) {
    throw lookAt(err, ec.LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT, [body]);
  }
}

/** 法人番号（13 桁）として正しいか */
export function isValidCorporateNumber(s: string | null | undefined): boolean {
  return isDigits(s, 13) && corporateNumberCheckDigit(s.substring(1)) === s.charCodeAt(0) - 48;
}

/** 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ */
export function isValidInvoiceNumber(s: string | null | undefined): boolean {
  return typeof s === 'string' && s.length === 14 && s.charAt(0) === 'T' && isValidCorporateNumber(s.substring(1));
}

// ---- GTIN（JAN など） ----------------------------------------------------

/**
 * GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。
 * @param body 検査用数字を除いた 7・11・12・13 桁
 */
export function gtinCheckDigit(body: string): number {
  try {
    requireDigits(body, -1, 'GTIN');
    const len = body.length;
    if (len !== 7 && len !== 11 && len !== 12 && len !== 13) {
      throw new HikariKitNumberError('GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）', ec.BAD_GTIN_LENGTH);
    }
    let sum = 0;
    for (let n = 1; n <= len; n++) {
      const p = body.charCodeAt(len - n) - 48;
      sum += p * (n % 2 === 1 ? 3 : 1);
    }
    return (10 - (sum % 10)) % 10;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT, [body]);
  }
}

/** GTIN（8・12・13・14 桁）として正しいか */
export function isValidGtin(s: string | null | undefined): boolean {
  if (!isDigits(s, -1)) {
    return false;
  }
  const len = s.length;
  if (len !== 8 && len !== 12 && len !== 13 && len !== 14) {
    return false;
  }
  return gtinCheckDigit(s.substring(0, len - 1)) === s.charCodeAt(len - 1) - 48;
}

// ---- Luhn ---------------------------------------------------------------

/** Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上 */
export function luhnCheckDigit(body: string): number {
  try {
    requireDigits(body, -1, 'Luhn');
    const len = body.length;
    let sum = 0;
    for (let n = 1; n <= len; n++) {
      let x = body.charCodeAt(len - n) - 48;
      if (n % 2 === 1) {
        x *= 2;
        if (x > 9) {
          x -= 9;
        }
      }
      sum += x;
    }
    return (10 - (sum % 10)) % 10;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT, [body]);
  }
}

/** Luhn で正しいか（2 桁以上） */
export function isValidLuhn(s: string | null | undefined): boolean {
  if (!isDigits(s, -1) || s.length < 2) {
    return false;
  }
  return luhnCheckDigit(s.substring(0, s.length - 1)) === s.charCodeAt(s.length - 1) - 48;
}

// ---- 正規化 ---------------------------------------------------------------

/** 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。null は null */
export function normalize(s: string): string;
export function normalize(s: null | undefined): null;
export function normalize(s: string | null | undefined): string | null;
export function normalize(s: string | null | undefined): string | null {
  if (s === null || s === undefined) {
    return null;
  }
  let sb = '';
  for (let i = 0; i < s.length; i++) {
    let c = s.charCodeAt(i);
    switch (c) {
      case 0x20: // 半角空白
      case 0x3000: // 全角空白
      case 0x2d: // -
      case 0x2010: // ‐
      case 0x2212: // −
      case 0x30fc: // ー
      case 0xff0d: // －
      case 0x2015: // ―
        continue;
      default:
        break;
    }
    if ((c >= 0xff10 && c <= 0xff19) || (c >= 0xff21 && c <= 0xff3a) || (c >= 0xff41 && c <= 0xff5a)) {
      c -= 0xfee0;
    }
    sb += String.fromCharCode(c);
  }
  return sb;
}

// ---- 内部 -----------------------------------------------------------------

/** 半角数字だけで、len 桁（len<0 なら 1 桁以上） */
function isDigits(s: string | null | undefined, len: number): s is string {
  if (typeof s !== 'string' || s.length === 0 || (len >= 0 && s.length !== len)) {
    return false;
  }
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i);
    if (c < 48 || c > 57) {
      return false;
    }
  }
  return true;
}

function requireDigits(s: string, len: number, what: string): void {
  if (!isDigits(s, len)) {
    throw new HikariKitNumberError(what + 'は半角数字' + (len >= 0 ? len + ' 桁' : '') + 'で指定してください', ec.BAD_DIGITS);
  }
}
