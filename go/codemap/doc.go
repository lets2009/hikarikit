// Package codemap はコード変換表モジュール（旧コード→新コードの変換と変換表の検査）: 適用（ゆれの吸収・見つからないとき・1 対多の扱い）、
// 検査（空・重複・1 対多・循環・連鎖）、ひっくり返す・つなぐ。移行・変換モジュール（migrate）の部品を使う。
// 仕様は 説明書_データ移行モジュール.md、手本は Python 版 python/hikarikit/codemap/。表は「旧|新」の 2 列の行（足りない行は !INVALID@map:行）。
package codemap
