// Package fixed は固定長（説明書_固定長モジュール.md）: 項目の幅（CP932 のバイトで数える）・埋め・レコードの切り出しと組み立て。
//
// 位置・長さは CP932 のバイトで数える（全角＝2・半角＝1）。依存は bizcore・encoding（CP932 の表）。
// 項目の定義（spec）は 名前:位置:長さ:種類 を , でつなぐ（種類 X 半角・M 全角・C 混在・9 数字・S 符号つき数字。名前が _ で始まる項目は読み飛ばす）。
// 手本は Python 版 python/hikarikit/fixed/。
package fixed
