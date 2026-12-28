// 順位・ABC 分析のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 順位・ABC 分析のエラー番号
abstract final class RankingErrorCodes {
  /// 表の行の列が足りません
  static const String rowTooShort = 'HK-RANK-0001';

  /// 上位の件数が負です
  static const String topNNegative = 'HK-RANK-0002';

  /// 百分率の小数点以下が 2 桁を超えています
  static const String percentTooManyDecimals = 'HK-RANK-0003';

  /// ABC 分析の境目が正しくありません
  static const String badAbcBoundary = 'HK-RANK-0004';

  /// 金額が負です
  static const String negativeAmount = 'HK-RANK-0005';

  /// 金額の合計が 0 です
  static const String totalZero = 'HK-RANK-0006';

  /// ABC 分析の結果の形ではありません
  static const String badClassifyResult = 'HK-RANK-0007';

  /// 累積構成比が正しくありません
  static const String badParetoPercent = 'HK-RANK-0008';

  /// 上位の件数が多すぎます
  static const String topNTooLarge = 'HK-RANK-0009';
}
