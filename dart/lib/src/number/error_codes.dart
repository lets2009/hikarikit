// 番号のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 番号のエラー番号
abstract final class NumberErrorCodes {
  /// 検査用数字の元の桁が不正です
  static const String badDigits = 'HK-NUM-0001';

  /// GTIN の桁数が不正です
  static const String badGtinLength = 'HK-NUM-0002';

  /// 公的コードの元の桁が不正です
  static const String badPublicCodeBody = 'HK-NUM-0003';

  /// 電話番号として整形できません
  static const String cannotFormatPhone = 'HK-NUM-0004';

  /// 郵便番号として整形できません
  static const String cannotFormatPostal = 'HK-NUM-0005';
}
