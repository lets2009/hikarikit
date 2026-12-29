// 会社のカレンダーのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 会社のカレンダーのエラー番号
abstract final class DatesCalendarErrorCodes {
  /// 定義の項目の名前が不正です
  static const String unknownOrDuplicateName = 'HK-CAL-0001';

  /// 定義の項目に「=」がありません
  static const String missingEquals = 'HK-CAL-0002';

  /// base か holiday の値が不正です
  static const String badBaseOrHoliday = 'HK-CAL-0003';

  /// 毎週・第何曜日の指定が不正です
  static const String badWeeklyOrNth = 'HK-CAL-0004';

  /// 毎年の休みの日付が不正です
  static const String badYearlyItem = 'HK-CAL-0005';

  /// dates・work の日付の指定が不正です
  static const String badDateItem = 'HK-CAL-0006';

  /// 営業時間の指定が不正です
  static const String badHours = 'HK-CAL-0007';

  /// 日時が YYYY-MM-DD HH:MM の形ではありません
  static const String badDatetime = 'HK-CAL-0008';

  /// 分に負の数は渡せません
  static const String negativeMinutes = 'HK-CAL-0009';

  /// 3,700 日探しても営業日がありません
  static const String noBusinessDayInLimit = 'HK-CAL-0010';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class DatesCalendarErrorLook {
  static const String calendarNormalize = 'calendar|HK-CAL-0001=0 HK-CAL-0004=0';
  static const String calendarIsBusinessDay = 'date,calendar|HK-CAL-0001=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0';
  static const String calendarClosedReason = 'date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0006=1 HK-COM-0002=0 HK-DATE-0001=0';
  static const String calendarNextBusinessDay = 'date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0';
  static const String calendarPrevBusinessDay = 'date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0';
  static const String calendarAddBusinessDays = 'date,n=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0002=0 HK-DATE-0001=0.1 HK-DATE-0002=0';
  static const String calendarAdjust = 'date,mode=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0001=0';
  static const String calendarCountBusinessDays = 'from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0002=0.1 HK-DATE-0001=0.1';
  static const String calendarListBusinessDays = 'from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0009=0.1 HK-COM-0002=0.1 HK-DATE-0001=0';
  static const String calendarListClosedDays = 'from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0009=0.1 HK-COM-0002=0.1 HK-DATE-0001=0';
  static const String calendarBusinessDaysInMonth = 'year=,month=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0003=1 HK-DATE-0011=0';
  static const String calendarNthBusinessDay = 'year=,month=,n=,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-CALC-0003=1 HK-DATE-0010=2 HK-DATE-0011=0 HK-DATE-0012=2';
  static const String calendarLastBusinessDay = 'year=,month=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0003=1 HK-DATE-0011=0';
  static const String calendarAddBusinessMinutes = 'datetime,minutes=,hours,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0007=2 HK-CAL-0008=0 HK-CAL-0009=1 HK-CALC-0001=0 HK-DATE-0001=1';
  static const String calendarBusinessMinutesBetween = 'from,to,hours,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0007=2 HK-CAL-0008=0.1 HK-CALC-0001=0.1';
  static const String holidaysListYear = 'year=|HK-DATE-0001=0';
  static const String holidaysListRange = 'from,to|HK-COM-0002=0.1 HK-DATE-0001=0.1';
  static const String holidaysNextHoliday = 'date|HK-COM-0002=0 HK-DATE-0001=0';
}
