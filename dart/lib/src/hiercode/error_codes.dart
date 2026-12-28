// 階層コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 階層コードのエラー番号
abstract final class HiercodeErrorCodes {
  /// 段の桁数の指定が不正です
  static const String badWidths = 'HK-HCODE-0001';

  /// 区切り文字の指定が不正です
  static const String badSep = 'HK-HCODE-0002';

  /// 使う文字の指定が不正です
  static const String badChars = 'HK-HCODE-0003';

  /// コードが空です
  static const String codeEmpty = 'HK-HCODE-0004';

  /// コードの長さが不正です
  static const String badCodeLength = 'HK-HCODE-0005';

  /// 段の数が不正です
  static const String badLevelCount = 'HK-HCODE-0006';

  /// 段の書き方が不正です
  static const String badSegment = 'HK-HCODE-0007';

  /// 段が 0 です
  static const String zeroSegment = 'HK-HCODE-0008';

  /// 段の数が多すぎます
  static const String tooManyLevels = 'HK-HCODE-0009';

  /// 段の桁数に入りません
  static const String segmentOverflow = 'HK-HCODE-0010';
}
