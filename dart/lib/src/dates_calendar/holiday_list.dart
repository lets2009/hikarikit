import '../dates_calc/core.dart';
import '../dates/error_codes.dart';
import '../dates_calc/error_codes.dart';
import '../com_error_detail.dart';
import 'error_codes.dart' show DatesCalendarErrorLook;

/// 祝日の一覧（関数 id `dates.holidays.list_year`・`list_range`・`next_holiday`）。1955〜2099 年だけ（外は RANGE）。
abstract final class HolidayList {
  static List<List<String>> _rows(int a, int b) {
    final out = <List<String>>[];
    for (var n = a; n <= b; n++) {
      final h = DatesCore.holidayName(n);
      if (h != null) {
        out.add([DatesCore.fmtDate(n), h]);
        if (out.length > DatesCore.listLimit) throw DatesCore.rangeError('日付が範囲外です', DatesCalcErrorCodes.listTooLong);
      }
    }
    return out;
  }

  static void _needHolidayYear(int y) {
    if (y < DatesCore.holMin || y > DatesCore.holMax) throw DatesCore.rangeError('日付が範囲外です', DatesErrorCodes.holidayYearOutOfRange);
  }

  /// その年の祝日の表 `[[YYYY-MM-DD, 名前], ...]`（振替休日・国民の休日を含む）。
  static List<List<String>> listYear(int year) {
    try {
      return _origListYear(year);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.holidaysListYear, [year]);
      rethrow;
    }
  }

  static List<List<String>> _origListYear(int year) {
    _needHolidayYear(year);
    return _rows(DatesCore.toOrd(year, 1, 1), DatesCore.toOrd(year, 12, 31));
  }

  /// 期間（両端を含む）の祝日の表。
  static List<List<String>> listRange(Ymd from, Ymd to) {
    try {
      return _origListRange(from, to);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.holidaysListRange, [lookDate(from), lookDate(to)]);
      rethrow;
    }
  }

  static List<List<String>> _origListRange(Ymd from, Ymd to) {
    final a = DatesCore.ordOf(from), b = DatesCore.ordOf(to);
    _needHolidayYear(DatesCore.fromOrd(a).$1);
    _needHolidayYear(DatesCore.fromOrd(b).$1);
    return _rows(a, b);
  }

  /// その日より後の最初の祝日（`[YYYY-MM-DD, 名前]`）。2099 年を超えるなら RANGE。
  static List<String> nextHoliday(Ymd date) {
    try {
      return _origNextHoliday(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.holidaysNextHoliday, [lookDate(date)]);
      rethrow;
    }
  }

  static List<String> _origNextHoliday(Ymd date) {
    final n = DatesCore.ordOf(date);
    _needHolidayYear(DatesCore.fromOrd(n).$1);
    final last = DatesCore.toOrd(DatesCore.holMax, 12, 31);
    for (var c = n + 1; c <= last; c++) {
      final h = DatesCore.holidayName(c);
      if (h != null) return [DatesCore.fmtDate(c), h];
    }
    throw DatesCore.rangeError('日付が範囲外です', DatesErrorCodes.holidayYearOutOfRange);
  }
}
