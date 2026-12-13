// Package datesterms は締め・支払い・契約モジュール（dates_terms）: 締め日と月度・支払日・手形のサイト・契約の満了日と更新・
// 通知の期限・日割り・繰り返しの予定（関数 id dates.terms.*）。
//
// 共通部品（bizcore）・日付の計算（dates_calc）・会社のカレンダー（dates_calendar）に依存する。日付は 0001-01-01 を 1 とする通日で計算する。
// 仕様は docs/dates-terms.md・docs/dates-terms-design.md、手本は Python 版 python/hikarikit/dates_terms/。
package datesterms
