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

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class StatsErrorLook {
  static const String basicCount = 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';
  static const String basicSum = 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';
  static const String basicMin = 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';
  static const String basicMax = 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';
  static const String basicRange = 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';
  static const String basicMean = 'values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2';
  static const String basicMedian = 'values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2';
  static const String basicMode = 'values,tie=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1';
  static const String basicModes = 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';
  static const String basicQuantile = 'values,p,method=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-STATS-0001=1';
  static const String basicIqr = 'values,method=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3';
  static const String basicVariance = 'values,kind=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3';
  static const String basicStddev = 'values,kind=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3';
  static const String basicCovariance = 'xs,ys,kind=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-STATS-0002=0.1';
  static const String basicWeightedMean = 'values,weights,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=2 HK-COM-0001=3 HK-STATS-0002=0.1 HK-STATS-0003=1';
  static const String basicSqrt = 'value,digits=,mode=|HK-BIZ-0004=0 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2';
  static const String basicRound = 'value,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2';
}
