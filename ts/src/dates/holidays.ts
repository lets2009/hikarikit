/**
 * 日本の祝日・休日。
 *
 * 対応範囲 1955-01-01〜2099-12-31。1955 年から内閣府の公表済みの年までは
 * 内閣府「国民の祝日」CSV と全日照合済み。それより先は現行法と春分・秋分の近似式による予測。
 *
 * 名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。
 */
import { fromDays, parseInput, toDays, weekday } from './civil.js';
import type { DateInput } from './civil.js';
import { HikariKitDateError } from './error.js';
import * as ec from './error_codes.js';
import { lookAt, lookDate } from '../com_error_detail.js';

export const MIN_YEAR = 1955;
export const MAX_YEAR = 2099;

const FURIKAE_START = toDays(1973, 4, 12);
const KOKUMIN_START = toDays(1985, 12, 27);
const LAW_2007 = toDays(2007, 1, 1);
const SUNDAY = 0;

/** 祝日・休日の名称。祝日でなければ null。範囲外は RANGE */
export function nameOf(date: DateInput): string | null {
  try {
    return nameOfDays(parseInput(date));
  } catch (err) {
    throw lookAt(err, ec.LOOK_HOLIDAYS_NAME_OF, [lookDate(date)]);
  }
}

/** 祝日・休日なら true。範囲外は RANGE */
export function isHoliday(date: DateInput): boolean {
  try {
    return nameOf(date) !== null;
  } catch (err) {
    throw lookAt(err, ec.LOOK_HOLIDAYS_IS_HOLIDAY, [lookDate(date)]);
  }
}

/** 通算日数で調べる（内部用。BusinessCalendar からも使う） */
export function nameOfDays(n: number): string | null {
  const y = fromDays(n).y;
  if (y < MIN_YEAR || y > MAX_YEAR) {
    throw new HikariKitDateError('RANGE', '祝日は ' + MIN_YEAR + '〜' + MAX_YEAR + ' 年だけ扱えます', ec.HOLIDAY_YEAR_OUT_OF_RANGE);
  }
  const name = national(n);
  if (name !== null) {
    return name;
  }
  // 振替休日
  if (n >= LAW_2007 + 1) {
    for (let k = n - 1; national(k) !== null; k--) {
      if (weekday(k) === SUNDAY && k >= LAW_2007) {
        return '休日';
      }
    }
  }
  const prev = n - 1;
  if (prev >= FURIKAE_START && prev < LAW_2007 && weekday(prev) === SUNDAY && national(prev) !== null) {
    return '休日';
  }
  // 国民の休日
  if (n >= KOKUMIN_START && national(prev) !== null && national(n + 1) !== null) {
    if (n >= LAW_2007 || weekday(n) !== SUNDAY) {
      return '休日';
    }
  }
  return null;
}

/** y 年 m 月の第 n 月曜日の日 */
function nthMonday(y: number, m: number, n: number): number {
  const wd = weekday(toDays(y, m, 1));
  return 1 + ((1 - wd + 7) % 7) + 7 * (n - 1);
}

/** 10^6 倍した正の整数を、10^6 で割って切り捨てる（浮動小数点の除算を使わない） */
function floorMega(v: number): number {
  return (v - (v % 1000000)) / 1000000;
}

/** 春分日（1900〜2099 年の近似式。係数を 10^6 倍した整数で計算する。(y-1983)/4 は 0 方向への切り捨て。値は常に正なので整数の除算で切り捨てになる） */
export function vernalEquinox(y: number): number {
  if (y <= 1979) {
    return floorMega(20835700 + 242194 * (y - 1980) - 1000000 * Math.trunc((y - 1983) / 4));
  }
  return floorMega(20843100 + 242194 * (y - 1980) - 1000000 * Math.trunc((y - 1980) / 4));
}

/** 秋分日 */
export function autumnalEquinox(y: number): number {
  if (y <= 1979) {
    return floorMega(23258800 + 242194 * (y - 1980) - 1000000 * Math.trunc((y - 1983) / 4));
  }
  return floorMega(23248800 + 242194 * (y - 1980) - 1000000 * Math.trunc((y - 1980) / 4));
}

/** 国民の祝日（振替休日・国民の休日を除く）。範囲外の年は null */
function national(n: number): string | null {
  const c = fromDays(n);
  const y = c.y;
  /* node:coverage ignore next 3 */
  if (y < MIN_YEAR || y > MAX_YEAR) {
    return null; // 呼び出し側（祝日の判定）が先に年の範囲を確かめるので来ない
  }
  const d = c.d;
  switch (c.m) {
    case 1:
      if (d === 1) {
        return '元日';
      }
      if (y <= 1999 ? d === 15 : d === nthMonday(y, 1, 2)) {
        return '成人の日';
      }
      break;
    case 2:
      if (d === 11 && y >= 1967) {
        return '建国記念の日';
      }
      if (d === 23 && y >= 2020) {
        return '天皇誕生日';
      }
      if (y === 1989 && d === 24) {
        return '大喪の礼';
      }
      break;
    case 3:
      if (d === vernalEquinox(y)) {
        return '春分の日';
      }
      break;
    case 4:
      if (d === 29) {
        return y <= 1988 ? '天皇誕生日' : (y <= 2006 ? 'みどりの日' : '昭和の日');
      }
      if (y === 1959 && d === 10) {
        return '結婚の儀';
      }
      break;
    case 5:
      if (d === 3) {
        return '憲法記念日';
      }
      if (d === 4 && y >= 2007) {
        return 'みどりの日';
      }
      if (d === 5) {
        return 'こどもの日';
      }
      if (y === 2019 && d === 1) {
        return '休日（祝日扱い）';
      }
      break;
    case 6:
      if (y === 1993 && d === 9) {
        return '結婚の儀';
      }
      break;
    case 7:
      if (y === 2020) {
        return d === 23 ? '海の日' : d === 24 ? 'スポーツの日' : null;
      }
      if (y === 2021) {
        return d === 22 ? '海の日' : d === 23 ? 'スポーツの日' : null;
      }
      if (y >= 1996 && y <= 2002 && d === 20) {
        return '海の日';
      }
      if (y >= 2003 && d === nthMonday(y, 7, 3)) {
        return '海の日';
      }
      break;
    case 8:
      if (y === 2020) {
        return d === 10 ? '山の日' : null;
      }
      if (y === 2021) {
        return d === 8 ? '山の日' : null;
      }
      if (y >= 2016 && d === 11) {
        return '山の日';
      }
      break;
    case 9:
      if (d === autumnalEquinox(y)) {
        return '秋分の日';
      }
      if (y >= 1966 && y <= 2002 && d === 15) {
        return '敬老の日';
      }
      if (y >= 2003 && d === nthMonday(y, 9, 3)) {
        return '敬老の日';
      }
      break;
    case 10:
      if (y === 2020 || y === 2021) {
        break; // 五輪の年は 7 月へ移動
      }
      if (y >= 1966 && y <= 1999 && d === 10) {
        return '体育の日';
      }
      if (y >= 2000 && d === nthMonday(y, 10, 2)) {
        return y <= 2018 ? '体育の日' : y === 2019 ? '体育の日（スポーツの日）' : 'スポーツの日';
      }
      if (y === 2019 && d === 22) {
        return '休日（祝日扱い）';
      }
      break;
    case 11:
      if (d === 3) {
        return '文化の日';
      }
      if (d === 23) {
        return '勤労感謝の日';
      }
      if (y === 1990 && d === 12) {
        return '即位礼正殿の儀';
      }
      break;
    case 12:
      if (d === 23 && y >= 1989 && y <= 2018) {
        return '天皇誕生日';
      }
      break;
  }
  return null;
}
