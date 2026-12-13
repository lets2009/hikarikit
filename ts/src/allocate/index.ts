// 按分・単価モジュール（allocate）: 按分・均等割り・値引きの配分・消費税の明細への戻し・単価×数量・掛け率・利益率と値入率・加重平均・在庫単価。
// 設計書 docs/allocate-design.md・説明書 docs/allocate.md。依存: bizcore・money。
export { Average } from './average.js';
export { Price } from './price.js';
export { Split } from './split.js';
