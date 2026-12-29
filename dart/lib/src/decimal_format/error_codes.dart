// 10 進の形式（パック・ゾーン）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 10 進の形式（パック・ゾーン）のエラー番号
abstract final class DecimalFormatErrorCodes {
  /// 桁数が 1〜18 の外です
  static const String badDigitCount = 'HK-DEC-0001';

  /// 値が桁数に入りません
  static const String digitsOverflow = 'HK-DEC-0002';

  /// データが空です
  static const String emptyData = 'HK-DEC-0003';

  /// 桁の部分が読めません
  static const String badDigitByte = 'HK-DEC-0004';

  /// 符号が読めません
  static const String badSign = 'HK-DEC-0005';

  /// バイト数が多すぎます
  static const String tooManyBytes = 'HK-DEC-0006';

  /// 18 桁を超えます
  static const String valueTooManyDigits = 'HK-DEC-0007';

  /// バイト数が桁数と合いません
  static const String byteLengthMismatch = 'HK-DEC-0008';

  /// 値が PICTURE の桁数に収まりません
  static const String pictureOverflow = 'HK-DEC-0009';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class DecimalFormatErrorLook {
  static const String packedEncode = 'value,digits=,signed=,positive_sign=,overflow=|HK-COM-0001=3.4 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0';
  static const String packedDecode = 'data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0';
  static const String packedIsValid = 'data,style=,signed=|HK-COM-0001=1';
  static const String zonedEncode = 'value,digits=,signed=,style=,positive_sign=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0';
  static const String zonedDecode = 'data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0';
  static const String zonedIsValid = 'data,style=,signed=|HK-COM-0001=1';
  static const String binarySize = 'digits=,table=|HK-COM-0001=1 HK-DEC-0001=0';
  static const String binaryEncode = 'value,digits=,signed=,endian=,table=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0';
  static const String binaryDecode = 'data,digits=,signed=,endian=,table=,check=|HK-COM-0001=3.4 HK-DEC-0001=1 HK-DEC-0008=0';
}
