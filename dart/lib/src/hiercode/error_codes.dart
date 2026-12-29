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

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class HiercodeErrorLook {
  static const String codeValidate = 'code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0003=1';
  static const String codeLevel = 'code,spec|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0 HK-HCODE-0007=0';
  static const String codeSegments = 'code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0 HK-HCODE-0008=0';
  static const String codeJoin = 'segments,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0006=0 HK-HCODE-0007=0';
  static const String codeParent = 'code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0';
  static const String codeAncestors = 'code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0 HK-HCODE-0008=0';
  static const String codeIsAncestor = 'a,b,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-HCODE-0001=2 HK-HCODE-0004=0.1 HK-HCODE-0005=0.1.2 HK-HCODE-0006=1 HK-HCODE-0007=0.1';
  static const String codeSort = 'codes,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=1 HK-HCODE-0006=0 HK-HCODE-0007=0';
  static const String codeToTable = 'codes,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0';
  static const String codeFromTable = 'table,spec|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-TREE-0001=0 HK-TREE-0002=0';
  static const String codeNextSibling = 'codes,parent,spec,fill=|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-COM-0001=3 HK-HCODE-0001=2 HK-HCODE-0004=0 HK-HCODE-0005=2 HK-HCODE-0006=0.1 HK-HCODE-0007=0.1';
}
