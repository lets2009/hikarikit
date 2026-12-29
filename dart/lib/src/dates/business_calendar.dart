import 'adjust.dart';
import 'holidays.dart';
import 'hikarikit_date_exception.dart';
import 'ymd.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 営業日のカレンダー。変更できない。
///
/// ```dart
/// final cal = BusinessCalendar.standard; // 土日祝休み
/// final company = BusinessCalendar.government // ＋年末年始
///     .withClosedDays([Ymd(2026, 8, 13)]); // ＋会社の休み
/// final d = cal.addBusinessDays(Ymd(2026, 12, 25), 3);
/// ```
final class BusinessCalendar {
  /// 土曜
  static const int offSat = 0x01;

  /// 日曜
  static const int offSun = 0x02;

  /// 祝日・休日
  static const int offHoliday = 0x04;

  /// 12/29〜1/3（官公庁・多くの会社）
  static const int offYearend = 0x08;

  /// 12/31〜1/3（銀行）
  static const int offBank = 0x10;

  /// 土日祝休み
  static final BusinessCalendar standard =
      BusinessCalendar.of(offSat | offSun | offHoliday);

  /// 土日祝と 12/29〜1/3 が休み
  static final BusinessCalendar government =
      BusinessCalendar.of(offSat | offSun | offHoliday | offYearend);

  /// 土日祝と 12/31〜1/3 が休み（銀行）
  static final BusinessCalendar bank =
      BusinessCalendar.of(offSat | offSun | offHoliday | offBank);

  /// 休みが続きすぎる設定で止まらないための上限
  static const int _maxConsecutiveOff = 366;

  final int _flags;
  final Set<Ymd> _closedDays;

  BusinessCalendar._(this._flags, this._closedDays);

  /// `off*` の組み合わせから作る
  factory BusinessCalendar.of(int flags) =>
      BusinessCalendar._(flags, const <Ymd>{});

  /// 会社独自の休み（創立記念日・夏季休業など）を足したカレンダーを返す
  BusinessCalendar withClosedDays(Iterable<Ymd> days) =>
      BusinessCalendar._(_flags, Set<Ymd>.unmodifiable({..._closedDays, ...days}));

  /// 休みの種類の組み合わせ
  int get flags => _flags;

  /// 営業日なら true。祝日を見る設定で範囲外の年は [DateErrorKind.range]
  bool isBusinessDay(Ymd date) {
    try {
      return _origIsBusinessDay(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesErrorLook.businessCalendarIsBusinessDay, [lookDate(date)]);
      rethrow;
    }
  }

  bool _origIsBusinessDay(Ymd date) {
    final w = date.weekday;
    final m = date.month;
    final d = date.day;
    if ((_flags & offSat) != 0 && w == DateTime.saturday) return false;
    if ((_flags & offSun) != 0 && w == DateTime.sunday) return false;
    if ((_flags & offYearend) != 0 && ((m == 12 && d >= 29) || (m == 1 && d <= 3))) {
      return false;
    }
    if ((_flags & offBank) != 0 && ((m == 12 && d == 31) || (m == 1 && d <= 3))) {
      return false;
    }
    if ((_flags & offHoliday) != 0 && Holidays.isHoliday(date)) return false;
    return !_closedDays.contains(date);
  }

  Ymd _step(Ymd from, int step) {
    var d = from;
    for (var i = 0; i < _maxConsecutiveOff; i++) {
      d = d.plusDays(step);
      if (d.year < 1 || d.year > 9999) {
        throw HikariKitDateException(DateErrorKind.range, '日付が範囲外になりました', DatesErrorCodes.dateOutOfRange);
      }
      if (isBusinessDay(d)) return d;
    }
    throw HikariKitDateException(
        DateErrorKind.invalid, '営業日が見つかりません（休みが続きすぎます）', DatesErrorCodes.noBusinessDay);
  }

  /// n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ）
  Ymd addBusinessDays(Ymd date, int n) {
    try {
      return _origAddBusinessDays(date, n);
    } catch (lookErr) {
      lookAt(lookErr, DatesErrorLook.businessCalendarAddBusinessDays, [lookDate(date), n]);
      rethrow;
    }
  }

  Ymd _origAddBusinessDays(Ymd date, int n) {
    final s = n >= 0 ? 1 : -1;
    var d = date;
    for (var i = 0, cnt = n.abs(); i < cnt; i++) {
      d = _step(d, s);
    }
    return d;
  }

  /// 休みの日を営業日に寄せる。営業日ならそのまま
  Ymd adjust(Ymd date, Adjust mode) {
    try {
      return _origAdjust(date, mode);
    } catch (lookErr) {
      lookAt(lookErr, DatesErrorLook.businessCalendarAdjust, [lookDate(date), mode.index]);
      rethrow;
    }
  }

  Ymd _origAdjust(Ymd date, Adjust mode) {
    if (mode == Adjust.none || isBusinessDay(date)) return date;
    switch (mode) {
      case Adjust.following:
        return _step(date, 1);
      case Adjust.preceding:
        return _step(date, -1);
      case Adjust.modifiedFollowing:
        final f = _step(date, 1);
        return f.month == date.month ? f : _step(date, -1);
      case Adjust.modifiedPreceding:
        final p = _step(date, -1);
        return p.month == date.month ? p : _step(date, 1);
      case Adjust.none: // 先頭で返しているので来ない（switch を網羅させるために残す） // coverage:ignore-line
        return date;
    }
  }

  /// from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ）
  int countBusinessDays(Ymd from, Ymd to) {
    try {
      return _origCountBusinessDays(from, to);
    } catch (lookErr) {
      lookAt(lookErr, DatesErrorLook.businessCalendarCountBusinessDays, [lookDate(from), lookDate(to)]);
      rethrow;
    }
  }

  int _origCountBusinessDays(Ymd from, Ymd to) {
    var sign = 1;
    var a = from;
    var b = to;
    if (a.isAfter(b)) {
      final t = a;
      a = b;
      b = t;
      sign = -1;
    }
    var c = 0;
    final days = a.daysUntil(b);
    var d = a;
    for (var i = 0; i <= days; i++, d = d.plusDays(1)) {
      if (isBusinessDay(d)) c++;
    }
    return c * sign;
  }

  /// 締め日・支払日の計算（例: 20日締め翌月10日払い）。
  ///
  /// - [date] 取引日（納品日・請求日など）
  /// - [closingDay] 締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
  /// - [monthsAfter] 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）
  /// - [payDay] 支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
  /// - [mode] 支払日が休みのときの寄せ方
  Ymd paymentDate(Ymd date, int closingDay, int monthsAfter, int payDay,
      Adjust mode) {
    try {
      return _origPaymentDate(date, closingDay, monthsAfter, payDay, mode);
    } catch (lookErr) {
      lookAt(lookErr, DatesErrorLook.businessCalendarPaymentDate, [lookDate(date), closingDay, monthsAfter, payDay, mode.index]);
      rethrow;
    }
  }

  Ymd _origPaymentDate(Ymd date, int closingDay, int monthsAfter, int payDay,
      Adjust mode) {
    if (closingDay < 0 || (closingDay > 31 && closingDay != 99) || payDay < 0 || (payDay > 31 && payDay != 99) || monthsAfter < 0 || monthsAfter > 120) {
      throw HikariKitDateException(DateErrorKind.invalid, '締め日・支払日の指定が不正です', DatesErrorCodes.badPaymentTerms);
    }
    var y = date.year;
    var m = date.month;
    final len = Ymd.daysInMonth(y, m);
    final close = (closingDay == 0 || closingDay > len) ? len : closingDay;
    var add = monthsAfter;
    if (date.day > close) add++;
    final total = y * 12 + (m - 1) + add;
    y = total ~/ 12;
    m = total % 12 + 1;
    if (y > 9999) {
      throw HikariKitDateException(DateErrorKind.range, '日付が範囲外になりました', DatesErrorCodes.dateOutOfRange);
    }
    final plen = Ymd.daysInMonth(y, m);
    final pd = (payDay == 0 || payDay > plen) ? plen : payDay;
    return adjust(Ymd(y, m, pd), mode);
  }

  /// その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
  /// n=0 や、その月の営業日の数を超える n は [DateErrorKind.invalid]。
  Ymd nthBusinessDayOfMonth(int year, int month, int n) {
    try {
      return _origNthBusinessDayOfMonth(year, month, n);
    } catch (lookErr) {
      lookAt(lookErr, DatesErrorLook.businessCalendarNthBusinessDayOfMonth, [year, month, n]);
      rethrow;
    }
  }

  Ymd _origNthBusinessDayOfMonth(int year, int month, int n) {
    if (n == 0 || month < 1 || month > 12) {
      throw HikariKitDateException(DateErrorKind.invalid, 'n または月が不正です', DatesErrorCodes.badNthOrMonth);
    }
    if (year < 1 || year > 9999) {
      throw HikariKitDateException(DateErrorKind.range, '年が範囲（1〜9999）の外です', DatesErrorCodes.yearOutOfRange);
    }
    final len = Ymd.daysInMonth(year, month);
    var count = 0;
    final target = n.abs();
    for (var i = 1; i <= len; i++) {
      final d = Ymd(year, month, n > 0 ? i : len + 1 - i);
      if (isBusinessDay(d) && ++count == target) return d;
    }
    throw HikariKitDateException(
        DateErrorKind.invalid, '$year年$month月の営業日は $count 日しかありません', DatesErrorCodes.notEnoughBusinessDays);
  }

  /// その月の最初の営業日
  Ymd firstBusinessDayOfMonth(int year, int month) =>
      nthBusinessDayOfMonth(year, month, 1);

  /// その月の最後の営業日（月末の営業日）
  Ymd lastBusinessDayOfMonth(int year, int month) =>
      nthBusinessDayOfMonth(year, month, -1);
}
