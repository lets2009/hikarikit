// 同一判定モジュール（1 つの表の中の「同じ人・同じ会社」の点数づけと束ね）。名寄せ（nayose）を使う。
export { HikariKitDoitsuError } from './error.js';
export * as Score from './score.js';
export type { PairScore } from './score.js';
export * as Cluster from './cluster.js';
export type { GroupRow, PairRow } from './cluster.js';
