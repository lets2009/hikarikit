// CSV・TSVのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// CSV・TSVのエラー番号
abstract final class CsvErrorCodes {
  /// 引用符が閉じていません
  static const String unclosedQuote = 'HK-CSV-0001';

  /// 閉じ引用符のあとに余計な文字があります
  static const String textAfterQuote = 'HK-CSV-0002';

  /// 行が多すぎます
  static const String tooManyRecords = 'HK-CSV-0003';

  /// 1 件ではありません
  static const String notOneRecord = 'HK-CSV-0004';

  /// 1 行ではありません
  static const String notOneRow = 'HK-CSV-0005';

  /// flags が 0〜3 の外です
  static const String badFlags = 'HK-CSV-0006';

  /// 項目の数が負です
  static const String negativeColumnCount = 'HK-CSV-0007';

  /// 行・列が 1 より小さいです
  static const String rowColTooSmall = 'HK-CSV-0008';

  /// 列が XFD（16384 列目）を超えています
  static const String columnBeyondXfd = 'HK-CSV-0009';

  /// 列名の書き方が不正です
  static const String badColumnName = 'HK-CSV-0010';

  /// 列番号が 1 より小さいです
  static const String columnNumberTooSmall = 'HK-CSV-0011';

  /// 行番号が不正です
  static const String badRowNumber = 'HK-CSV-0012';

  /// 行が 1048576 を超えています
  static const String rowBeyondLimit = 'HK-CSV-0013';

  /// 範囲の書き方が不正です
  static const String badRange = 'HK-CSV-0014';
}
