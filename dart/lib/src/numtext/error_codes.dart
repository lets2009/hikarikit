// 数の書き方のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 数の書き方のエラー番号
abstract final class NumtextErrorCodes {
  /// 文字列が長すぎます
  static const String textTooLong = 'HK-NTEXT-0001';

  /// 「¥」と「円」が両方あります
  static const String currencyMarkConflict = 'HK-NTEXT-0002';

  /// 符号が 2 つ以上あります
  static const String tooManySigns = 'HK-NTEXT-0003';

  /// 数字として読めません
  static const String notANumber = 'HK-NTEXT-0004';

  /// 単位の順序が不正です
  static const String badUnitOrder = 'HK-NTEXT-0005';

  /// 桁数が多すぎます
  static const String tooManyDigits = 'HK-NTEXT-0006';

  /// 値が扱える範囲の外です
  static const String valueOutOfRange = 'HK-NTEXT-0007';

  /// 小数点以下の桁数が 0〜18 の外です
  static const String scaleOutOfRange = 'HK-NTEXT-0008';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class NumtextErrorLook {
  static const String parseAmount = 'text,rounding=|HK-COM-0001=1 HK-NTEXT-0001=0 HK-NTEXT-0004=0 HK-NTEXT-0006=0';
  static const String parseFixed = 'text,scale=,rounding=|HK-BIZ-0016=1 HK-COM-0001=2 HK-NTEXT-0001=0 HK-NTEXT-0004=0 HK-NTEXT-0006=0';
  static const String kanjiParse = 'text|HK-NTEXT-0001=0 HK-NTEXT-0004=0';
  static const String kanjiToPositional = 'number|HK-COM-0005=0 HK-NTEXT-0007=0';
  static const String formatFixed = 'value,scale=,comma=|HK-COM-0005=0 HK-NTEXT-0008=1';
  static const String formatNegative = 'amount,style=|HK-COM-0001=1 HK-COM-0005=0';
  static const String formatManOku = 'amount,style=|HK-COM-0001=1 HK-COM-0005=0 HK-NTEXT-0007=0';
  static const String formatToUnit = 'amount,unit=,scale=,rounding=|HK-BIZ-0016=2 HK-COM-0001=1.3 HK-COM-0005=0 HK-NTEXT-0007=0';
  static const String formatFromUnit = 'value,scale=,unit=,rounding=|HK-BIZ-0016=1 HK-COM-0001=2.3 HK-COM-0005=0 HK-NTEXT-0007=0';
  static const String fixedRescale = 'value,from_scale=,to_scale=,rounding=|HK-COM-0001=3 HK-COM-0005=0 HK-NTEXT-0007=0 HK-NTEXT-0008=1.2';
}
