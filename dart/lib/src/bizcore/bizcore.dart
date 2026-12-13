// 拡充の新しいモジュールが共有する部品（端数処理・muldiv・小数・spec・表・エラー）。内部 API（利用者が直接呼ぶ関数は無い）。
// docs/bizcore.md・docs/porting-guide-4.md。浮動小数点は使わない。
export 'decimal.dart';
export 'errors.dart';
export 'num.dart';
export 'scaled.dart';
export 'spec.dart';
export 'table.dart';
