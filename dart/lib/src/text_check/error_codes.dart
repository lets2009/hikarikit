// 文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 文字の検査のエラー番号
abstract final class TextCheckErrorCodes {
  /// flags の値が範囲の外です
  static const String badFlags = 'HK-TCHK-0001';

  /// 1 文字ではありません
  static const String notOneChar = 'HK-TCHK-0002';

  /// 水準が 1・2 以外です
  static const String badLevel = 'HK-TCHK-0003';

  /// 郵便番号の形ではありません
  static const String badPostalFormat = 'HK-TCHK-0004';
}
