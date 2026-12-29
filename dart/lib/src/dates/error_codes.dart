// 日付・暦のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 日付・暦のエラー番号
abstract final class DatesErrorCodes {
  /// 祝日の表にない年です
  static const String holidayYearOutOfRange = 'HK-DATE-0001';

  /// 日付が扱える範囲の外です
  static const String dateOutOfRange = 'HK-DATE-0002';

  /// 和暦で扱えない年です
  static const String warekiOutOfRange = 'HK-DATE-0003';

  /// その元号の期間にない日です
  static const String outsideEra = 'HK-DATE-0004';

  /// 和暦の年が不正です
  static const String badEraYear = 'HK-DATE-0005';

  /// 和暦として読めません
  static const String warekiUnreadable = 'HK-DATE-0006';

  /// 基準日が生年月日より前です
  static const String baseBeforeBirth = 'HK-DATE-0007';

  /// 営業日が見つかりません
  static const String noBusinessDay = 'HK-DATE-0008';

  /// 締め日・支払日の指定が不正です
  static const String badPaymentTerms = 'HK-DATE-0009';

  /// 何番目か、月の指定が不正です
  static const String badNthOrMonth = 'HK-DATE-0010';

  /// 年が 1〜9999 の外です
  static const String yearOutOfRange = 'HK-DATE-0011';

  /// その月に、指定した番目の営業日はありません
  static const String notEnoughBusinessDays = 'HK-DATE-0012';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class DatesErrorLook {
  static const String warekiFormat = 'date,style=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0003=0';
  static const String warekiParse = 'text|HK-DATE-0006=0';
  static const String holidaysNameOf = 'date|HK-COM-0002=0 HK-DATE-0001=0';
  static const String holidaysIsHoliday = 'date|HK-COM-0002=0 HK-DATE-0001=0';
  static const String businessCalendarIsBusinessDay = 'date|HK-COM-0002=0 HK-DATE-0001=0';
  static const String businessCalendarAddBusinessDays = 'date,n=|HK-COM-0002=0 HK-DATE-0001=0.1 HK-DATE-0002=0';
  static const String businessCalendarAdjust = 'date,mode=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0001=0';
  static const String businessCalendarCountBusinessDays = 'from,to|HK-COM-0002=0.1 HK-DATE-0001=0.1';
  static const String businessCalendarPaymentDate = 'date,closing_day=,months_after=,pay_day=,mode=|HK-COM-0001=4 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-DATE-0009=1.2.3';
  static const String businessCalendarNthBusinessDayOfMonth = 'year=,month=,n=|HK-DATE-0010=1.2 HK-DATE-0011=0 HK-DATE-0012=2';
  static const String agesAge = 'birth,on|HK-COM-0002=0.1 HK-DATE-0007=0.1';
  static const String agesSchoolEntryYear = 'birth|HK-COM-0002=0';
}
