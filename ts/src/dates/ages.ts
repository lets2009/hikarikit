/** 年齢・学年 */
import { fromDays, parseInput } from './civil.js';
import type { DateInput } from './civil.js';
import { HikariKitDateError } from './error.js';
import * as ec from './error_codes.js';
import { lookAt, lookDate } from '../com_error_detail.js';

/**
 * 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
 * 基準日が生年月日より前なら INVALID。
 */
export function age(birth: DateInput, on: DateInput): number {
  try {
    const nb = parseInput(birth);
    const no = parseInput(on);
    if (no < nb) {
      throw new HikariKitDateError('INVALID', '基準日が生年月日より前です', ec.BASE_BEFORE_BIRTH);
    }
    const b = fromDays(nb);
    const o = fromDays(no);
    let a = o.y - b.y;
    if (o.m * 100 + o.d < b.m * 100 + b.d) {
      a--;
    }
    return a;
  } catch (err) {
    throw lookAt(err, ec.LOOK_AGES_AGE, [lookDate(birth), lookDate(on)]);
  }
}

/** 小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる */
export function schoolEntryYear(birth: DateInput): number {
  try {
    const b = fromDays(parseInput(birth));
    return b.m * 100 + b.d <= 401 ? b.y + 6 : b.y + 7;
  } catch (err) {
    throw lookAt(err, ec.LOOK_AGES_SCHOOL_ENTRY_YEAR, [lookDate(birth)]);
  }
}
