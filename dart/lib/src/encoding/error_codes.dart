// 文字コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 文字コードのエラー番号
abstract final class EncodingErrorCodes {
  /// 置き換え表の書き方が不正です
  static const String badReplaceTable = 'HK-ENC-0001';

  /// 表の項目が多すぎます
  static const String tableTooLarge = 'HK-ENC-0002';

  /// UTF-8 として読めないバイトがあります
  static const String badUtf8 = 'HK-ENC-0003';

  /// UTF-16 として読めないバイトがあります
  static const String badUtf16 = 'HK-ENC-0004';

  /// 先頭に BOM がありません
  static const String noBom = 'HK-ENC-0005';

  /// 変換できない文字があります
  static const String charNotConvertible = 'HK-ENC-0006';

  /// 読めないバイトがあります
  static const String badBytes = 'HK-ENC-0007';

  /// 変換表の書き方が不正です
  static const String badConversionTable = 'HK-ENC-0008';
}
