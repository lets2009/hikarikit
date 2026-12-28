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
