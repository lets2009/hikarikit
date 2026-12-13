// Package report は帳票の組み立て（キーが変わる所の小計・合計・累計・改ページ・繰越・同じ値の表示の省略・表示幅・桁そろえ・金額の表示）。
//
// 小数は文字列で受け渡し、浮動小数点を使わない。仕様は docs/report.md・docs/report-design.md、手本は Python 版 python/hikarikit/report/。
package report
