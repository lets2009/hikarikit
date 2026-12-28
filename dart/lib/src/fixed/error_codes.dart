// 固定長のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 固定長のエラー番号
abstract final class FixedErrorCodes {
  /// CP932 に無い文字があります
  static const String charNotInCp932 = 'HK-FIXED-0001';

  /// 幅が小さすぎます
  static const String badWidth = 'HK-FIXED-0002';

  /// 幅が大きすぎます
  static const String widthTooLarge = 'HK-FIXED-0003';

  /// 埋め文字が 1 文字ではありません
  static const String badFillLength = 'HK-FIXED-0004';

  /// 埋め文字が CP932 に無い文字です
  static const String fillNotInCp932 = 'HK-FIXED-0005';

  /// 値が幅・項目の長さを超えています
  static const String valueTooLong = 'HK-FIXED-0006';

  /// 数の桁があふれます
  static const String digitsOverflow = 'HK-FIXED-0007';

  /// 負の数は書けません
  static const String negativeNotAllowed = 'HK-FIXED-0008';

  /// 項目の定義が空です
  static const String specEmpty = 'HK-FIXED-0009';

  /// 項目が多すぎます
  static const String tooManyFields = 'HK-FIXED-0010';

  /// 項目の定義が不正です
  static const String badFieldDefinition = 'HK-FIXED-0011';

  /// レコードが長すぎます
  static const String recordTooLong = 'HK-FIXED-0012';

  /// CP932 として読めません
  static const String badCp932Bytes = 'HK-FIXED-0013';

  /// 項目の中身が種類と合いません
  static const String fieldKindMismatch = 'HK-FIXED-0014';

  /// 数字の項目が数字ではありません
  static const String notANumber = 'HK-FIXED-0015';

  /// レコードの長さが定義と違います
  static const String recordLengthMismatch = 'HK-FIXED-0016';

  /// 値が項目の種類に合いません
  static const String valueKindMismatch = 'HK-FIXED-0017';

  /// 数字の項目の値が数字ではありません
  static const String valueNotANumber = 'HK-FIXED-0018';

  /// 項目の名前が定義と合いません
  static const String fieldNameMismatch = 'HK-FIXED-0019';
}
