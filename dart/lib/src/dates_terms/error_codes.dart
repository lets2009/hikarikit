// 締め・支払い・契約の期間のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 締め・支払い・契約の期間のエラー番号
abstract final class DatesTermsErrorCodes {
  /// 締め・支払い・期間・サイトの書き方が読み取れません
  static const String unreadable = 'HK-TERMS-0001';

  /// 一緒に使えない名前が書かれています
  static const String specKeyNotAllowed = 'HK-TERMS-0002';

  /// 締め日・支払日の日が範囲の外です
  static const String badClosingDay = 'HK-TERMS-0003';

  /// 期間・サイトの長さが不正です
  static const String badTermLength = 'HK-TERMS-0004';

  /// 期間・サイトが長すぎます
  static const String termTooLong = 'HK-TERMS-0005';

  /// 月度の名づけ方と締め日が合いません
  static const String namingClosingDay = 'HK-TERMS-0006';

  /// 月の一覧が 1,200 か月を超えます
  static const String tooManyMonths = 'HK-TERMS-0007';

  /// 回数・個数が不正です
  static const String badCount = 'HK-TERMS-0008';

  /// 更新の回数が 10,000 回を超えます
  static const String tooManyRenewals = 'HK-TERMS-0009';

  /// 調べる日が開始日より前です
  static const String onBeforeStart = 'HK-TERMS-0010';

  /// 金額が負です
  static const String negativeAmount = 'HK-TERMS-0011';

  /// 金額が 10^12 を超えます
  static const String amountTooLarge = 'HK-TERMS-0012';

  /// 開始と終了が同じ月ではありません
  static const String notSameMonth = 'HK-TERMS-0013';

  /// その月に営業日がありません
  static const String noBusinessDayInMonth = 'HK-TERMS-0014';

  /// 繰り返しの規則の種類か値が不正です
  static const String badRule = 'HK-TERMS-0015';

  /// 探す範囲が広すぎます
  static const String searchTooWide = 'HK-TERMS-0016';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class DatesTermsErrorLook {
  static const String termsParse = 'text|HK-TERMS-0001=0';
  static const String termsFormat = 'text|HK-BIZ-0005=0 HK-BIZ-0018=0 HK-TERMS-0001=0';
  static const String termsClosingDate = 'date,closing_day|HK-COM-0002=0 HK-COM-0005=1 HK-DATE-0002=0 HK-TERMS-0003=1';
  static const String termsClosingPeriod = 'date,closing_day|HK-COM-0002=0 HK-COM-0005=1 HK-DATE-0002=0 HK-TERMS-0003=1';
  static const String termsClosingDates = 'from_ym,to_ym,closing_day=|HK-CALC-0002=0.1 HK-TERMS-0003=2';
  static const String termsFiscalMonth = 'date,closing_day=,naming=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0003=1';
  static const String termsFiscalMonthRange = 'ym,closing_day=,naming=|HK-CALC-0002=0 HK-COM-0001=2 HK-TERMS-0003=1';
  static const String termsPaymentDate = 'date,terms,calendar,adjust=|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1';
  static const String termsPaymentDates = 'from_ym,to_ym,terms,calendar,adjust=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CALC-0002=0.1 HK-COM-0001=4 HK-TERMS-0001=2';
  static const String termsBillDueDate = 'date,site,calendar,adjust=|HK-CAL-0001=2 HK-CAL-0003=2 HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-TERMS-0001=1';
  static const String termsProrate = 'amount,from,to,basis=,mode=|HK-CALC-0007=1.2 HK-COM-0001=3.4 HK-COM-0002=1.2 HK-COM-0005=0 HK-TERMS-0011=0 HK-TERMS-0012=0 HK-TERMS-0013=1.2';
  static const String termsProrateBusiness = 'amount,from,to,calendar,mode=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-CALC-0007=1.2 HK-COM-0001=4 HK-COM-0002=1.2 HK-COM-0005=0 HK-TERMS-0011=0 HK-TERMS-0012=0 HK-TERMS-0013=1.2';
  static const String termsContractEnd = 'start,term,first_day=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1';
  static const String termsWarrantyEnd = 'delivery,term|HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1';
  static const String termsRenewalEnd = 'start,term,n=,first_day=|HK-COM-0001=3 HK-COM-0002=0 HK-DATE-0002=0 HK-TERMS-0001=1 HK-TERMS-0008=2 HK-TERMS-0009=2';
  static const String termsCurrentTerm = 'start,term,on,first_day=|HK-COM-0001=3 HK-COM-0002=0.2 HK-DATE-0002=2 HK-TERMS-0001=1 HK-TERMS-0009=0.2 HK-TERMS-0010=0.2';
  static const String termsNoticeDeadline = 'base,notice,end_mode=,calendar,adjust=|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-COM-0001=2.4 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-TERMS-0001=1';
  static const String termsRecurNext = 'rule,anchor,from,n=,calendar|HK-BIZ-0005=0 HK-BIZ-0014=3 HK-BIZ-0017=0 HK-BIZ-0018=0 HK-CAL-0001=4 HK-CAL-0003=4 HK-COM-0002=1.2 HK-DATE-0001=1.2 HK-DATE-0002=1.2 HK-TERMS-0008=3 HK-TERMS-0015=0';
}
