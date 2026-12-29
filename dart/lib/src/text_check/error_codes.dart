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

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class TextCheckErrorLook {
  static const String kindIsZenkakuKana = 'input,flags=|HK-TCHK-0001=1';
  static const String kindIsHankakuKana = 'input,flags=|HK-TCHK-0001=1';
  static const String kindIsHiragana = 'input,flags=|HK-TCHK-0001=1';
  static const String kindIsAlnum = 'input,width=|HK-COM-0001=1';
  static const String kindIsDigits = 'input,width=|HK-COM-0001=1';
  static const String kindJisLevel = 'char|HK-TCHK-0002=0';
  static const String kindIsJisX0208 = 'input,max_level=,single_byte=|HK-TCHK-0003=1';
  static const String kindFindControl = 'input,flags=|HK-TCHK-0001=1';
  static const String kindIsPostalCode = 'input,style=|HK-COM-0001=1';
  static const String kindFormatPostalCode = 'input,hyphen=|HK-TCHK-0004=0';
  static const String kindIsKanaName = 'input,kind=,sep=|HK-COM-0001=1.2';
  static const String cleanTrim = 'input,scope=,mode=|HK-COM-0001=1.2';
  static const String cleanSqueezeSpaces = 'input,scope=,keep=|HK-COM-0001=1.2';
  static const String cleanNormalizeNewline = 'input,style=|HK-COM-0001=1';
  static const String cleanRemoveControl = 'input,flags=|HK-TCHK-0001=1';
}
