import 'hikarikit_date_exception.dart';
import '../com_error_codes.dart';

/// 年月日だけを持つ日付（時刻・タイムゾーンを持たない。グレゴリオ暦の先発計算）。
///
/// Dart の `DateTime` はタイムゾーンや夏時間が絡むため、hikarikit の日付計算は
/// すべてこの型で行う。`DateTime` との橋渡しは [Ymd.fromDateTime]（年月日の
/// 数字をそのまま取る）と [toDateTime]（UTC の 0 時）だけ。
final class Ymd implements Comparable<Ymd> {
  /// 年（西暦）
  final int year;

  /// 月（1〜12）
  final int month;

  /// 日（1〜）
  final int day;

  const Ymd._(this.year, this.month, this.day);

  /// 年月日から作る。存在しない日付は [DateErrorKind.invalid]
  factory Ymd(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > daysInMonth(year, month)) {
      throw HikariKitDateException(
          DateErrorKind.invalid, '存在しない日付です: $year-$month-$day', ComErrorCodes.noSuchDate);
    }
    return Ymd._(year, month, day);
  }

  /// `DateTime` の年・月・日の数字をそのまま取る（UTC への変換などはしない）
  factory Ymd.fromDateTime(DateTime dt) => Ymd._(dt.year, dt.month, dt.day);

  /// 1970-01-01 からの日数から作る
  factory Ymd.fromEpochDay(int epochDay) {
    final z = epochDay + 719468;
    final era = _floorDiv(z, 146097);
    final doe = z - era * 146097;
    final yoe = (doe - doe ~/ 1460 + doe ~/ 36524 - doe ~/ 146096) ~/ 365;
    final doy = doe - (365 * yoe + yoe ~/ 4 - yoe ~/ 100);
    final mp = (5 * doy + 2) ~/ 153;
    final d = doy - (153 * mp + 2) ~/ 5 + 1;
    final m = mp < 10 ? mp + 3 : mp - 9;
    final y = yoe + era * 400 + (m <= 2 ? 1 : 0);
    return Ymd._(y, m, d);
  }

  /// `2026-12-08` の形（半角・年は 1 桁以上）を読む。読めなければ [DateErrorKind.parse]、
  /// 存在しない日付なら [DateErrorKind.invalid]
  factory Ymd.parse(String text) {
    final m = RegExp(r'^(\d{1,9})-(\d{1,2})-(\d{1,2})$').firstMatch(text);
    if (m == null) {
      throw HikariKitDateException(DateErrorKind.parse, '日付として読めません: $text');
    }
    return Ymd(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  }

  /// うるう年か
  static bool isLeapYear(int y) => (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;

  /// その月の日数
  static int daysInMonth(int y, int m) {
    switch (m) {
      case 2:
        return isLeapYear(y) ? 29 : 28;
      case 4:
      case 6:
      case 9:
      case 11:
        return 30;
      default:
        return 31;
    }
  }

  static int _floorDiv(int a, int b) {
    final q = a ~/ b;
    return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q;
  }

  /// 1970-01-01 からの日数
  int get epochDay {
    final y = month <= 2 ? year - 1 : year;
    final era = _floorDiv(y, 400);
    final yoe = y - era * 400;
    final doy = (153 * (month + (month > 2 ? -3 : 9)) + 2) ~/ 5 + day - 1;
    final doe = yoe * 365 + yoe ~/ 4 - yoe ~/ 100 + doy;
    return era * 146097 + doe - 719468;
  }

  /// 曜日（月曜 = 1 … 日曜 = 7。`DateTime.monday` などと同じ）
  int get weekday => (epochDay + 3) % 7 + 1;

  /// n 日後（負なら前）
  Ymd plusDays(int n) => Ymd.fromEpochDay(epochDay + n);

  /// 他の日付までの日数（[other] が後なら正）
  int daysUntil(Ymd other) => other.epochDay - epochDay;

  /// [other] より前か
  bool isBefore(Ymd other) => compareTo(other) < 0;

  /// [other] より後か
  bool isAfter(Ymd other) => compareTo(other) > 0;

  /// UTC の 0 時の `DateTime`
  DateTime toDateTime() => DateTime.utc(year, month, day);

  @override
  int compareTo(Ymd other) {
    if (year != other.year) return year < other.year ? -1 : 1;
    if (month != other.month) return month < other.month ? -1 : 1;
    if (day != other.day) return day < other.day ? -1 : 1;
    return 0;
  }

  @override
  bool operator ==(Object other) =>
      other is Ymd &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  /// `2026-12-08`
  @override
  String toString() {
    final y = year.abs().toString().padLeft(4, '0');
    return '${year < 0 ? '-' : ''}$y-${month.toString().padLeft(2, '0')}-'
        '${day.toString().padLeft(2, '0')}';
  }
}
