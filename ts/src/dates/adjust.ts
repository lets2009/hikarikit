import { HikariKitDateError } from './error.js';
import * as com from '../com_error_codes.js';

/**
 * 休みの日を営業日に寄せる方法。
 * - `'NONE'` 寄せない
 * - `'FOLLOWING'` 翌営業日
 * - `'PRECEDING'` 前営業日
 * - `'MODIFIED_FOLLOWING'` 翌営業日。ただし月をまたぐなら前営業日
 * - `'MODIFIED_PRECEDING'` 前営業日。ただし月をまたぐなら翌営業日
 */
export type Adjust = 'NONE' | 'FOLLOWING' | 'PRECEDING' | 'MODIFIED_FOLLOWING' | 'MODIFIED_PRECEDING';

const ALL: readonly Adjust[] = ['NONE', 'FOLLOWING', 'PRECEDING', 'MODIFIED_FOLLOWING', 'MODIFIED_PRECEDING'];

/** C 版などの番号（0〜4）から寄せ方を得る。範囲外は INVALID */
export function adjustOfCode(code: number): Adjust {
  if (!Number.isInteger(code) || code < 0 || code >= ALL.length) {
    throw new HikariKitDateError('INVALID', '寄せ方の番号が不正です: ' + code, com.BAD_ENUM);
  }
  return ALL[code]!;
}
