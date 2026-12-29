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

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class CodemapErrorLook {
  static const String mapNormalizeKey = 'code,fold=|HK-COM-0001=1';
  static const String mapApply = 'code,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1 HK-CMAP-0003=0.1.2';
  static const String mapApplyAll = 'codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1 HK-CMAP-0003=2 HK-CMAP-0004=1';
  static const String mapApplyColumn = 'table,col=,map,options|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-CMAP-0002=2 HK-CMAP-0003=3 HK-MIG-0003=1 HK-MIG-0004=1';
  static const String mapCheck = 'map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0';
  static const String mapFindCycles = 'map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0';
  static const String mapManyToOne = 'map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0';
  static const String mapOneToMany = 'map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0';
  static const String mapInvert = 'map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0 HK-CMAP-0005=0';
  static const String mapUnmapped = 'codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1';
  static const String mapUnused = 'codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1';
  static const String mapCompose = 'a,b,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=0.1 HK-CMAP-0006=0';
}
