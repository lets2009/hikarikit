// Package datescalc は日付の計算モジュール（ディレクトリは dates_calc）。
//
// 曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）を計算する。
// 日付は time.Time で受け渡し（年月日だけを見る。時刻・タイムゾーンは見ない）、戻り値の日付は UTC の 0 時。
// 範囲は 0001-01-01〜9999-12-31（外は RANGE）。内部では 0001-01-01 を 1 とする通日の整数で計算し、
// 浮動小数点は使わない。エラーは日付モジュール（dates）と同じ *dates.Error（Kind が RANGE・INVALID・PARSE）。
// 列挙の番号（曜日の番号・月末の扱いなど）の誤りは INVALID。仕様は docs/dates-ext.md。
//
// このパッケージの core.go の公開部品（ToOrd・FromOrd・ParseISO など）は、datestext・datescalendar・koyomi が
// 通日の計算・エラー・元号・祝日の引き口として使う（それらは dates を直接 import しない）。
package datescalc
