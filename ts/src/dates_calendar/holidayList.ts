/**
 * 祝日の一覧（関数 id `dates.holidays.list_year`・`list_range`・`next_holiday`）。1955〜2099 年だけ（外は RANGE）。
 */
import { HOL_MAX, HOL_MIN, LIST_LIMIT, fmtDate, fromOrd, holidayName, ordOf, rangeError, toOrd } from '../dates_calc/core.js';
import type { DateInput } from '../dates_calc/core.js';
import * as dtec from '../dates/error_codes.js';
import * as cec from '../dates_calc/error_codes.js';
import * as ec from './error_codes.js';
import { lookAt, lookDate } from '../com_error_detail.js';

function holRows(a: number, b: number): string[][] {
  const rows: string[][] = [];
  for (let n = a; n <= b; n++) {
    const h = holidayName(n);
    if (h !== null) {
      rows.push([fmtDate(n), h]);
      if (rows.length > LIST_LIMIT) throw rangeError('一覧が 3,700 個を超えます', cec.LIST_TOO_LONG);
    }
  }
  return rows;
}

/** その年の祝日の表 `[[YYYY-MM-DD, 名前], ...]`（振替休日・国民の休日を含む）。 */
export function listYear(year: number): string[][] {
  try {
    if (year < HOL_MIN || year > HOL_MAX) throw rangeError('祝日の表にない年です', dtec.HOLIDAY_YEAR_OUT_OF_RANGE);
    return holRows(toOrd(year, 1, 1), toOrd(year, 12, 31));
  } catch (err) {
    throw lookAt(err, ec.LOOK_HOLIDAYS_LIST_YEAR, [year]);
  }
}

export function listRange(from: DateInput, to: DateInput): string[][] {
  try {
    const a = ordOf(from);
    const b = ordOf(to);
    for (const n of [a, b]) {
      const y = fromOrd(n)[0];
      if (y < HOL_MIN || y > HOL_MAX) throw rangeError('祝日の表にない年です', dtec.HOLIDAY_YEAR_OUT_OF_RANGE);
    }
    return holRows(a, b);
  } catch (err) {
    throw lookAt(err, ec.LOOK_HOLIDAYS_LIST_RANGE, [lookDate(from), lookDate(to)]);
  }
}

/** その日より後の最初の祝日（`[YYYY-MM-DD, 名前]`）。2099 年を超えるなら RANGE。 */
export function nextHoliday(date: DateInput): string[] {
  try {
    const n = ordOf(date);
    const y = fromOrd(n)[0];
    if (y < HOL_MIN || y > HOL_MAX) throw rangeError('祝日の表にない年です', dtec.HOLIDAY_YEAR_OUT_OF_RANGE);
    const last = toOrd(HOL_MAX, 12, 31);
    for (let c = n + 1; c <= last; c++) {
      const h = holidayName(c);
      if (h !== null) return [fmtDate(c), h];
    }
    throw rangeError('祝日の表にない年です', dtec.HOLIDAY_YEAR_OUT_OF_RANGE);
  } catch (err) {
    throw lookAt(err, ec.LOOK_HOLIDAYS_NEXT_HOLIDAY, [lookDate(date)]);
  }
}
