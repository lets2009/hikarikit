// 拡充の新しいモジュールが共有する部品（端数処理・muldiv・小数・spec・表・エラー）。内部 API（利用者が直接呼ぶ関数は無い）。
// docs/bizcore.md・docs/porting-guide-4.md。金額・多倍長は bigint。浮動小数点は使わない。
export * from './errors.js';
export * from './num.js';
export * from './decimal.js';
export * from './spec.js';
export * from './table.js';
export * from './aliases.js';
export * as scaled from './scaled.js';
export * from './utf8.js';
