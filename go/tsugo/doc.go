// Package tsugo は突合（2 つの表の突き合わせ・合算が合う組み合わせの探索）。仕様は 説明書_突合モジュール.md。
//
// 金額は int64（円）、日付は YYYY-MM-DD の文字列。浮動小数点は使わない。
// norm を指定したときだけ名寄せ（nayose.NormalizeText）を使う。
package tsugo
