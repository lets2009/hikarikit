// 共通のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 共通のエラー番号
abstract final class ComErrorCodes {
  /// 区分の番号が表にありません
  static const String badEnum = 'HK-COM-0001';

  /// 存在しない日付です
  static const String noSuchDate = 'HK-COM-0002';

  /// 64 ビットの最小値は使えません
  static const String int64Min = 'HK-COM-0005';
}
