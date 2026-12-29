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

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class NumberErrorLook {
  static const String checkDigitsMyNumberCheckDigit = 'body|HK-NUM-0001=0';
  static const String checkDigitsCorporateNumberCheckDigit = 'body|HK-NUM-0001=0';
  static const String checkDigitsGtinCheckDigit = 'body|HK-NUM-0001=0 HK-NUM-0002=0';
  static const String checkDigitsLuhnCheckDigit = 'body|HK-NUM-0001=0';
  static const String phoneNumbersFormatPhone = 'input|HK-NUM-0004=0';
  static const String phoneNumbersFormatPostalCode = 'input|HK-NUM-0005=0';
  static const String publicCodesLocalGovernmentCodeCheckDigit = 'body|HK-NUM-0003=0';
  static const String publicCodesSchoolCodeCheckDigit = 'body|HK-NUM-0003=0';
  static const String publicCodesInsurerNumberCheckDigit = 'body|HK-NUM-0003=0';
}
