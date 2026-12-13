// 突合モジュール（2 つの表の突き合わせと、合算が合う組み合わせの探索）。金額は bigint で受け渡す。
export { HikariKitTsugoError } from './error.js';
export * as Match from './match.js';
export type { MatchRow, MatchStatus } from './match.js';
export * as Combination from './combination.js';
