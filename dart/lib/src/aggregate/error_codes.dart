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
