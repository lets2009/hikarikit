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

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class RankingErrorLook {
  static const String rankRank = 'values,order=,ties=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1.2';
  static const String rankRankTable = 'table,order=,ties=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1.2 HK-RANK-0001=0';
  static const String rankTopN = 'table,n=,order=,with_ties=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2 HK-RANK-0001=0 HK-RANK-0002=1 HK-RANK-0009=1';
  static const String rankPercentRank = 'values,value,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=2 HK-COM-0001=3';
  static const String rankDeviationScore = 'values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2';
  static const String abcClassify = 'table,spec|HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0012=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-RANK-0001=0 HK-RANK-0005=0';
  static const String abcSummary = 'result,digits=,mode=|HK-BIZ-0002=0 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2 HK-RANK-0001=0 HK-RANK-0007=0';
  static const String abcParetoCount = 'values,pct|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-RANK-0005=0 HK-RANK-0008=1';
}
