// 突合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 突合のエラー番号
abstract final class TsugoErrorCodes {
  /// spec の書き方が不正です
  static const String specSyntax = 'HK-TSUGO-0001';

  /// spec の名前が不正です
  static const String badSpecName = 'HK-TSUGO-0002';

  /// spec に key がありません
  static const String missingKey = 'HK-TSUGO-0003';

  /// key の列の組が不正です
  static const String badKey = 'HK-TSUGO-0004';

  /// cmp の指定が不正です
  static const String badCmp = 'HK-TSUGO-0005';

  /// norm が 0〜255 の外です
  static const String badNorm = 'HK-TSUGO-0006';

  /// match が不正です
  static const String badMatchMode = 'HK-TSUGO-0007';

  /// 列の番号が表の幅を超えています
  static const String columnBeyondWidth = 'HK-TSUGO-0008';

  /// 状態が不正です
  static const String badStatus = 'HK-TSUGO-0009';

  /// 組み合わせ探索の spec が不正です
  static const String badFindSpec = 'HK-TSUGO-0010';

  /// max が 100 を超えています
  static const String maxTooLarge = 'HK-TSUGO-0011';

  /// 金額が範囲の外です
  static const String amountOutOfRange = 'HK-TSUGO-0012';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class TsugoErrorLook {
  static const String matchReconcile = 'left,right,spec|HK-TSUGO-0001=2 HK-TSUGO-0002=2 HK-TSUGO-0004=2 HK-TSUGO-0005=2 HK-TSUGO-0007=2 HK-TSUGO-0008=0.1';
  static const String matchSummary = 'result|HK-TSUGO-0009=0';
  static const String combinationFind = 'amounts,target,spec|HK-TSUGO-0001=2 HK-TSUGO-0010=2 HK-TSUGO-0012=0.1';
}
