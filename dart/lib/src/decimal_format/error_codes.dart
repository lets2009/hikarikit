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
