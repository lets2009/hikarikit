// Package migrate はデータ移行・変換モジュール: 項目の値の変換（空・真偽・数のゆれ・桁数・文字数）と、定義の表による一括変換。
//
// 依存は bizcore・dates_text（日付の読み書き）・既存の text・nayose・number・dates。仕様は 説明書_データ移行モジュール.md、
// 手本は Python 版 python/hikarikit/migrate/。core.go は codemap・reconcile_totals・delta・validate が使う内部の部品（内部 API。
// 失敗は panic(error) で投げるので、公開の関数の入口で bz.Catch で受ける）。
package migrate
