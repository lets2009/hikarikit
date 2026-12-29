// 期間・分類の集計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 期間・分類の集計のエラー番号
abstract final class AggregateErrorCodes {
  /// 表の行の列が足りません
  static const String rowTooShort = 'HK-AGG-0001';

  /// 月度の名前の付け方と締め日が合いません
  static const String badNamingClosing = 'HK-AGG-0002';

  /// 年齢階級の幅が 1〜100 の外です
  static const String badBandWidth = 'HK-AGG-0003';

  /// 「何歳以上」とまとめる年齢が正しくありません
  static const String badOpenFrom = 'HK-AGG-0004';

  /// 年齢が負です
  static const String ageNegative = 'HK-AGG-0005';

  /// 基準日より後の生年月日があります
  static const String birthAfterBaseDate = 'HK-AGG-0006';

  /// 階級の幅が 0 以下です
  static const String badClassWidth = 'HK-AGG-0007';

  /// 集計方法が sum か count ではありません
  static const String badAgg = 'HK-AGG-0008';

  /// 並び順が first か asc ではありません
  static const String badOrder = 'HK-AGG-0009';

  /// 期間が長すぎます
  static const String periodTooLong = 'HK-AGG-0010';

  /// 年齢が 200 を超えています
  static const String ageTooLarge = 'HK-AGG-0011';

  /// 階級の数が多すぎます
  static const String tooManyClasses = 'HK-AGG-0012';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class AggregateErrorLook {
  static const String periodPeriodOf = 'date,unit=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-CALC-0001=0 HK-COM-0001=1 HK-COM-0002=0';
  static const String periodListPeriods = 'from,to,unit=,spec|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-BIZ-0019=3 HK-CALC-0001=0.1 HK-COM-0001=2 HK-COM-0002=0.1';
  static const String periodByPeriod = 'table,unit=,spec|HK-AGG-0001=0 HK-BIZ-0005=2 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-CALC-0001=0 HK-COM-0001=1 HK-COM-0002=0';
  static const String ageAgeBand = 'age,width=,open_from=|HK-AGG-0003=1 HK-AGG-0004=2 HK-AGG-0005=0 HK-AGG-0011=0';
  static const String ageByAgeBand = 'births,asof,width=,open_from=|HK-AGG-0003=2 HK-AGG-0004=3 HK-CALC-0001=0.1 HK-COM-0002=0.1';
  static const String histogramBins = 'values,spec|HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0012=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1';
  static const String histogramClassOf = 'value,width,start,right=|HK-AGG-0007=1 HK-BIZ-0008=0.1.2 HK-BIZ-0011=0.1.2 HK-COM-0001=3';
  static const String crossCrosstab = 'table,spec|HK-AGG-0001=0 HK-AGG-0009=1 HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1';
  static const String groupGroupBy = 'table,spec|HK-AGG-0001=0 HK-AGG-0009=1 HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1';
}
