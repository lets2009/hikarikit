// 按分・単価のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 按分・単価のエラー番号
abstract final class AllocateErrorCodes {
  /// 数量の小数点以下が 3 桁を超えています
  static const String qtyTooManyDecimals = 'HK-ALLOC-0001';

  /// 負の値は使えません
  static const String negativeValue = 'HK-ALLOC-0002';

  /// 数量が 0 以下です
  static const String qtyNotPositive = 'HK-ALLOC-0003';

  /// 金額が 0 以上の整数ではありません
  static const String amountNotNonnegInteger = 'HK-ALLOC-0004';

  /// 表が空です
  static const String tableEmpty = 'HK-ALLOC-0005';

  /// 受払の行の形が正しくありません
  static const String badLedgerRow = 'HK-ALLOC-0006';

  /// 加重平均の件数・桁数が正しくありません
  static const String weightedArgsInvalid = 'HK-ALLOC-0007';

  /// 数量の合計が 0 です
  static const String qtyTotalZero = 'HK-ALLOC-0008';

  /// 平均単価の桁数が 0〜6 の外です
  static const String priceScaleOutOfRange = 'HK-ALLOC-0009';

  /// 払出が在庫より多いです
  static const String issueMoreThanStock = 'HK-ALLOC-0010';

  /// 払出数量が正しくありません
  static const String issueQtyInvalid = 'HK-ALLOC-0011';

  /// 値引きの率が 100 を超えています
  static const String discountRateOver100 = 'HK-ALLOC-0012';

  /// 値引きの額が正しくありません
  static const String discountAmountInvalid = 'HK-ALLOC-0013';

  /// 利益率（または桁数）が正しくありません
  static const String marginInvalid = 'HK-ALLOC-0014';

  /// 値入率（または桁数）が正しくありません
  static const String markupInvalid = 'HK-ALLOC-0015';

  /// 重みが正しくありません
  static const String weightsInvalid = 'HK-ALLOC-0016';

  /// 人数が 1 より小さいです
  static const String peopleLessThan1 = 'HK-ALLOC-0017';

  /// 明細・値引きが正しくありません
  static const String linesDiscountInvalid = 'HK-ALLOC-0018';

  /// 明細・税率が正しくありません
  static const String linesTaxInvalid = 'HK-ALLOC-0019';

  /// 金額が扱える範囲の外です
  static const String amountOutOfRange = 'HK-ALLOC-0020';

  /// 結果が扱える範囲の外です
  static const String resultOutOfRange = 'HK-ALLOC-0021';

  /// 在庫の数量・金額が扱える範囲の外です
  static const String stockOutOfRange = 'HK-ALLOC-0022';

  /// 合計が扱える範囲の外です
  static const String sumOutOfRange = 'HK-ALLOC-0023';

  /// 調整した値が負になります
  static const String adjustedNegative = 'HK-ALLOC-0024';

  /// 人数が多すぎます
  static const String peopleTooMany = 'HK-ALLOC-0025';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class AllocateErrorLook {
  static const String splitByRatio = 'total,weights,remainder=|HK-ALLOC-0016=1 HK-ALLOC-0020=0 HK-COM-0001=2 HK-COM-0005=0';
  static const String splitEqual = 'total,n=,remainder=|HK-ALLOC-0017=1 HK-ALLOC-0020=0 HK-ALLOC-0025=1 HK-COM-0001=2 HK-COM-0005=0';
  static const String splitDiscount = 'amounts,discount,remainder=|HK-ALLOC-0018=0.1 HK-COM-0001=2 HK-COM-0005=1';
  static const String splitTaxToLines = 'nets,rate=,rounding=,remainder=|HK-ALLOC-0019=0.1 HK-COM-0001=2.3';
  static const String priceLineTotal = 'unit_price,quantity,rounding=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-COM-0001=2';
  static const String priceApplyRate = 'amount,rate,rounding=|HK-ALLOC-0002=1 HK-ALLOC-0020=0 HK-BIZ-0008=1 HK-BIZ-0011=1 HK-COM-0001=2 HK-COM-0005=0';
  static const String priceDiscount = 'amount,kind=,value,rounding=|HK-ALLOC-0002=0.2 HK-ALLOC-0013=0.2 HK-ALLOC-0020=0 HK-BIZ-0008=2 HK-BIZ-0011=2 HK-COM-0001=1.3 HK-COM-0005=0';
  static const String priceMarginToMarkup = 'margin,scale=,rounding=|HK-ALLOC-0014=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2';
  static const String priceMarkupToMargin = 'markup,scale=,rounding=|HK-ALLOC-0015=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2';
  static const String pricePriceFromCost = 'cost,kind=,percent,rounding=|HK-ALLOC-0002=0 HK-ALLOC-0020=0 HK-BIZ-0008=2 HK-BIZ-0011=2 HK-COM-0001=1.3 HK-COM-0005=0';
  static const String averageWeighted = 'prices,quantities,scale=,rounding=|HK-ALLOC-0002=0.1 HK-ALLOC-0007=0.1.2 HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-COM-0001=3';
  static const String averageMoving = 'rows,price_scale=,rounding=|HK-ALLOC-0002=0 HK-ALLOC-0004=0 HK-ALLOC-0005=0 HK-ALLOC-0006=0 HK-ALLOC-0009=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2';
  static const String averageTotal = 'rows,issue_qty,price_scale=,rounding=|HK-ALLOC-0002=0 HK-ALLOC-0004=0 HK-ALLOC-0005=0 HK-ALLOC-0006=0 HK-ALLOC-0009=2 HK-ALLOC-0010=1 HK-ALLOC-0011=1 HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-COM-0001=3';
}
