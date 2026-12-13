// Package textcheck は文字の検査（Kind*）と文字の整え（Clean*）（text_check モジュール。docs/text-check.md）。既存の text とは別のモジュール。
//
// 文字の位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）。言語の文字クラス・地域設定・浮動小数点は使わない。
// 依存は bizcore・encoding（CP932 の表。検査の 3 関数だけ）。手本は Python 版 python/hikarikit/text_check/。
package textcheck
