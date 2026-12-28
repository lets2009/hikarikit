// 金額のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 金額のエラー番号
abstract final class MoneyErrorCodes {
  /// 金額が扱える範囲の外です
  static const String amountOutOfRange = 'HK-MONEY-0001';

  /// 税率が 0〜100 の外です
  static const String rateOutOfRange = 'HK-MONEY-0002';

  /// 割る数が 0 以下です
  static const String denominatorNotPositive = 'HK-MONEY-0003';

  /// 漢数字・大字にできる範囲の外です
  static const String kanjiOutOfRange = 'HK-MONEY-0004';

  /// 領収書の金額が扱える範囲の外です
  static const String receiptAmountOutOfRange = 'HK-MONEY-0005';

  /// 表の欄が整数ではありません
  static const String cellNotInteger = 'HK-MONEY-0006';
}
