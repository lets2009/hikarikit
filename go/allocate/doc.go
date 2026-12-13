// Package allocate は按分・単価・掛け率・加重平均の単価（allocate）。設計書 docs/allocate-design.md・説明書 docs/allocate.md。
//
//   - Split: 比率の按分・均等割り・値引きの配分（SplitDiscountShares）・消費税の明細への戻し
//   - Price: 単価×数量・掛け率・値引き・利益率⇔値入率・原価から売価
//   - Average: 加重平均の単価・移動平均法・総平均法
//
// 依存は bizcore（端数処理・小数・エラー）・money（消費税 TaxOfNet）。途中の値が 64 ビットを超える計算は math/big で行う。
// 手本は Python 版 python/hikarikit/allocate/。
package allocate
