// コード変換表のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// コード変換表のエラー番号
abstract final class CodemapErrorCodes {
  /// default が指定されていません
  static const String missingDefault = 'HK-CMAP-0001';

  /// 変換表の行が 2 列ありません
  static const String shortMapRow = 'HK-CMAP-0002';

  /// 変換表にないコードです
  static const String codeNotFound = 'HK-CMAP-0003';

  /// 同じコードに別のコードが対応しています
  static const String conflictingMapping = 'HK-CMAP-0004';

  /// 空のコードがあります
  static const String blankCodeInMap = 'HK-CMAP-0005';

  /// つなぐ相手がありません
  static const String unmatchedMiddle = 'HK-CMAP-0006';

  /// コードの一覧が多すぎます
  static const String listTooLong = 'HK-CMAP-0007';
}
