// Package datestext は日付の読み書き（ディレクトリは dates_text）。
//
// いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。
// 読み取りの誤りは、読めない形が PARSE、形は読めるが存在しない日・元号の期間外・曜日の食い違いが INVALID、
// 範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が RANGE。仕様は docs/dates-ext.md。
//
// 全角英数・記号（U+FF01〜U+FF5E）だけを半角にする（Unicode の正規化は使わない）。数字は半角 0〜9 と漢数字だけ、
// 英字の判定・大文字小文字は ASCII だけ。浮動小数点は使わない。依存は dates_calc だけ。
package datestext
