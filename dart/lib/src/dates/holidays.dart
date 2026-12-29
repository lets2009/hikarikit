import 'hikarikit_date_exception.dart';
import 'ymd.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 日本の祝日・休日。
///
/// 対応範囲 1955-01-01〜2099-12-31。1955 年から内閣府の公表済みの年までは
/// 内閣府「国民の祝日」CSV と全日照合済み。それより先は現行法と春分・秋分の近似式による予測。
///
/// 名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。
abstract final class Holidays {
  /// 対応する最初の年
  static const int minYear = 1955;

  /// 対応する最後の年
  static const int maxYear = 2099;

  static final Ymd _furikaeStart = Ymd(1973, 4, 12);
  static final Ymd _kokuminStart = Ymd(1985, 12, 27);
  static final Ymd _law2007 = Ymd(2007, 1, 1);

  /// 祝日・休日の名称。祝日でなければ null。範囲外は [DateErrorKind.range]
  static String? nameOf(Ymd date) {
    try {
      return _origNameOf(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesErrorLook.holidaysNameOf, [lookDate(date)]);
      rethrow;
    }
  }

  static String? _origNameOf(Ymd date) {
    _checkRange(date);
    final name = _national(date);
    if (name != null) {
      return name;
    }
    // 振替休日
    if (!date.isBefore(_law2007.plusDays(1))) {
      for (var k = date.plusDays(-1); _national(k) != null; k = k.plusDays(-1)) {
        if (k.weekday == DateTime.sunday && !k.isBefore(_law2007)) {
          return '休日';
        }
      }
    }
    final prev = date.plusDays(-1);
    if (!prev.isBefore(_furikaeStart) &&
        prev.isBefore(_law2007) &&
        prev.weekday == DateTime.sunday &&
        _national(prev) != null) {
      return '休日';
    }
    // 国民の休日
    if (!date.isBefore(_kokuminStart) &&
        _national(prev) != null &&
        _national(date.plusDays(1)) != null) {
      if (!date.isBefore(_law2007) || date.weekday != DateTime.sunday) {
        return '休日';
      }
    }
    return null;
  }

  /// 祝日・休日なら true。範囲外は [DateErrorKind.range]
  static bool isHoliday(Ymd date) {
    try {
      return _origIsHoliday(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesErrorLook.holidaysIsHoliday, [lookDate(date)]);
      rethrow;
    }
  }

  static bool _origIsHoliday(Ymd date) => nameOf(date) != null;

  static void _checkRange(Ymd date) {
    if (date.year < minYear || date.year > maxYear) {
      throw HikariKitDateException(DateErrorKind.range,
          '祝日は $minYear〜$maxYear 年だけ扱えます', DatesErrorCodes.holidayYearOutOfRange);
    }
  }

  /// y 年 m 月の第 n 月曜日の日
  static int _nthMonday(int y, int m, int n) {
    final first = Ymd(y, m, 1).weekday; // 月曜 = 1
    final firstMonday = 1 + (8 - first) % 7;
    return firstMonday + 7 * (n - 1);
  }

  /// 春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）。
  /// 式の小数は 10^6 倍した整数で計算する（浮動小数点を使わない）
  static int vernalEquinox(int y) {
    if (y <= 1979) {
      return (20835700 + 242194 * (y - 1980) - 1000000 * ((y - 1983) ~/ 4)) ~/
          1000000;
    }
    return (20843100 + 242194 * (y - 1980) - 1000000 * ((y - 1980) ~/ 4)) ~/
        1000000;
  }

  /// 秋分日
  static int autumnalEquinox(int y) {
    if (y <= 1979) {
      return (23258800 + 242194 * (y - 1980) - 1000000 * ((y - 1983) ~/ 4)) ~/
          1000000;
    }
    return (23248800 + 242194 * (y - 1980) - 1000000 * ((y - 1980) ~/ 4)) ~/
        1000000;
  }

  /// 国民の祝日（振替休日・国民の休日を除く）。範囲外の年は null
  static String? _national(Ymd date) {
    final y = date.year;
    if (y < minYear || y > maxYear) {
      return null;
    }
    final d = date.day;
    switch (date.month) {
      case 1:
        if (d == 1) return '元日';
        if (y <= 1999 ? d == 15 : d == _nthMonday(y, 1, 2)) return '成人の日';
        break;
      case 2:
        if (d == 11 && y >= 1967) return '建国記念の日';
        if (d == 23 && y >= 2020) return '天皇誕生日';
        if (y == 1989 && d == 24) return '大喪の礼';
        break;
      case 3:
        if (d == vernalEquinox(y)) return '春分の日';
        break;
      case 4:
        if (d == 29) {
          return y <= 1988 ? '天皇誕生日' : (y <= 2006 ? 'みどりの日' : '昭和の日');
        }
        if (y == 1959 && d == 10) return '結婚の儀';
        break;
      case 5:
        if (d == 3) return '憲法記念日';
        if (d == 4 && y >= 2007) return 'みどりの日';
        if (d == 5) return 'こどもの日';
        if (y == 2019 && d == 1) return '休日（祝日扱い）';
        break;
      case 6:
        if (y == 1993 && d == 9) return '結婚の儀';
        break;
      case 7:
        if (y == 2020) {
          return d == 23 ? '海の日' : d == 24 ? 'スポーツの日' : null;
        }
        if (y == 2021) {
          return d == 22 ? '海の日' : d == 23 ? 'スポーツの日' : null;
        }
        if (y >= 1996 && y <= 2002 && d == 20) return '海の日';
        if (y >= 2003 && d == _nthMonday(y, 7, 3)) return '海の日';
        break;
      case 8:
        if (y == 2020) {
          return d == 10 ? '山の日' : null;
        }
        if (y == 2021) {
          return d == 8 ? '山の日' : null;
        }
        if (y >= 2016 && d == 11) return '山の日';
        break;
      case 9:
        if (d == autumnalEquinox(y)) return '秋分の日';
        if (y >= 1966 && y <= 2002 && d == 15) return '敬老の日';
        if (y >= 2003 && d == _nthMonday(y, 9, 3)) return '敬老の日';
        break;
      case 10:
        if (y == 2020 || y == 2021) {
          break; // 五輪の年は 7 月へ移動
        }
        if (y >= 1966 && y <= 1999 && d == 10) return '体育の日';
        if (y >= 2000 && d == _nthMonday(y, 10, 2)) {
          return y <= 2018
              ? '体育の日'
              : y == 2019
                  ? '体育の日（スポーツの日）'
                  : 'スポーツの日';
        }
        if (y == 2019 && d == 22) return '休日（祝日扱い）';
        break;
      case 11:
        if (d == 3) return '文化の日';
        if (d == 23) return '勤労感謝の日';
        if (y == 1990 && d == 12) return '即位礼正殿の儀';
        break;
      case 12:
        if (d == 23 && y >= 1989 && y <= 2018) return '天皇誕生日';
        break;
      default:
        break;
    }
    return null;
  }
}
