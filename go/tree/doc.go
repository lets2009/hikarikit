// Package tree は階層（ツリー）: 親子の表（子|親|…）の検査・たどり方・深さ・葉・祖先・最小共通祖先・深さ優先の番号・集計。
//
// 小数は文字列で受け渡し、浮動小数点を使わない。再帰は使わない。仕様は docs/hierarchy.md・docs/hierarchy-design.md、
// 手本は Python 版 python/hikarikit/tree/。
package tree
