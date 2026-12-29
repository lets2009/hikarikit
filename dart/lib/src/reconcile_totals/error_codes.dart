// 移行の照合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 移行の照合のエラー番号
abstract final class ReconcileTotalsErrorCodes {
  /// 空のセルがあります
  static const String blankNumber = 'HK-RECON-0001';

  /// コントロールトータルの指定が不正です
  static const String badControlSpec = 'HK-RECON-0002';

  /// 行の列数が多すぎます
  static const String rowTooWide = 'HK-RECON-0003';

  /// コントロールトータルの列が数字ではありません
  static const String badTotalColumn = 'HK-RECON-0004';

  /// 区間の行数が 1 未満です
  static const String badBlockSize = 'HK-RECON-0005';

  /// 区間の行数が多すぎます
  static const String blockSizeTooLarge = 'HK-RECON-0006';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class ReconcileTotalsErrorLook {
  static const String totalColumnHash = 'table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0';
  static const String totalColumnHashOrdered = 'table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0';
  static const String totalRowHash = 'cells,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1';
  static const String totalTableHash = 'table,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1';
  static const String totalTableHashOrdered = 'table,options|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-MIG-0001=1 HK-MIG-0007=0 HK-MIG-0025=0';
  static const String totalColumnSum = 'table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0.2';
  static const String totalGroupTotals = 'table,key=,value,options|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-MIG-0003=1.2 HK-MIG-0004=1.2 HK-MIG-0007=0 HK-MIG-0025=0';
  static const String totalControlTotals = 'table,spec,options|HK-BIZ-0005=2 HK-BIZ-0017=1.2 HK-BIZ-0018=1.2 HK-MIG-0025=0.2 HK-RECON-0002=1';
  static const String totalCompareTotals = 'before,after|HK-RECON-0004=0.1';
  static const String totalUnmatchedRows = 'before,after,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2';
  static const String totalBlockHashes = 'table,size=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0001=2 HK-RECON-0005=1 HK-RECON-0006=1';
}
