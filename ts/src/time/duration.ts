// 時間（長さ）。分の整数で持つ（0〜5,999,999 分＝99999 時間 59 分）。
import { checkRoundMode, invalid, parseError, rangeError, roundDiv } from '../bizcore/index.js';
import { digits, pad2, partition, readText } from './text.js';
import * as bec from '../bizcore/error_codes.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 時間の上限（99999 時間 59 分） */
export const DUR_MAX = 5999999;
/** 秒の上限 */
const SEC_MAX = (DUR_MAX + 1) * 60 - 1;

/** 時間の書き方 → 分（上限は呼ぶ側が見る。7 桁の分だけ先に !RANGE） */
function durationMinutes(text: string): number {
  const s = readText(text);
  if (s.includes(':')) {
    const [h, , mm] = partition(s, ':');
    if (!(h.length >= 1 && h.length <= 5 && digits(h) && mm.length === 2 && digits(mm))) throw parseError('時刻・時間の書き方が読み取れません', null, ec.UNREADABLE);
    if (Number(mm) > 59) throw invalid(null, '分は 00〜59 です', ec.MINUTE_OVER_59);
    return Number(h) * 60 + Number(mm);
  }
  if (s.includes('時間')) {
    const [hp, , rest] = partition(s, '時間');
    if (hp.includes('.')) {
      const [ip, , fp] = partition(hp, '.');
      if (rest !== '' || !digits(ip) || ip.length > 5 || !digits(fp)) throw parseError('時刻・時間の書き方が読み取れません', null, ec.UNREADABLE);
      if (fp.length > 4) throw invalid(null, '小数点以下は 4 桁までです', bec.TOO_MANY_DECIMALS);
      const d = 10 ** fp.length;
      const num = (Number(ip) * d + Number(fp)) * 60;
      if (num % d !== 0) throw invalid(null, '分で割り切れません（丸めるなら from_decimal）', ec.NOT_WHOLE_MINUTE);
      return num / d;
    }
    if (!(digits(hp) && hp.length <= 5)) throw parseError('時刻・時間の書き方が読み取れません', null, ec.UNREADABLE);
    const h = Number(hp);
    if (rest === '') return h * 60;
    if (rest === '半') return h * 60 + 30;
    if (rest.endsWith('分') && rest.length - 1 >= 1 && rest.length - 1 <= 2 && digits(rest.slice(0, -1))) {
      const m = Number(rest.slice(0, -1));
      if (m > 59) throw invalid(null, '分は 0〜59 です', ec.MINUTE_OVER_59);
      return h * 60 + m;
    }
    throw parseError('時刻・時間の書き方が読み取れません', null, ec.UNREADABLE);
  }
  if (s.endsWith('分') && s.length - 1 >= 1 && s.length - 1 <= 7 && digits(s.slice(0, -1))) {
    const v = Number(s.slice(0, -1));
    if (v > DUR_MAX) throw rangeError('時間が大きすぎます', ec.DURATION_OUT_OF_RANGE);
    return v;
  }
  throw parseError('時刻・時間の書き方が読み取れません', null, ec.UNREADABLE);
}

/** 時間（長さ）の読み書きと換算（関数 id `time.duration.*`）。時間は分の整数 */
export class Duration {
  /**
   * 時間の書き方（7:30・7時間30分・7時間半・7.75時間・450分。全角数字も読む）を分にする。
   * 読めない形は !PARSE、小数が分で割り切れないものは !INVALID、99999 時間 59 分の外は !RANGE。
   */
  static parse(text: string): number {
    try {
      return durationMinutes(text); // どの書き方も 99999 時間 59 分（DUR_MAX）を超える値は durationMinutes の中で !PARSE・!RANGE にする
    } catch (err) {
      throw lookAt(err, ec.LOOK_DURATION_PARSE, [text]);
    }
  }

  /** 分を時間の書き方にする。style: 0 H:MM・1 HH:MM・2 H時間M分・3 0 の位を省く。0〜5,999,999 分 */
  static format(minutes: bigint, style: number): string {
    try {
      if (!(style >= 0 && style <= 3)) throw invalid(null, '書き方の番号が不正です', com.BAD_ENUM);
      if (minutes < 0n || minutes > BigInt(DUR_MAX)) throw rangeError('分は 0〜5999999 です', ec.DURATION_OUT_OF_RANGE);
      const mi = Number(minutes);
      const h = Math.floor(mi / 60);
      const m = mi % 60;
      if (style === 0) return h + ':' + pad2(m);
      if (style === 1) return pad2(h) + ':' + pad2(m);
      if (style === 2) return h + '時間' + m + '分';
      if (h === 0) return m + '分';
      return m === 0 ? h + '時間' : h + '時間' + m + '分';
    } catch (err) {
      throw lookAt(err, ec.LOOK_DURATION_FORMAT, [minutes, style]);
    }
  }

  /** 分を小数の時間にする（例: 465 分 → `7.75`）。digits は小数点以下の桁数（0〜4）、mode は端数処理（0〜3） */
  static toDecimal(minutes: bigint, digitsN: number, mode: number): string {
    try {
      checkRoundMode(mode);
      if (digitsN < 0 || digitsN > 4) throw invalid(null, '桁数は 0〜4 です', ec.BAD_DECIMAL_DIGITS);
      if (minutes < 0n || minutes > BigInt(DUR_MAX)) throw rangeError('分は 0〜5999999 です', ec.DURATION_OUT_OF_RANGE);
      const d = 10 ** digitsN;
      const v = Number(roundDiv(minutes * BigInt(d), 60n, mode));
      if (digitsN === 0) return String(v);
      return Math.floor(v / d) + '.' + String(v % d).padStart(digitsN, '0');
    } catch (err) {
      throw lookAt(err, ec.LOOK_DURATION_TO_DECIMAL, [minutes, digitsN, mode]);
    }
  }

  /** 小数の時間（`7.75`。全角数字も読む）を分にする。小数点以下は 4 桁まで */
  static fromDecimal(text: string, mode: number): number {
    try {
      checkRoundMode(mode);
      const s = readText(text);
      const [ip, dot, fp] = partition(s, '.');
      if (!digits(ip) || (dot !== '' && !digits(fp))) throw parseError('時刻・時間の書き方が読み取れません', null, ec.UNREADABLE);
      if (fp.length > 4) throw invalid(null, '小数点以下は 4 桁までです', bec.TOO_MANY_DECIMALS);
      if (ip.length > 5) throw rangeError('時間が大きすぎます', ec.DURATION_OUT_OF_RANGE);
      const d = 10 ** fp.length;
      return Number(roundDiv(BigInt((Number(ip) * d + (dot !== '' ? Number(fp) : 0)) * 60), BigInt(d), mode));
    } catch (err) {
      throw lookAt(err, ec.LOOK_DURATION_FROM_DECIMAL, [text, mode]);
    }
  }

  /** `H:MM:SS` を秒にする（全角数字も読む）。読めない形は !PARSE、分・秒が 60 以上は !INVALID */
  static hmsToSeconds(text: string): number {
    try {
      const s = readText(text);
      const parts = s.split(':');
      if (parts.length !== 3) throw parseError('時刻・時間の書き方が読み取れません', null, ec.UNREADABLE);
      const [h, m, sec] = parts as [string, string, string];
      if (!(h.length >= 1 && h.length <= 5 && digits(h) && m.length === 2 && digits(m) && sec.length === 2 && digits(sec))) throw parseError('時刻・時間の書き方が読み取れません', null, ec.UNREADABLE);
      if (Number(m) > 59 || Number(sec) > 59) throw invalid(null, '分・秒は 00〜59 です', ec.MINUTE_OVER_59);
      return Number(h) * 3600 + Number(m) * 60 + Number(sec);
    } catch (err) {
      throw lookAt(err, ec.LOOK_DURATION_HMS_TO_SECONDS, [text]);
    }
  }

  /** 秒を `H:MM:SS` にする。0〜359,999,999 秒の外は !RANGE */
  static secondsToHms(seconds: bigint): string {
    try {
      if (seconds < 0n || seconds > BigInt(SEC_MAX)) throw rangeError('秒は 0〜359999999 です', ec.DURATION_OUT_OF_RANGE);
      const sc = Number(seconds);
      return Math.floor(sc / 3600) + ':' + pad2(Math.floor(sc / 60) % 60) + ':' + pad2(sc % 60);
    } catch (err) {
      throw lookAt(err, ec.LOOK_DURATION_SECONDS_TO_HMS, [seconds]);
    }
  }

  /** 分を unit 分（1〜1440）の単位に丸める（例: 62 分を 15 分単位で切り上げ → 75） */
  static roundMinutes(minutes: bigint, unit: number, mode: number): bigint {
    try {
      checkRoundMode(mode);
      if (unit < 1 || unit > 1440) throw invalid(null, '単位は 1〜1440 分です', ec.BAD_ROUND_UNIT);
      if (minutes < 0n || minutes > BigInt(DUR_MAX)) throw rangeError('分は 0〜5999999 です', ec.DURATION_OUT_OF_RANGE);
      return roundDiv(minutes, BigInt(unit), mode) * BigInt(unit);
    } catch (err) {
      throw lookAt(err, ec.LOOK_DURATION_ROUND_MINUTES, [minutes, unit, mode]);
    }
  }
}
