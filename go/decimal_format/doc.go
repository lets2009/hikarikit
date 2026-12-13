// Package decimalformat は 10 進数の形式（decimal_format）: パック 10 進（COMP-3）・ゾーン 10 進・バイナリ（COMP）。
// 設計書 docs/decimal_format-design.md・説明書 docs/decimal_format.md。
//
// COBOL・汎用機のデータとの変換。値は 64 ビットの整数で、小数点の位置（V）は持たない。バイト列は []byte。
// 依存は bizcore（エラー）だけ。手本は Python 版 python/hikarikit/decimal_format/。
package decimalformat
