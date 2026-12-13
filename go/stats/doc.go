// Package stats は基本の統計（件数・合計・平均・中央値・最頻値・分位・分散・標準偏差・共分散・加重平均・平方根・端数処理）。
//
// 小数は文字列（12.345 の形）で受け渡し、浮動小数点を使わない。仕様は docs/analytics.md・docs/analytics-design.md、
// 手本は Python 版 python/hikarikit/stats/。値の一覧は小数の文字列の一覧（空の一覧は 0 件）。
// 値が無いとき（件数 0 など）は (空文字, false, nil)。
package stats
