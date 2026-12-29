// 時刻（HH:MM）。00:00〜47:59（25:30 のように翌日にかかる時刻を書ける）。
import { invalid, parseError, rangeError } from '../bizcore/index.js';
import { digits, pad2, partition, readText } from './text.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 時刻の上限（47:59 を 0:00 からの分で） */
export const CLOCK_MAX = 2879;
/** time.clock.add_minutes の分の絶対値の上限（超えたら !RANGE） */
const ADD_LIMIT = 10n ** 7n;

/** `HH:MM`（半角・ゼロ埋め・時は 00〜47）→ 0:00 からの分。形の誤り・分が 60 以上は !INVALID、時が 48 以上は !RANGE */
export function clockMinutes(text: string): number {
  if (text.length !== 5 || text[2] !== ':' || !digits(text.slice(0, 2)) || !digits(text.slice(3))) {
    throw invalid(null, 'HH:MM の形ではありません', ec.CLOCK_FORMAT);
  }
  const h = Number(text.slice(0, 2));
  const m = Number(text.slice(3));
  if (m > 59) throw invalid(null, '分は 00〜59 です', ec.MINUTE_OVER_59);
  if (h > 47) throw rangeError('時は 00〜47 です', ec.CLOCK_HOUR_OUT_OF_RANGE);
  return h * 60 + m;
}

export function formatClock(t: number): string {
  return pad2(Math.floor(t / 60)) + ':' + pad2(t % 60);
}

/** 時刻の読み書きと計算（関数 id `time.clock.*`）。時刻は `HH:MM` の文字列 */
export class Clock {
  /**
   * 時刻の書き方（9:05・0905・9時5分・9時半・午後3時30分・25:30。全角数字も読む）を `HH:MM` にする。
   * 読めない形は !PARSE、分が 60 以上は !INVALID、時が 48 以上は !RANGE。午前・午後は 0〜11 時。
   */
  static parse(text: string): string {
    try {
      let s = readText(text);
      let ampm: number | null = null;
      if (s.startsWith('午前')) {
        ampm = 0;
        s = s.slice(2);
      } else if (s.startsWith('午後')) {
        ampm = 1;
        s = s.slice(2);
      }
      let hh: number;
      let m: number;
      if (s.includes(':')) {
        const [h, , mm] = partition(s, ':');
        if (!(h.length >= 1 && h.length <= 2 && digits(h) && mm.length === 2 && digits(mm))) throw parseError('時刻・時間の書き方が読み取れません', null, ec.UNREADABLE);
        hh = Number(h);
        m = Number(mm);
      } else if (s.includes('時')) {
        const [h, , rest] = partition(s, '時');
        if (!(h.length >= 1 && h.length <= 2 && digits(h))) throw parseError('時刻・時間の書き方が読み取れません', null, ec.UNREADABLE);
        hh = Number(h);
        if (rest === '') m = 0;
        else if (rest === '半') m = 30;
        else if (rest.endsWith('分') && rest.length - 1 >= 1 && rest.length - 1 <= 2 && digits(rest.slice(0, -1))) m = Number(rest.slice(0, -1));
        else throw parseError('時刻・時間の書き方が読み取れません', null, ec.UNREADABLE);
      } else if (s.length === 4 && digits(s) && ampm === null) {
        hh = Number(s.slice(0, 2));
        m = Number(s.slice(2));
      } else {
        throw parseError('時刻・時間の書き方が読み取れません', null, ec.UNREADABLE);
      }
      if (m > 59) throw invalid(null, '分は 00〜59 です', ec.MINUTE_OVER_59);
      if (ampm !== null) {
        if (hh > 11) throw invalid(null, '午前・午後は 0〜11 時です', ec.BAD_AMPM_HOUR);
        hh += 12 * ampm;
      } else if (hh > 47) {
        throw rangeError('時は 00〜47 です', ec.CLOCK_HOUR_OUT_OF_RANGE);
      }
      return formatClock(hh * 60 + m);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CLOCK_PARSE, [text]);
    }
  }

  /** 時刻を指定の書き方にする。style: 0 HH:MM・1 H:MM・2 H時M分・3 H時（0 分は省く・30 分は半）・4 午前午後（24 時未満だけ） */
  static format(time: string, style: number): string {
    try {
      if (!(style >= 0 && style <= 4)) throw invalid(null, '書き方の番号が不正です', com.BAD_ENUM);
      const t = clockMinutes(time);
      const h = Math.floor(t / 60);
      const m = t % 60;
      if (style === 0) return pad2(h) + ':' + pad2(m);
      if (style === 1) return h + ':' + pad2(m);
      if (style === 2) return h + '時' + m + '分';
      if (style === 3) {
        if (m === 0) return h + '時';
        if (m === 30) return h + '時半';
        return h + '時' + m + '分';
      }
      if (h >= 24) throw rangeError('午前・午後は 24 時未満だけです', ec.AMPM_NOT_ALLOWED);
      return (h < 12 ? '午前' : '午後') + (h % 12) + '時' + m + '分';
    } catch (err) {
      throw lookAt(err, ec.LOOK_CLOCK_FORMAT, [time, style]);
    }
  }

  /** 時刻を 0:00 からの分にする（00:00〜47:59） */
  static toMinutes(time: string): number {
    try {
      return clockMinutes(time);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CLOCK_TO_MINUTES, [time]);
    }
  }

  /** 0:00 からの分（0〜2879）を時刻にする。外は !RANGE */
  static fromMinutes(minutes: bigint): string {
    try {
      if (minutes < 0n || minutes > BigInt(CLOCK_MAX)) throw rangeError('分は 0〜2879 です', ec.CLOCK_RESULT_OUT_OF_RANGE);
      return formatClock(Number(minutes));
    } catch (err) {
      throw lookAt(err, ec.LOOK_CLOCK_FROM_MINUTES, [minutes]);
    }
  }

  /** 2 つの時刻の間の分。overnight が false で終了が前なら !INVALID、true なら翌日とみなす */
  static diffMinutes(fromTime: string, toTime: string, overnight: boolean): number {
    try {
      const x = clockMinutes(fromTime);
      const y = clockMinutes(toTime);
      if (y < x) {
        if (!overnight) throw invalid(null, '終了が開始より前です', ec.TIME_PERIOD_REVERSED);
        return y + 1440 - x;
      }
      return y - x;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CLOCK_DIFF_MINUTES, [fromTime, toTime, overnight]);
    }
  }

  /** 時刻に分（負も可）を足す。結果が 00:00〜47:59 の外、または分の絶対値が 10,000,000 を超えたら !RANGE */
  static addMinutes(time: string, minutes: bigint): string {
    try {
      const t = clockMinutes(time);
      if ((minutes < 0n ? -minutes : minutes) > ADD_LIMIT) throw rangeError('分が大きすぎます', ec.ADD_MINUTES_TOO_LARGE);
      const r = t + Number(minutes);
      if (r < 0 || r > CLOCK_MAX) throw rangeError('結果が 00:00〜47:59 の外です', ec.CLOCK_RESULT_OUT_OF_RANGE);
      return formatClock(r);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CLOCK_ADD_MINUTES, [time, minutes]);
    }
  }

  /** 2 つの時間帯の重なる分。開始が終了より後なら !INVALID */
  static overlapMinutes(aFrom: string, aTo: string, bFrom: string, bTo: string): number {
    try {
      const x1 = clockMinutes(aFrom);
      const x2 = clockMinutes(aTo);
      const y1 = clockMinutes(bFrom);
      const y2 = clockMinutes(bTo);
      if (x1 > x2 || y1 > y2) throw invalid(null, '開始が終了より後です', ec.TIME_PERIOD_REVERSED);
      return Math.max(0, Math.min(x2, y2) - Math.max(x1, y1));
    } catch (err) {
      throw lookAt(err, ec.LOOK_CLOCK_OVERLAP_MINUTES, [aFrom, aTo, bFrom, bTo]);
    }
  }
}
