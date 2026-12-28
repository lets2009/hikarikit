// 共通の部品のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 共通の部品のエラー番号
abstract final class BizcoreErrorCodes {
  /// 答えが 64 ビットの整数に入りません
  static const String int64Overflow = 'HK-BIZ-0001';

  /// 割る数が 0 以下です
  static const String badDivisor = 'HK-BIZ-0002';

  /// 答えが扱える範囲の外です
  static const String answerOutOfRange = 'HK-BIZ-0003';

  /// 負の数の平方根は求められません
  static const String negativeSqrt = 'HK-BIZ-0004';

  /// 整数として読めません
  static const String notInteger = 'HK-BIZ-0005';

  /// 整数が決められた範囲の外です
  static const String integerNotAllowed = 'HK-BIZ-0006';

  /// 整数が大きすぎます
  static const String integerTooLarge = 'HK-BIZ-0007';

  /// 小数として読めません
  static const String notDecimal = 'HK-BIZ-0008';

  /// 小数点以下の桁が多すぎます
  static const String tooManyDecimals = 'HK-BIZ-0009';

  /// 整数部の桁が多すぎます
  static const String tooManyIntDigits = 'HK-BIZ-0010';

  /// 小数の桁が多すぎます
  static const String decimalTooLong = 'HK-BIZ-0011';

  /// spec の小数の指定が不正です
  static const String badDecimalSpec = 'HK-BIZ-0012';

  /// 値が大きすぎます
  static const String valueTooLarge = 'HK-BIZ-0013';

  /// 件数が多すぎます
  static const String tooManyItems = 'HK-BIZ-0014';

  /// 表の行が多すぎます
  static const String tooManyRows = 'HK-BIZ-0015';

  /// 小数点以下の桁数の指定が 0〜9 の外です
  static const String badDigits = 'HK-BIZ-0016';

  /// spec の書き方が不正です
  static const String specSyntax = 'HK-BIZ-0017';

  /// spec の名前が不正です
  static const String specUnknownName = 'HK-BIZ-0018';

  /// spec に必要な名前がありません
  static const String specMissingName = 'HK-BIZ-0019';
}
