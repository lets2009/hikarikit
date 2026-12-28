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
