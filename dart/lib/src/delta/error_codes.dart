// 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 差分の抽出のエラー番号
abstract final class DeltaErrorCodes {
  /// 比べる列がキーの列と重なっています
  static const String colsOverlapKey = 'HK-DELTA-0001';

  /// 同じキーの行があります
  static const String duplicateKey = 'HK-DELTA-0002';
}
