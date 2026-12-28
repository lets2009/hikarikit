import { HikariKitMoneyError } from './error.js';
import * as com from '../com_error_codes.js';

/**
 * 端数処理の方法。
 * - `'DOWN'` 切り捨て（0 に近いほうへ。-1.5 → -1）
 * - `'HALF_UP'` 四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2）
 * - `'UP'` 切り上げ（0 から遠いほうへ。-1.2 → -2）
 * - `'HALF_EVEN'` 銀行型の丸め（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4）
 */
export type Rounding = 'DOWN' | 'HALF_UP' | 'UP' | 'HALF_EVEN';

const ALL: readonly Rounding[] = ['DOWN', 'HALF_UP', 'UP', 'HALF_EVEN'];

/** 端数処理の一覧（番号順。番号は C 版・COBOL 版などと同じ） */
export const ROUNDINGS: readonly Rounding[] = ALL;

/** 端数処理の番号（0〜3） */
export function roundingCode(mode: Rounding): number {
  const i = ALL.indexOf(mode);
  if (i < 0) {
    throw new HikariKitMoneyError('INVALID', '端数処理の指定が不正です: ' + String(mode), com.BAD_ENUM);
  }
  return i;
}

/** 番号（0〜3）から端数処理を得る。範囲外は INVALID */
export function roundingOfCode(code: number): Rounding {
  if (!Number.isInteger(code) || code < 0 || code >= ALL.length) {
    throw new HikariKitMoneyError('INVALID', '端数処理の番号が不正です: ' + code, com.BAD_ENUM);
  }
  return ALL[code]!;
}
