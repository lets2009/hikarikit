// 統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 統計のエラー番号
abstract final class StatsErrorCodes {
  /// 分位の位置が正しくありません
  static const String badQuantilePosition = 'HK-STATS-0001';

  /// 2 つの一覧の件数が違います
  static const String countMismatch = 'HK-STATS-0002';

  /// 重みが負です
  static const String negativeWeight = 'HK-STATS-0003';
}
