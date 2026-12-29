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

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class MoneyErrorLook {
  static const String taxRound = 'numerator,denominator,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-MONEY-0003=1';
  static const String taxTaxOfNet = 'net,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1';
  static const String taxGrossOfNet = 'net,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1';
  static const String taxTaxInGross = 'gross,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1';
  static const String taxNetOfGross = 'gross,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1';
  static const String taxInvoice = 'lines,inclusive=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=0 HK-MONEY-0006=0';
  static const String kanjiNumbersToKanji = 'number|HK-MONEY-0004=0';
  static const String kanjiNumbersToDaiji = 'number|HK-MONEY-0004=0';
  static const String kanjiNumbersReceiptAmount = 'number|HK-MONEY-0005=0';
  static const String kanjiNumbersWithCommas = 'number|HK-COM-0005=0';
}
