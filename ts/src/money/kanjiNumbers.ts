// 数を漢数字・大字で書く。0 以上 1 京（10^16）未満。金額は bigint。
import { HikariKitMoneyError } from './error.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

const DIGITS = '〇一二三四五六七八九';
const GROUP_UNITS = ['', '万', '億', '兆'];
const MAX = 10_000_000_000_000_000n;
const VALS = [1000, 100, 10, 1];
const UNITS = ['千', '百', '十', ''];

/** 漢数字。12345 → 一万二千三百四十五（十・百・千の前の 一 は書かない。万・億・兆の前は書く）。0 は「零」 */
export function toKanji(n: bigint): string {
  try {
    return build(n, false);
  } catch (err) {
    throw lookAt(err, ec.LOOK_KANJI_NUMBERS_TO_KANJI, [n]);
  }
}

/** 大字（壱 弐 参 拾）。12345 → 壱万弐千参百四拾五（十・百・千の前の 1 も書く）。0 は「零」 */
export function toDaiji(n: bigint): string {
  try {
    return build(n, true);
  } catch (err) {
    throw lookAt(err, ec.LOOK_KANJI_NUMBERS_TO_DAIJI, [n]);
  }
}

/** 領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上 1 京未満。範囲外は RANGE） */
export function receiptAmount(n: bigint): string {
  try {
    if (typeof n !== 'bigint' || n <= 0n || n >= MAX) {
      throw new HikariKitMoneyError('RANGE', '金額が範囲外です（1 以上 1 京未満）', ec.RECEIPT_AMOUNT_OUT_OF_RANGE);
    }
    return '金' + toDaiji(n) + '円也';
  } catch (err) {
    throw lookAt(err, ec.LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT, [n]);
  }
}

/** 3 桁区切り（-1234567n → '-1,234,567'）。桁数の制限はない */
export function withCommas(n: bigint): string {
  try {
    if (typeof n !== 'bigint') {
      throw new HikariKitMoneyError('INVALID', '金額は bigint で指定してください');
    }
    if (n < -9_223_372_036_854_775_807n) {
      // 64 ビットの最小値は範囲外（−(2^63−1)〜2^63−1。docs/boundary-rules.md の 3）
      throw new HikariKitMoneyError('INVALID', '範囲外です: ' + n, com.INT64_MIN);
    }
    const s = (n < 0n ? -n : n).toString();
    const first = s.length % 3 === 0 ? 3 : s.length % 3;
    let out = s.slice(0, first);
    for (let i = first; i < s.length; i += 3) {
      out += ',' + s.slice(i, i + 3);
    }
    return (n < 0n ? '-' : '') + out;
  } catch (err) {
    throw lookAt(err, ec.LOOK_KANJI_NUMBERS_WITH_COMMAS, [n]);
  }
}

function build(n: bigint, daiji: boolean): string {
  if (typeof n !== 'bigint' || n < 0n || n >= MAX) {
    throw new HikariKitMoneyError('RANGE', '範囲外です（0 以上 1 京未満）', ec.KANJI_OUT_OF_RANGE);
  }
  if (n === 0n) {
    return '零';
  }
  let out = '';
  for (let gi = 3; gi >= 0; gi--) {
    const g = Number((n / 10000n ** BigInt(gi)) % 10000n);
    if (g === 0) {
      continue;
    }
    for (let k = 0; k < 4; k++) {
      const d = Math.floor(g / VALS[k]!) % 10;
      if (d === 0) {
        continue;
      }
      if (!(d === 1 && k < 3 && !daiji)) {
        out += digit(d, daiji);
      }
      out += daiji && k === 2 ? '拾' : UNITS[k]!;
    }
    out += GROUP_UNITS[gi]!;
  }
  return out;
}

function digit(d: number, daiji: boolean): string {
  if (daiji) {
    if (d === 1) return '壱';
    if (d === 2) return '弐';
    if (d === 3) return '参';
  }
  return DIGITS.charAt(d);
}
