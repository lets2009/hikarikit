// 日時（`YYYY-MM-DD HH:MM`）の足し引き。0001-01-01 00:00〜9999-12-31 23:59。
import { invalid, rangeError } from '../bizcore/index.js';
import { MAX_ORD, MIN_ORD, fmtDate, parseIso } from '../dates_calc/core.js';
import { digits, pad2 } from './text.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** time.datetime.add_minutes の分の絶対値の上限（超えたら !RANGE） */
const ADD_LIMIT = 10n ** 10n;

/** `YYYY-MM-DD HH:MM`（時は 00〜23）→ 0001-01-01 00:00 からの分。形の誤りは !INVALID */
function parseDt(s: string): number {
  const cs = Array.from(s); // 手本（Python）は文字（コードポイント）で数える
  if (cs.length !== 16 || cs[10] !== ' ' || cs[13] !== ':' || !digits(cs.slice(11, 13).join('')) || !digits(cs.slice(14).join(''))) {
    throw invalid(null, 'YYYY-MM-DD HH:MM の形ではありません', ec.DATETIME_FORMAT);
  }
  const n = parseIso(cs.slice(0, 10).join(''));
  const h = Number(cs.slice(11, 13).join(''));
  const m = Number(cs.slice(14).join(''));
  if (h > 23 || m > 59) throw invalid(null, '時刻が不正です', ec.BAD_DATETIME_TIME);
  return n * 1440 + h * 60 + m;
}

/** 日時の足し引き（関数 id `time.datetime.*`）。日時は `YYYY-MM-DD HH:MM` の文字列 */
export class DateTime {
  /** 日時に分（負も可）を足す。0001-01-01 00:00〜9999-12-31 23:59 の外、または分の絶対値が 10^10 を超えたら !RANGE */
  static addMinutes(datetimeText: string, minutes: bigint): string {
    try {
      const t = parseDt(datetimeText);
      if ((minutes < 0n ? -minutes : minutes) > ADD_LIMIT) throw rangeError('分が大きすぎます', ec.ADD_MINUTES_TOO_LARGE);
      const total = BigInt(t) + minutes;
      const n = total / 1440n - (total % 1440n < 0n ? 1n : 0n); // 床
      const hm = Number(total - n * 1440n);
      if (n < BigInt(MIN_ORD) || n > BigInt(MAX_ORD)) throw rangeError('日時が範囲の外です', ec.DATETIME_OUT_OF_RANGE);
      return fmtDate(Number(n)) + ' ' + pad2(Math.floor(hm / 60)) + ':' + pad2(hm % 60);
    } catch (err) {
      throw lookAt(err, ec.LOOK_DATETIME_ADD_MINUTES, [datetimeText, minutes]);
    }
  }

  /** 2 つの日時の間の分（終了 − 開始。終了が前なら負） */
  static diffMinutes(fromDatetime: string, toDatetime: string): bigint {
    try {
      const a = parseDt(fromDatetime);
      const b = parseDt(toDatetime);
      return BigInt(b - a);
    } catch (err) {
      throw lookAt(err, ec.LOOK_DATETIME_DIFF_MINUTES, [fromDatetime, toDatetime]);
    }
  }
}
