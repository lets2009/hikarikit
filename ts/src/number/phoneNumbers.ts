/**
 * 電話番号・郵便番号の整形。
 *
 * 電話番号の固定電話の区切り（市外局番の長さ）は、総務省「電気通信番号指定状況」の
 * 固定電話（0AB～J 番号）のデータによる。元データで市外局番が決まらない番号
 * （まだ使われていない番号の範囲など）はエラーにする。
 */
import { normalize } from './checkDigits.js';
import { HikariKitNumberError } from './error.js';
import { RULES as RULES_TEXT } from './phoneAreaTable.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

const RULES: Map<string, number> = new Map();
for (const r of RULES_TEXT.split(';')) {
  const eq = r.indexOf('=');
  RULES.set(r.substring(0, eq), parseInt(r.substring(eq + 1), 10));
}

/**
 * 電話番号をハイフン区切りにする。
 *
 * - 受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
 *   （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）
 * - 固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）
 * - 携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678
 * - 0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567
 *
 * 上のどれにも当たらないものは {@link HikariKitNumberError}。
 */
export function formatPhone(s: string): string {
  try {
    const d = phoneDigits(s);
    if (d === null || !d.startsWith('0')) {
      throw invalid(s, ec.CANNOT_FORMAT_PHONE);
    }
    const n = d.length;
    if (n === 11 && d.startsWith('0800')) {
      return d.substring(0, 4) + '-' + d.substring(4, 7) + '-' + d.substring(7);
    }
    if (n === 11) {
      const p3 = d.substring(0, 3);
      if (p3 === '070' || p3 === '080' || p3 === '090' || p3 === '060' || p3 === '050' || p3 === '020') {
        return p3 + '-' + d.substring(3, 7) + '-' + d.substring(7);
      }
    }
    if (n === 10) {
      const p4 = d.substring(0, 4);
      if (p4 === '0120' || p4 === '0570' || p4 === '0990' || p4 === '0180') {
        return p4 + '-' + d.substring(4, 7) + '-' + d.substring(7);
      }
      if (d.charAt(1) !== '0') {
        for (let k = 6; k >= 2; k--) {
          const len = RULES.get(d.substring(0, k));
          if (len !== undefined) {
            return d.substring(0, len) + '-' + d.substring(len, 6) + '-' + d.substring(6);
          }
        }
      }
    }
    throw invalid(s, ec.CANNOT_FORMAT_PHONE);
  } catch (err) {
    throw lookAt(err, ec.LOOK_PHONE_NUMBERS_FORMAT_PHONE, [s]);
  }
}

/** 電話番号として整形できれば true（null・undefined は false） */
export function isValidPhone(s: string | null | undefined): boolean {
  if (typeof s !== 'string') {
    return false;
  }
  try {
    formatPhone(s);
    return true;
  } catch (e) {
    /* node:coverage ignore next 2 */
    if (!(e instanceof HikariKitNumberError)) throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
    return false;
  }
}

/** 数字だけにする（+81 は 0 に）。使えない文字があれば null */
function phoneDigits(s: unknown): string | null {
  if (typeof s !== 'string') {
    return null;
  }
  let sb = '';
  for (let i = 0; i < s.length; i++) {
    let c = s.charAt(i);
    if (c >= '０' && c <= '９') {
      c = String.fromCharCode(c.charCodeAt(0) - 0xfee0);
    } else if (c === '＋') {
      c = '+';
    }
    if ((c >= '0' && c <= '9') || c === '+') {
      sb += c;
    } else if (' 　-‐−ー－―()（）.'.indexOf(c) < 0) {
      return null;
    }
  }
  let d = sb;
  if (d.startsWith('+81')) {
    d = '0' + d.substring(3);
  }
  return d.indexOf('+') >= 0 ? null : d;
}

/**
 * 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
 * 7 桁でなければ {@link HikariKitNumberError}（実在するかは確かめない）。
 */
export function formatPostalCode(s: string): string {
  try {
    if (typeof s !== 'string') {
      throw invalid(s, ec.CANNOT_FORMAT_POSTAL);
    }
    let a = 0;
    let b = s.length;
    while (a < b && (s.charAt(a) === ' ' || s.charAt(a) === '　')) {
      a++;
    }
    while (b > a && (s.charAt(b - 1) === ' ' || s.charAt(b - 1) === '　')) {
      b--;
    }
    let t = s.substring(a, b);
    if (t.startsWith('〒')) {
      t = t.substring(1);
    }
    t = normalize(t);
    if (t.length !== 7) {
      throw invalid(s, ec.CANNOT_FORMAT_POSTAL);
    }
    for (let i = 0; i < 7; i++) {
      if (t.charAt(i) < '0' || t.charAt(i) > '9') {
        throw invalid(s, ec.CANNOT_FORMAT_POSTAL);
      }
    }
    return t.substring(0, 3) + '-' + t.substring(3);
  } catch (err) {
    throw lookAt(err, ec.LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE, [s]);
  }
}

function invalid(s: unknown, errorCode: string | null = null): HikariKitNumberError {
  return new HikariKitNumberError('整形できない番号です', errorCode);
}
