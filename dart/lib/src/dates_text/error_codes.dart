// 日付の読み書きのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 日付の読み書きのエラー番号
abstract final class DatesTextErrorCodes {
  /// 日付・年月の書き方が読み取れません
  static const String unreadable = 'HK-DTEXT-0001';

  /// 日付と曜日が合いません
  static const String weekdayMismatch = 'HK-DTEXT-0002';

  /// 表示形式の引用符が閉じていません
  static const String unclosedQuote = 'HK-DTEXT-0003';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class DatesTextErrorLook {
  static const String textParseDate = 'text|HK-COM-0002=0 HK-DTEXT-0001=0';
  static const String textFormatDate = 'date,pattern|HK-COM-0002=0 HK-DATE-0003=0';
  static const String textFormatRange = 'from,to,style=|HK-CALC-0007=0.1 HK-COM-0001=2 HK-COM-0002=0.1 HK-DATE-0003=0.1';
  static const String textParseYearMonth = 'text|HK-DTEXT-0001=0';
  static const String textFormatYearMonth = 'ym,style=|HK-CALC-0002=0 HK-COM-0001=1';
}
