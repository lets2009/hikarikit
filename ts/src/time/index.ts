// 時刻モジュール: 時刻（HH:MM。00:00〜47:59）の読み書き・時間（分）の換算・日時の足し引き。
// 共通部品（bizcore）と日付の計算（dates_calc）に依存する。仕様は docs/time.md・docs/time-design.md。
export { Clock } from './clock.js';
export { DateTime } from './datetime.js';
export { Duration } from './duration.js';
