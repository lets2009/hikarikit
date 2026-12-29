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

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class EncodingErrorLook {
  static const String convertApplyReplaceTable = 'input,map|HK-ENC-0001=1';
  static const String utf8Decode = 'data|HK-ENC-0003=0';
  static const String utf16Encode = 'input,endian=,bom=|HK-COM-0001=1';
  static const String utf16Decode = 'data,endian=|HK-COM-0001=1 HK-ENC-0004=0 HK-ENC-0005=0';
  static const String cp932Encode = 'input,on_error=,map|HK-COM-0001=1 HK-ENC-0001=2 HK-ENC-0006=0';
  static const String cp932FindUnconvertible = 'input,map|HK-ENC-0001=1';
  static const String cp932Decode = 'data,on_error=|HK-COM-0001=1 HK-ENC-0007=0';
  static const String ebcdicEncode = 'input,ccsid=,on_error=|HK-COM-0001=1.2 HK-ENC-0006=0';
  static const String ebcdicDecode = 'data,ccsid=,on_error=|HK-COM-0001=1.2';
  static const String ebcdicFindUnconvertible = 'input,ccsid=|HK-COM-0001=1';
  static const String ebcdicIsValid = 'data,ccsid=|HK-COM-0001=1';
  static const String customCheckTable = 'table|HK-ENC-0008=0';
  static const String customEncode = 'input,table,on_error=|HK-COM-0001=2 HK-ENC-0008=1';
  static const String customDecode = 'data,table,on_error=|HK-COM-0001=2 HK-ENC-0007=0.1 HK-ENC-0008=1';
}
