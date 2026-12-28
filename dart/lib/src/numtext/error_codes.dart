// 数の書き方のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 数の書き方のエラー番号
abstract final class NumtextErrorCodes {
  /// 文字列が長すぎます
  static const String textTooLong = 'HK-NTEXT-0001';

  /// 「¥」と「円」が両方あります
  static const String currencyMarkConflict = 'HK-NTEXT-0002';

  /// 符号が 2 つ以上あります
  static const String tooManySigns = 'HK-NTEXT-0003';

  /// 数字として読めません
  static const String notANumber = 'HK-NTEXT-0004';

  /// 単位の順序が不正です
  static const String badUnitOrder = 'HK-NTEXT-0005';

  /// 桁数が多すぎます
  static const String tooManyDigits = 'HK-NTEXT-0006';

  /// 値が扱える範囲の外です
  static const String valueOutOfRange = 'HK-NTEXT-0007';

  /// 小数点以下の桁数が 0〜18 の外です
  static const String scaleOutOfRange = 'HK-NTEXT-0008';
}
