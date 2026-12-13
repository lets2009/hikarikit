// 金額モジュール（端数処理・消費税・インボイス・漢数字）。金額は bigint で受け渡す。
export { HikariKitMoneyError } from './error.js';
export type { MoneyErrorKind } from './error.js';
export { ROUNDINGS, roundingCode, roundingOfCode } from './rounding.js';
export type { Rounding } from './rounding.js';
export * as Tax from './tax.js';
export type { Line, RateTotal } from './tax.js';
export * as KanjiNumbers from './kanjiNumbers.js';
