// Package bizcore は、拡充の新しいモジュール（time・kintai・allocate・stats・shaho など）が共有する部品。
//
// 端数処理・途中が 64 ビットを超える掛け算と割り算（MulDiv）・小さな多倍長（標準の math/big）・
// 整数と小数の ASCII だけの読み取り・spec（名前=値;…）・表の形の確かめ・エラー（種類と場所）を持つ。
// 手本は Python 版 python/hikarikit/bizcore/、説明書は 説明書_共通部品モジュール.md。浮動小数点は使わない。
// 外部ライブラリなし・Go 1.21 以上。
package bizcore
