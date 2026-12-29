// 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 差分の抽出のエラー番号
abstract final class DeltaErrorCodes {
  /// 比べる列がキーの列と重なっています
  static const String colsOverlapKey = 'HK-DELTA-0001';

  /// 同じキーの行があります
  static const String duplicateKey = 'HK-DELTA-0002';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class DeltaErrorLook {
  static const String diffDiff = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
  static const String diffAdded = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
  static const String diffDeleted = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
  static const String diffChangedRows = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
  static const String diffSummary = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
  static const String diffChangedColumns = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
  static const String diffIsSame = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
}
