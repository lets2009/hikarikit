// Package hkcsv は CSV・TSV・Excel のセル番地（csv モジュール。docs/csv.md）。
//
// フォルダ名は csv（モジュールの id）、パッケージ名は標準の encoding/csv と紛れないよう hkcsv。標準の csv も浮動小数点も使わない。
// 表は「行 × 文字列の列」。区切り delim: 0 ,・1 タブ・2 ;・3 |。手本は Python 版 python/hikarikit/csv/。
package hkcsv
