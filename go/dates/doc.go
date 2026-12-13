// Package dates は、日本の日付まわりの定番処理を提供する（和暦・祝日・営業日・年齢）。
//
// 日付は time.Time で受ける。年・月・日だけを使い、時刻やタイムゾーンには左右されない。
// エラーは *Error で返り、Kind で RANGE / INVALID / PARSE が分かる（KindOf を使う）。
package dates
