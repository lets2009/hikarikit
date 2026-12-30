// Package nayose は、名寄せ・突合・入金消込の土台になる正規化（ゆれをそろえる処理）を提供する。
//
// 手順は 説明書_名寄せモジュール.md。表（幅・互換・旧字体・法人格・カナ）は tables.go に埋め込んである
// （tools/embed_nayose_go.py が生成）。標準ライブラリの正規化（golang.org/x/text）は使わず、
// 全言語で同じ結果になるようにしている。文字は rune（Unicode の符号位置）で扱うので、
// 𠮷 のような 4 バイトの文字も 1 文字として数える。
//
// flags が 0〜255 の外、corpMode が 0〜2 の外のときは *Error（KindInvalid）を返す。
package nayose
