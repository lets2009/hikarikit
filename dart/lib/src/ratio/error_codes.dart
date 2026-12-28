// 比率・伸び率のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 比率・伸び率のエラー番号
abstract final class RatioErrorCodes {
  /// 負の値は使えません
  static const String negativeValue = 'HK-RATIO-0001';

  /// 2 つの一覧の件数が違います
  static const String countMismatch = 'HK-RATIO-0002';

  /// 表の行の列が足りません
  static const String rowTooShort = 'HK-RATIO-0003';

  /// 期の書き方が正しくありません
  static const String badPeriodText = 'HK-RATIO-0004';

  /// 期の月が 1〜12 の外です
  static const String badPeriodMonth = 'HK-RATIO-0005';

  /// 期の書き方がそろっていません
  static const String periodStyleMixed = 'HK-RATIO-0006';

  /// 同じ期が 2 回あります
  static const String duplicatePeriod = 'HK-RATIO-0007';

  /// 遡る期数が 1〜1200 の外です
  static const String badLag = 'HK-RATIO-0008';

  /// 移動平均の窓が 1〜100000 の外です
  static const String badWindow = 'HK-RATIO-0009';

  /// 基準の位置が正しくありません
  static const String badBasePosition = 'HK-RATIO-0010';

  /// 0000 年は扱えません
  static const String yearZero = 'HK-RATIO-0011';
}
