import { HikariKitDateError } from '../dates_calc/core.js';
import type { DateErrorKind } from '../dates_calc/core.js';

/**
 * カレンダーの定義の誤り。`where` に場所（`yearly:2` や `weekly` など）が入る（無ければ null）。
 * 実行役の取り決めでは `!INVALID@yearly:2` と書く。
 */
export class HikariKitCalendarError extends HikariKitDateError {
  /** 誤りの場所（名前か 名前:何番目）。無ければ null */
  readonly where: string | null;

  constructor(kind: DateErrorKind, message: string, where: string | null = null, errorCode: string | null = null) {
    super(kind, message, errorCode);
    this.name = 'HikariKitCalendarError';
    this.where = where;
  }
}

export function invalidAt(where: string | null = null, message = 'カレンダーの定義が不正です', errorCode: string | null = null): HikariKitCalendarError {
  return new HikariKitCalendarError('INVALID', message + (where ? `（${where}）` : ''), where, errorCode);
}
