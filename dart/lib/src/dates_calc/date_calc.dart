import 'core.dart';
import '../com_error_codes.dart';
import '../dates/error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 日付の計算：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
///
/// 日付は [Ymd] で受け渡す。範囲は 0001-01-01〜9999-12-31（外は [DateErrorKind.range]）。
/// 列挙の番号（曜日の番号・月末の扱いなど）の誤りは [DateErrorKind.invalid]。仕様は `docs/dates-ext.md`。
/// 関数 id は `dates.calc.*`・`dates.wareki.era_of` ほか・`dates.ages.school_grade`。
abstract final class DateCalc {
  // ---- 曜日の番号の付け方
  /// 1=月 … 7=日
  static const int weekdayIso = 0;

  /// 0=日 … 6=土
  static const int weekdaySun0 = 1;

  // ---- 曜日の名前の書式
  /// 月
  static const int nameShort = 0;

  /// 月曜日
  static const int nameLong = 1;

  /// Mon
  static const int nameEn3 = 2;

  /// Monday
  static const int nameEn = 3;

  // ---- 月末の扱い
  /// 丸める（1/31+1か月→2/28）
  static const int endClamp = 0;

  /// あふれる（1/31+1か月→3/3）
  static const int endOverflow = 1;

  /// 月末を保つ（2/28+1か月→3/31）
  static const int endKeep = 2;

  // ---- 2/29 の扱い
  static const int leapFeb28 = 0;
  static const int leapMar1 = 1;

  // ---- 週の始まり
  static const int weekMon = 0;
  static const int weekSun = 1;

  static const List<String> _stems = ['甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸'];
  static const List<String> _branches = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];

  // ---------------------------------------------------------------- 内部（通日で計算する部分。ほかのモジュールも使う）
  /// 通日 [n] に [k] か月を足す。[mode] は 0 丸める・1 あふれる・2 月末を保つ。
  static int addMonthsOrd(int n, int k, int mode) {
    if (mode != 0 && mode != 1 && mode != 2) throw DatesCore.invalid('月末の扱いは 0・1・2 です', ComErrorCodes.badEnum);
    final (y, m, d) = DatesCore.fromOrd(n);
    final (y2, m2) = DatesCore.ymAdd(y, m, k);
    final dm = DatesCore.dim(y2, m2);
    if (mode == 1 && d > dm) {
      return DatesCore.toOrd(y2, m2, dm) + (d - dm); // あふれた日数を翌月へ（9999-12 では起きない）
    }
    if (mode == 2 && d == DatesCore.dim(y, m)) {
      return DatesCore.toOrd(y2, m2, dm);
    }
    return DatesCore.toOrd(y2, m2, d < dm ? d : dm);
  }

  static int _diffMonthsOrd(int a, int b) {
    if (b < a) return -_diffMonthsOrd(b, a);
    final (fy, fm, _) = DatesCore.fromOrd(a);
    final (ty, tm, _) = DatesCore.fromOrd(b);
    final m0 = (ty * 12 + tm) - (fy * 12 + fm);
    return addMonthsOrd(a, m0, 0) <= b ? m0 : m0 - 1;
  }

  /// 週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり）
  static int _weekOffset(int n, int start) {
    if (start == 0) return DatesCore.isoWd(n) - 1;
    if (start == 1) return DatesCore.isoWd(n) % 7;
    throw DatesCore.invalid('週の始まりは 0（月曜）か 1（日曜）です', ComErrorCodes.badEnum);
  }

  static void _needStart(int sm) {
    if (sm < 1 || sm > 12) throw DatesCore.invalid('年度の始まりの月は 1〜12 です', DatesCalcErrorCodes.badFiscalStartMonth);
  }

  /// (年, 月, 年度の最初の月から何か月目か（0〜11）)
  static (int, int, int) _fiscalK(int n, int sm) {
    final (y, m, _) = DatesCore.fromOrd(n);
    return (y, m, DatesCore.fmod(m - sm, 12));
  }

  static EraRow? _eraByName(String tok) {
    final u = tok.runes.toList();
    for (final e in DatesCore.eras) {
      if (tok == e.name) return e;
      if (u.length == 1) {
        if (u[0] == e.oneRune) return e;
        final v = u[0];
        if (v < 128) {
          final up = (v >= 97 && v <= 122) ? v - 32 : v;
          if (up >= 65 && up <= 90 && up == e.abbrRune) return e;
        }
      }
    }
    return null;
  }

  // ---------------------------------------------------------------- 曜日
  /// 曜日の番号。[style] 0: ISO（1=月〜7=日）、1: 0=日〜6=土。
  static int weekday(Ymd date, [int style = 0]) {
    try {
      return _origWeekday(date, style);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcWeekday, [lookDate(date), style]);
      rethrow;
    }
  }

  static int _origWeekday(Ymd date, [int style = 0]) {
    final w = DatesCore.isoWd(DatesCore.ordOf(date));
    if (style == 0) return w;
    if (style == 1) return w % 7;
    throw DatesCore.invalid('style は 0 か 1 です', ComErrorCodes.badEnum);
  }

  /// 曜日の名前。[style] 0 `月`・1 `月曜日`・2 `Mon`・3 `Monday`。
  static String weekdayName(Ymd date, [int style = 0]) {
    try {
      return _origWeekdayName(date, style);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcWeekdayName, [lookDate(date), style]);
      rethrow;
    }
  }

  static String _origWeekdayName(Ymd date, [int style = 0]) {
    final w = DatesCore.isoWd(DatesCore.ordOf(date)) - 1;
    final k = String.fromCharCode(DatesCore.wdKanjiRunes[w]);
    switch (style) {
      case 0:
        return k;
      case 1:
        return '$k曜日';
      case 2:
        return DatesCore.wdEn3[w];
      case 3:
        return DatesCore.wdEn[w];
    }
    throw DatesCore.invalid('style は 0〜3 です', ComErrorCodes.badEnum);
  }

  /// 土曜か日曜か
  static bool isWeekend(Ymd date) {
    try {
      return _origIsWeekend(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcIsWeekend, [lookDate(date)]);
      rethrow;
    }
  }

  static bool _origIsWeekend(Ymd date) => DatesCore.isoWd(DatesCore.ordOf(date)) >= 6;

  /// その日より後の最初の ○曜日（[weekday] は ISO の 1〜7）。[include] なら当日も含める。
  static Ymd nextWeekday(Ymd date, int weekday, [bool include = false]) {
    try {
      return _origNextWeekday(date, weekday, include);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcNextWeekday, [lookDate(date), weekday]);
      rethrow;
    }
  }

  static Ymd _origNextWeekday(Ymd date, int weekday, [bool include = false]) {
    final n = DatesCore.ordOf(date);
    if (weekday < 1 || weekday > 7) throw DatesCore.invalid('曜日は 1〜7 です', ComErrorCodes.badEnum);
    var delta = DatesCore.fmod(weekday - DatesCore.isoWd(n), 7);
    if (delta == 0 && !include) delta = 7;
    return DatesCore.dateOf(n + delta);
  }

  /// その日より前の最初の ○曜日
  static Ymd prevWeekday(Ymd date, int weekday, [bool include = false]) {
    try {
      return _origPrevWeekday(date, weekday, include);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcPrevWeekday, [lookDate(date), weekday]);
      rethrow;
    }
  }

  static Ymd _origPrevWeekday(Ymd date, int weekday, [bool include = false]) {
    final n = DatesCore.ordOf(date);
    if (weekday < 1 || weekday > 7) throw DatesCore.invalid('曜日は 1〜7 です', ComErrorCodes.badEnum);
    var delta = DatesCore.fmod(DatesCore.isoWd(n) - weekday, 7);
    if (delta == 0 && !include) delta = 7;
    return DatesCore.dateOf(n - delta);
  }

  /// 第 [n] ○曜日。[n] は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID。
  static Ymd nthWeekday(int year, int month, int n, int weekday) {
    try {
      return _origNthWeekday(year, month, n, weekday);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcNthWeekday, [year, month, n, weekday]);
      rethrow;
    }
  }

  static Ymd _origNthWeekday(int year, int month, int n, int weekday) {
    DatesCore.needMonth(month);
    if (weekday < 1 || weekday > 7 || n == 0 || n > 5 || n < -5) {
      throw DatesCore.invalid('n か曜日が範囲外です', DatesCalcErrorCodes.badNthOrWeekday);
    }
    DatesCore.needYear(year);
    final first = DatesCore.toOrd(year, month, 1);
    final dm = DatesCore.dim(year, month);
    final int day;
    if (n > 0) {
      day = 1 + DatesCore.fmod(weekday - DatesCore.isoWd(first), 7) + 7 * (n - 1);
    } else {
      day = dm - DatesCore.fmod(DatesCore.isoWd(first + dm - 1) - weekday, 7) - 7 * (-n - 1);
    }
    if (day < 1 || day > dm) throw DatesCore.invalid('その月に該当の日がありません', DatesCalcErrorCodes.noSuchWeekdayInMonth);
    return DatesCore.dateOf(first + day - 1);
  }

  // ---------------------------------------------------------------- 足し引き
  /// [n] 日後（負なら前）
  static Ymd addDays(Ymd date, int n) {
    try {
      return _origAddDays(date, n);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcAddDays, [lookDate(date), n]);
      rethrow;
    }
  }

  static Ymd _origAddDays(Ymd date, int n) => DatesCore.dateOf(DatesCore.add(DatesCore.ordOf(date), n));

  /// [n] 週間後
  static Ymd addWeeks(Ymd date, int n) {
    try {
      return _origAddWeeks(date, n);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcAddWeeks, [lookDate(date), n]);
      rethrow;
    }
  }

  static Ymd _origAddWeeks(Ymd date, int n) =>
      DatesCore.dateOf(DatesCore.add(DatesCore.ordOf(date), DatesCore.mul(7, n)));

  /// [n] か月後。[endMode] は 0 丸める・1 あふれる・2 月末を保つ。
  static Ymd addMonths(Ymd date, int n, [int endMode = 0]) {
    try {
      return _origAddMonths(date, n, endMode);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcAddMonths, [lookDate(date), n, endMode]);
      rethrow;
    }
  }

  static Ymd _origAddMonths(Ymd date, int n, [int endMode = 0]) =>
      DatesCore.dateOf(addMonthsOrd(DatesCore.ordOf(date), n, endMode));

  /// 年を足す。2/29 だけ [leapMode]（0: 2/28、1: 3/1）で扱う。
  static Ymd addYears(Ymd date, int n, [int leapMode = 0]) {
    try {
      return _origAddYears(date, n, leapMode);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcAddYears, [lookDate(date), n, leapMode]);
      rethrow;
    }
  }

  static Ymd _origAddYears(Ymd date, int n, [int leapMode = 0]) {
    if (leapMode != 0 && leapMode != 1) throw DatesCore.invalid('leapMode は 0 か 1 です', ComErrorCodes.badEnum);
    final (y, m, d) = DatesCore.fromOrd(DatesCore.ordOf(date));
    final y2 = DatesCore.add(y, n);
    DatesCore.needYear(y2);
    if (m == 2 && d == 29 && !DatesCore.isLeap(y2)) {
      return DatesCore.dateOf(leapMode == 0 ? DatesCore.toOrd(y2, 2, 28) : DatesCore.toOrd(y2, 3, 1));
    }
    return DatesCore.dateOf(DatesCore.toOrd(y2, m, d));
  }

  /// 年・月・日をまとめて足す（先に年月、あとで日）
  static Ymd addYmd(Ymd date, int years, int months, int days, [int endMode = 0]) {
    try {
      return _origAddYmd(date, years, months, days, endMode);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcAddYmd, [lookDate(date), years, months, days, endMode]);
      rethrow;
    }
  }

  static Ymd _origAddYmd(Ymd date, int years, int months, int days, [int endMode = 0]) {
    final tot = DatesCore.add(DatesCore.mul(years, 12), months);
    final r = addMonthsOrd(DatesCore.ordOf(date), tot, endMode);
    return DatesCore.dateOf(DatesCore.add(r, days));
  }

  // ---------------------------------------------------------------- 差
  /// 日数の差（[to] - [from]）
  static int diffDays(Ymd from, Ymd to) {
    try {
      return _origDiffDays(from, to);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcDiffDays, [lookDate(from), lookDate(to)]);
      rethrow;
    }
  }

  static int _origDiffDays(Ymd from, Ymd to) => DatesCore.ordOf(to) - DatesCore.ordOf(from);

  /// 週数の差（0 の方へ切り捨て）
  static int diffWeeks(Ymd from, Ymd to) {
    try {
      return _origDiffWeeks(from, to);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcDiffWeeks, [lookDate(from), lookDate(to)]);
      rethrow;
    }
  }

  static int _origDiffWeeks(Ymd from, Ymd to) => DatesCore.tdiv(DatesCore.ordOf(to) - DatesCore.ordOf(from), 7);

  /// 満の月数（addMonths(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）。
  static int diffMonths(Ymd from, Ymd to) {
    try {
      return _origDiffMonths(from, to);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcDiffMonths, [lookDate(from), lookDate(to)]);
      rethrow;
    }
  }

  static int _origDiffMonths(Ymd from, Ymd to) => _diffMonthsOrd(DatesCore.ordOf(from), DatesCore.ordOf(to));

  /// 満の年数（0 の方へ切り捨て）
  static int diffYears(Ymd from, Ymd to) {
    try {
      return _origDiffYears(from, to);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcDiffYears, [lookDate(from), lookDate(to)]);
      rethrow;
    }
  }

  static int _origDiffYears(Ymd from, Ymd to) =>
      DatesCore.tdiv(_diffMonthsOrd(DatesCore.ordOf(from), DatesCore.ordOf(to)), 12);

  /// `[年, 月, 日]`。[to] が [from] より前なら INVALID。
  static List<int> diffYmd(Ymd from, Ymd to) {
    try {
      return _origDiffYmd(from, to);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcDiffYmd, [lookDate(from), lookDate(to)]);
      rethrow;
    }
  }

  static List<int> _origDiffYmd(Ymd from, Ymd to) {
    final a = DatesCore.ordOf(from), b = DatesCore.ordOf(to);
    if (b < a) throw DatesCore.invalid('終了日が開始日より前です', DatesCalcErrorCodes.endBeforeStart);
    final m = _diffMonthsOrd(a, b);
    final base = addMonthsOrd(a, m, 0);
    return [m ~/ 12, m % 12, b - base];
  }

  // ---------------------------------------------------------------- 月・年
  /// 月の初日
  static Ymd firstOfMonth(Ymd date) {
    try {
      return _origFirstOfMonth(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcFirstOfMonth, [lookDate(date)]);
      rethrow;
    }
  }

  static Ymd _origFirstOfMonth(Ymd date) {
    final (y, m, _) = DatesCore.fromOrd(DatesCore.ordOf(date));
    return DatesCore.dateOf(DatesCore.toOrd(y, m, 1));
  }

  /// 月末日
  static Ymd endOfMonth(Ymd date) {
    try {
      return _origEndOfMonth(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcEndOfMonth, [lookDate(date)]);
      rethrow;
    }
  }

  static Ymd _origEndOfMonth(Ymd date) {
    final (y, m, _) = DatesCore.fromOrd(DatesCore.ordOf(date));
    return DatesCore.dateOf(DatesCore.toOrd(y, m, DatesCore.dim(y, m)));
  }

  /// その月の日数
  static int daysInMonth(int year, int month) {
    try {
      return _origDaysInMonth(year, month);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcDaysInMonth, [year, month]);
      rethrow;
    }
  }

  static int _origDaysInMonth(int year, int month) {
    DatesCore.needMonth(month);
    DatesCore.needYear(year);
    return DatesCore.dim(year, month);
  }

  /// うるう年か（1〜9999 年）
  static bool isLeapYear(int year) {
    try {
      return _origIsLeapYear(year);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcIsLeapYear, [year]);
      rethrow;
    }
  }

  static bool _origIsLeapYear(int year) {
    DatesCore.needYear(year);
    return DatesCore.isLeap(year);
  }

  /// 年の何日目か（1 月 1 日が 1）
  static int dayOfYear(Ymd date) {
    try {
      return _origDayOfYear(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcDayOfYear, [lookDate(date)]);
      rethrow;
    }
  }

  static int _origDayOfYear(Ymd date) {
    final n = DatesCore.ordOf(date);
    final (y, _, _) = DatesCore.fromOrd(n);
    return n - DatesCore.toOrd(y, 1, 1) + 1;
  }

  /// 年月（YYYY-MM）に [n] か月を足す
  static String addYearMonth(String ym, int n) {
    try {
      return _origAddYearMonth(ym, n);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcAddYearMonth, [ym, n]);
      rethrow;
    }
  }

  static String _origAddYearMonth(String ym, int n) {
    final (y, m) = DatesCore.parseYm(ym);
    final (y2, m2) = DatesCore.ymAdd(y, m, n);
    return DatesCore.fmtYm(y2, m2);
  }

  /// 年月の差（[toYm] - [fromYm] の月数）
  static int diffYearMonth(String fromYm, String toYm) {
    try {
      return _origDiffYearMonth(fromYm, toYm);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcDiffYearMonth, [fromYm, toYm]);
      rethrow;
    }
  }

  static int _origDiffYearMonth(String fromYm, String toYm) {
    final (fy, fm) = DatesCore.parseYm(fromYm);
    final (ty, tm) = DatesCore.parseYm(toYm);
    return (ty * 12 + tm) - (fy * 12 + fm);
  }

  /// 両端を含む年月（YYYY-MM）の一覧。[fromYm] が後なら空。3,700 個を超えると RANGE。
  static List<String> listYearMonths(String fromYm, String toYm) {
    try {
      return _origListYearMonths(fromYm, toYm);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcListYearMonths, [fromYm, toYm]);
      rethrow;
    }
  }

  static List<String> _origListYearMonths(String fromYm, String toYm) {
    final (fy, fm) = DatesCore.parseYm(fromYm);
    final (ty, tm) = DatesCore.parseYm(toYm);
    final cnt = (ty * 12 + tm) - (fy * 12 + fm) + 1;
    if (cnt <= 0) return [];
    if (cnt > DatesCore.listLimit) throw DatesCore.rangeError('一覧が 3,700 個を超えます', DatesCalcErrorCodes.listTooLong);
    final out = <String>[];
    for (var i = 0; i < cnt; i++) {
      final (y, m) = DatesCore.ymAdd(fy, fm, i);
      out.add(DatesCore.fmtYm(y, m));
    }
    return out;
  }

  // ---------------------------------------------------------------- 週
  /// その週の初日（[start] 0 月曜始まり・1 日曜始まり）
  static Ymd weekStart(Ymd date, [int start = 0]) {
    try {
      return _origWeekStart(date, start);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcWeekStart, [lookDate(date), start]);
      rethrow;
    }
  }

  static Ymd _origWeekStart(Ymd date, [int start = 0]) {
    final n = DatesCore.ordOf(date);
    return DatesCore.dateOf(n - _weekOffset(n, start));
  }

  /// その週の末日
  static Ymd weekEnd(Ymd date, [int start = 0]) {
    try {
      return _origWeekEnd(date, start);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcWeekEnd, [lookDate(date), start]);
      rethrow;
    }
  }

  static Ymd _origWeekEnd(Ymd date, [int start = 0]) {
    final n = DatesCore.ordOf(date);
    return DatesCore.dateOf(n - _weekOffset(n, start) + 6);
  }

  /// ISO 週番号（1〜53）
  static int isoWeek(Ymd date) {
    try {
      return _origIsoWeek(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcIsoWeek, [lookDate(date)]);
      rethrow;
    }
  }

  static int _origIsoWeek(Ymd date) {
    final n = DatesCore.ordOf(date);
    final th = n - DatesCore.isoWd(n) + 4; // その週の木曜日
    final (y, _, _) = DatesCore.fromOrd(th);
    return (th - DatesCore.toOrd(y, 1, 1)) ~/ 7 + 1;
  }

  /// ISO 週の年
  static int isoWeekYear(Ymd date) {
    try {
      return _origIsoWeekYear(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcIsoWeekYear, [lookDate(date)]);
      rethrow;
    }
  }

  static int _origIsoWeekYear(Ymd date) {
    final n = DatesCore.ordOf(date);
    final th = n - DatesCore.isoWd(n) + 4;
    return DatesCore.fromOrd(th).$1;
  }

  /// 1 日を含む週を第 1 週として、何週目か。
  static int weekOfMonth(Ymd date, [int start = 0]) {
    try {
      return _origWeekOfMonth(date, start);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcWeekOfMonth, [lookDate(date), start]);
      rethrow;
    }
  }

  static int _origWeekOfMonth(Ymd date, [int start = 0]) {
    final (y, m, d) = DatesCore.fromOrd(DatesCore.ordOf(date));
    final off = _weekOffset(DatesCore.toOrd(y, m, 1), start);
    return (off + d - 1) ~/ 7 + 1;
  }

  // ---------------------------------------------------------------- 年度・期
  /// 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）。
  static int fiscalYear(Ymd date, [int startMonth = 4]) {
    try {
      return _origFiscalYear(date, startMonth);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcFiscalYear, [lookDate(date), startMonth]);
      rethrow;
    }
  }

  static int _origFiscalYear(Ymd date, [int startMonth = 4]) {
    _needStart(startMonth);
    final (y, m, _) = DatesCore.fromOrd(DatesCore.ordOf(date));
    return m >= startMonth ? y : y - 1;
  }

  /// 年度の初日
  static Ymd fiscalYearStart(int fiscalYear, [int startMonth = 4]) {
    try {
      return _origFiscalYearStart(fiscalYear, startMonth);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcFiscalYearStart, [fiscalYear, startMonth]);
      rethrow;
    }
  }

  static Ymd _origFiscalYearStart(int fiscalYear, [int startMonth = 4]) {
    _needStart(startMonth);
    DatesCore.needYear(fiscalYear);
    return DatesCore.dateOf(DatesCore.toOrd(fiscalYear, startMonth, 1));
  }

  /// 年度の末日
  static Ymd fiscalYearEnd(int fiscalYear, [int startMonth = 4]) {
    try {
      return _origFiscalYearEnd(fiscalYear, startMonth);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcFiscalYearEnd, [fiscalYear, startMonth]);
      rethrow;
    }
  }

  static Ymd _origFiscalYearEnd(int fiscalYear, [int startMonth = 4]) {
    _needStart(startMonth);
    DatesCore.needYear(fiscalYear);
    if (startMonth == 1) return DatesCore.dateOf(DatesCore.toOrd(fiscalYear, 12, 31));
    DatesCore.needYear(fiscalYear + 1);
    return DatesCore.dateOf(DatesCore.toOrd(fiscalYear + 1, startMonth, 1) - 1);
  }

  /// 四半期（1〜4）
  static int fiscalQuarter(Ymd date, [int startMonth = 4]) {
    try {
      return _origFiscalQuarter(date, startMonth);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcFiscalQuarter, [lookDate(date), startMonth]);
      rethrow;
    }
  }

  static int _origFiscalQuarter(Ymd date, [int startMonth = 4]) {
    _needStart(startMonth);
    return _fiscalK(DatesCore.ordOf(date), startMonth).$3 ~/ 3 + 1;
  }

  /// 四半期の初日
  static Ymd quarterStart(Ymd date, [int startMonth = 4]) {
    try {
      return _origQuarterStart(date, startMonth);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcQuarterStart, [lookDate(date), startMonth]);
      rethrow;
    }
  }

  static Ymd _origQuarterStart(Ymd date, [int startMonth = 4]) {
    _needStart(startMonth);
    final (y, m, k) = _fiscalK(DatesCore.ordOf(date), startMonth);
    final (y2, m2) = DatesCore.ymAdd(y, m, -(k % 3));
    return DatesCore.dateOf(DatesCore.toOrd(y2, m2, 1));
  }

  /// 四半期の末日
  static Ymd quarterEnd(Ymd date, [int startMonth = 4]) {
    try {
      return _origQuarterEnd(date, startMonth);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcQuarterEnd, [lookDate(date), startMonth]);
      rethrow;
    }
  }

  static Ymd _origQuarterEnd(Ymd date, [int startMonth = 4]) {
    _needStart(startMonth);
    final (y, m, k) = _fiscalK(DatesCore.ordOf(date), startMonth);
    final (y2, m2) = DatesCore.ymAdd(y, m, 3 - (k % 3)); // 次の四半期の最初の月
    return DatesCore.dateOf(DatesCore.toOrd(y2, m2, 1) - 1);
  }

  /// 1 上期・2 下期。
  static int fiscalHalf(Ymd date, [int startMonth = 4]) {
    try {
      return _origFiscalHalf(date, startMonth);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcFiscalHalf, [lookDate(date), startMonth]);
      rethrow;
    }
  }

  static int _origFiscalHalf(Ymd date, [int startMonth = 4]) {
    _needStart(startMonth);
    return _fiscalK(DatesCore.ordOf(date), startMonth).$3 < 6 ? 1 : 2;
  }

  // ---------------------------------------------------------------- 期間
  /// 2 つの期間（両端を含む）が重なるか
  static bool overlaps(Ymd aFrom, Ymd aTo, Ymd bFrom, Ymd bTo) {
    try {
      return _origOverlaps(aFrom, aTo, bFrom, bTo);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcOverlaps, [lookDate(aFrom), lookDate(aTo), lookDate(bFrom), lookDate(bTo)]);
      rethrow;
    }
  }

  static bool _origOverlaps(Ymd aFrom, Ymd aTo, Ymd bFrom, Ymd bTo) {
    final af = DatesCore.ordOf(aFrom), at = DatesCore.ordOf(aTo);
    final bf = DatesCore.ordOf(bFrom), bt = DatesCore.ordOf(bTo);
    if (af > at || bf > bt) throw DatesCore.invalid('期間の始めが終わりより後です', DatesCalcErrorCodes.periodReversed);
    return (af > bf ? af : bf) <= (at < bt ? at : bt);
  }

  /// 重なる日数
  static int overlapDays(Ymd aFrom, Ymd aTo, Ymd bFrom, Ymd bTo) {
    try {
      return _origOverlapDays(aFrom, aTo, bFrom, bTo);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcOverlapDays, [lookDate(aFrom), lookDate(aTo), lookDate(bFrom), lookDate(bTo)]);
      rethrow;
    }
  }

  static int _origOverlapDays(Ymd aFrom, Ymd aTo, Ymd bFrom, Ymd bTo) {
    final af = DatesCore.ordOf(aFrom), at = DatesCore.ordOf(aTo);
    final bf = DatesCore.ordOf(bFrom), bt = DatesCore.ordOf(bTo);
    if (af > at || bf > bt) throw DatesCore.invalid('期間の始めが終わりより後です', DatesCalcErrorCodes.periodReversed);
    final v = (at < bt ? at : bt) - (af > bf ? af : bf) + 1;
    return v > 0 ? v : 0;
  }

  /// 期間の日付の一覧（[weekdays] は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると RANGE。
  static List<Ymd> listDays(Ymd from, Ymd to, [int weekdays = 127]) {
    try {
      return _origListDays(from, to, weekdays);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcListDays, [lookDate(from), lookDate(to), weekdays]);
      rethrow;
    }
  }

  static List<Ymd> _origListDays(Ymd from, Ymd to, [int weekdays = 127]) {
    final f = DatesCore.ordOf(from), t = DatesCore.ordOf(to);
    if (weekdays < 1 || weekdays > 127) throw DatesCore.invalid('weekdays は 1〜127 です', DatesCalcErrorCodes.badWeekdayMask);
    final out = <Ymd>[];
    for (var n = f; n <= t; n++) {
      if (weekdays & (1 << (DatesCore.isoWd(n) - 1)) != 0) {
        out.add(DatesCore.dateOf(n));
        if (out.length > DatesCore.listLimit) throw DatesCore.rangeError('一覧が 3,700 個を超えます', DatesCalcErrorCodes.listTooLong);
      }
    }
    return out;
  }

  /// `YYYY-MM-DD`（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら true。
  static bool isValidDate(String text) {
    try {
      DatesCore.parseIsoText(text);
      return true;
    } on HikariKitDateException {
      return false;
    }
  }

  // ---------------------------------------------------------------- 暦の周辺
  /// 元号（令和 など）。1873-01-01〜2099-12-31 の外は RANGE。
  static String eraOf(Ymd date) {
    try {
      return _origEraOf(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.warekiEraOf, [lookDate(date)]);
      rethrow;
    }
  }

  static String _origEraOf(Ymd date) => DatesCore.eraOfOrd(DatesCore.ordOf(date)).name;

  /// 元号の年（元年は 1）。
  static int eraYear(Ymd date) {
    try {
      return _origEraYear(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.warekiEraYear, [lookDate(date)]);
      rethrow;
    }
  }

  static int _origEraYear(Ymd date) => DatesCore.eraParts(DatesCore.ordOf(date)).$2;

  /// 元号の表 `[[元号, 略記, 初日, 末日], ...]`（末日の無い令和は空文字）。
  static List<List<String>> eras() => [
        for (final e in DatesCore.eras)
          [e.name, e.abbr, DatesCore.fmtDate(e.start), e.end == null ? '' : DatesCore.fmtDate(e.end!)]
      ];

  /// 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE。
  static int toSeireki(String era, int year) {
    try {
      return _origToSeireki(era, year);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.warekiToSeireki, [era, year]);
      rethrow;
    }
  }

  static int _origToSeireki(String era, int year) {
    final e = _eraByName(era);
    if (e == null || year < 1) throw DatesCore.invalid('元号か年が不正です', DatesCalcErrorCodes.badEraNameOrYear);
    final gy = DatesCore.add(DatesCore.fromOrd(e.start).$1, year - 1);
    if (e.end != null && gy > DatesCore.fromOrd(e.end!).$1) throw DatesCore.invalid('その元号にない年です', DatesCalcErrorCodes.noSuchEraYear);
    if (gy < DatesCore.warekiMinYear || gy > DatesCore.warekiMaxYear) {
      throw DatesCore.rangeError('和暦は 1873〜2099 年だけです', DatesErrorCodes.warekiOutOfRange);
    }
    return gy;
  }

  // ---- 元号の番号つきの和暦（元号の番号は DatesCore.eras の並び順 + 1。1 明治・2 大正・3 昭和・4 平成・5 令和）
  /// 元号の切り替わりのルール: 法律どおり、改元の日に切り替える。
  static const int eraRuleLaw = 0;

  /// 元号の切り替わりのルール: 年度（4 月 1 日始まり）で切り替える。年度の初日の元号を使い、年の数え方はふつうの年のまま。
  static const int eraRuleFiscal = 1;

  /// 半角数字 [width] けたを確かめ、(元号の番号, 年) を返す。
  static (int, int) _splitCode(String text, int width) {
    if (text.length != width || !text.codeUnits.every((c) => c >= 48 && c <= 57)) {
      throw DatesCore.parseError('半角数字 $width けたで書いてください', DatesCalcErrorCodes.codeDigits);
    }
    final g = int.parse(text.substring(0, 1)), yy = int.parse(text.substring(1, 3));
    if (g < 1 || g > 5 || yy < 1) throw DatesCore.invalid('元号の番号（1〜5）か年が不正です', DatesCalcErrorCodes.badEraNumberOrYear);
    return (g, yy);
  }

  static int _needRule(int rule) {
    if (rule != 0 && rule != 1) throw DatesCore.invalid('rule は 0（法律どおり）か 1（年度で切り替え）です', ComErrorCodes.badEnum);
    return rule;
  }

  /// 改元の日 [start]（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）。
  static int _fiscalFirstYear(int start) {
    final (y, m, d) = DatesCore.fromOrd(start);
    return (m < 4 || (m == 4 && d == 1)) ? y : y + 1;
  }

  /// 元号 [g] の、ルールでの (最初の年, 最後の年 or null)。
  static (int, int?) _eraYears(int g, int rule) {
    final e = DatesCore.eras[g - 1];
    if (rule == 0) return (DatesCore.fromOrd(e.start).$1, e.end == null ? null : DatesCore.fromOrd(e.end!).$1);
    return (_fiscalFirstYear(e.start), g == DatesCore.eras.length ? null : _fiscalFirstYear(DatesCore.eras[g].start));
  }

  static int _codeYear(int g, int yy, int rule) {
    final (first, last) = _eraYears(g, rule);
    final gy = DatesCore.fromOrd(DatesCore.eras[g - 1].start).$1 + yy - 1;
    if (gy < first || (last != null && gy > last)) throw DatesCore.invalid('その元号にない年です', DatesCalcErrorCodes.noSuchEraYear);
    if (gy < DatesCore.warekiMinYear || gy > DatesCore.warekiMaxYear) {
      throw DatesCore.rangeError('和暦は 1873〜2099 年だけです', DatesErrorCodes.warekiOutOfRange);
    }
    return gy;
  }

  /// 通日 [n] の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は RANGE。
  static int _eraIndex(int n, int rule) {
    DatesCore.eraOfOrd(n); // 範囲の確かめ
    if (rule == 1) {
      final (y, m, _) = DatesCore.fromOrd(n);
      n = DatesCore.toOrd(m >= 4 ? y : y - 1, 4, 1); // 年度の初日
    }
    var g = 1;
    for (var k = 0; k < DatesCore.eras.length; k++) {
      if (n >= DatesCore.eras[k].start) g = k + 1;
    }
    return g;
  }

  static (int, int) _eraIndexYear(int n, int rule) {
    final g = _eraIndex(n, rule);
    return (g, DatesCore.fromOrd(n).$1 - DatesCore.fromOrd(DatesCore.eras[g - 1].start).$1 + 1);
  }

  static String _pad2(int v) => v.toString().padLeft(2, '0');

  /// 元号の番号つきの年 `GYY`（例 `"504"` = 令和 4 年）から西暦の年。
  ///
  /// 元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。[rule] は 0 法律どおり・1 年度で切り替え
  /// （1 では平成 32 年がある・令和元年は無い）。半角数字 3 けた以外は PARSE、番号が 1〜5 の外・
  /// 年が 00・その元号に無い年・rule が 0/1 以外は INVALID、1873〜2099 年の外は RANGE。
  static int yearFromCode(String text, [int rule = 0]) {
    try {
      return _origYearFromCode(text, rule);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.warekiYearFromCode, [text, rule]);
      rethrow;
    }
  }

  static int _origYearFromCode(String text, [int rule = 0]) {
    final (g, yy) = _splitCode(text, 3);
    return _codeYear(g, yy, _needRule(rule));
  }

  /// 元号の番号つきの日付 `GYYMMDD`（例 `"5040401"` = 令和 4 年 4 月 1 日）を日付にする。
  ///
  /// 年までは [yearFromCode] と同じ決まり。存在しない日や、そのルールでその元号にならない日
  /// （rule 0 の `"4310501"` = 平成 31 年 5 月 1 日 など）は INVALID。
  static Ymd fromCode(String text, [int rule = 0]) {
    try {
      return _origFromCode(text, rule);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.warekiFromCode, [text, rule]);
      rethrow;
    }
  }

  static Ymd _origFromCode(String text, [int rule = 0]) {
    final (g, yy) = _splitCode(text, 7);
    final r = _needRule(rule);
    final gy = _codeYear(g, yy, r);
    final m = int.parse(text.substring(3, 5)), d = int.parse(text.substring(5, 7));
    if (m < 1 || m > 12 || d < 1 || d > DatesCore.dim(gy, m)) throw DatesCore.invalid('存在しない日です', ComErrorCodes.noSuchDate);
    final n = DatesCore.toOrd(gy, m, d);
    if (_eraIndex(n, r) != g) throw DatesCore.invalid('その元号の期間にない日です', DatesErrorCodes.outsideEra);
    return DatesCore.dateOf(n);
  }

  /// 日付を元号の番号つきの 7 けた `GYYMMDD` にする（例 2022-04-01 → `"5040401"`）。
  /// 1873-01-01〜2099-12-31 の外は RANGE（[rule] より先）。
  static String toCode(Ymd date, [int rule = 0]) {
    try {
      return _origToCode(date, rule);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.warekiToCode, [lookDate(date), rule]);
      rethrow;
    }
  }

  static String _origToCode(Ymd date, [int rule = 0]) {
    final n = DatesCore.ordOf(date);
    DatesCore.eraOfOrd(n); // 1873〜2099 年の外は RANGE（rule より先）
    final r = _needRule(rule);
    final (g, yy) = _eraIndexYear(n, r);
    final (_, m, d) = DatesCore.fromOrd(n);
    return '$g${_pad2(yy)}${_pad2(m)}${_pad2(d)}';
  }

  /// 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。
  /// 決まりは [fromCode] と同じ。
  static String codeToYmd(String text, [int rule = 0]) {
    try {
      return _origCodeToYmd(text, rule);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.warekiCodeToYmd, [text, rule]);
      rethrow;
    }
  }

  static String _origCodeToYmd(String text, [int rule = 0]) {
    final (y, m, d) = DatesCore.fromOrd(DatesCore.ordOf(fromCode(text, rule)));
    return '${y.toString().padLeft(4, '0')}${_pad2(m)}${_pad2(d)}';
  }

  /// 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
  /// 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
  static String ymdToCode(String text, [int rule = 0]) {
    try {
      return _origYmdToCode(text, rule);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.warekiYmdToCode, [text, rule]);
      rethrow;
    }
  }

  static String _origYmdToCode(String text, [int rule = 0]) {
    if (text.length != 8 || !text.codeUnits.every((c) => c >= 48 && c <= 57)) {
      throw DatesCore.parseError('半角数字 8 けたで書いてください', DatesCalcErrorCodes.codeDigits);
    }
    final y = int.parse(text.substring(0, 4)), m = int.parse(text.substring(4, 6)), d = int.parse(text.substring(6, 8));
    if (y < 1 || m < 1 || m > 12 || d < 1 || d > DatesCore.dim(y, m)) throw DatesCore.invalid('存在しない日です', ComErrorCodes.noSuchDate);
    return toCode(DatesCore.dateOf(DatesCore.toOrd(y, m, d)), rule);
  }

  /// 元号の切り替わりのルールを選んで和暦の文字列にする。[style] は `dates.wareki.format` と同じ
  /// （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。rule 0 は `dates.wareki.format` と同じ答え。
  /// 1 では 2020-01-15 が 平成32年1月15日、令和は 2 年 4 月 1 日から。style・rule の範囲外は INVALID。
  static String formatWithRule(Ymd date, int style, int rule) {
    try {
      return _origFormatWithRule(date, style, rule);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.warekiFormatWithRule, [lookDate(date), style, rule]);
      rethrow;
    }
  }

  static String _origFormatWithRule(Ymd date, int style, int rule) {
    final n = DatesCore.ordOf(date);
    DatesCore.eraOfOrd(n); // 1873〜2099 年の外は RANGE（style・rule より先）
    if (style < 0 || style > 3) throw DatesCore.invalid('style は 0〜3 です', ComErrorCodes.badEnum);
    final r = _needRule(rule);
    final (g, ey) = _eraIndexYear(n, r);
    final (_, m, d) = DatesCore.fromOrd(n);
    final kanji = DatesCore.eras[g - 1].name, letter = DatesCore.eras[g - 1].abbr;
    switch (style) {
      case 0:
        return '$kanji${ey == 1 ? '元' : '$ey'}年$m月$d日';
      case 1:
        return '$kanji$ey年$m月$d日';
      case 2:
        return '$letter$ey.$m.$d';
      default:
        return '$letter${_pad2(ey)}.${_pad2(m)}.${_pad2(d)}';
    }
  }

  /// 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）。
  static String etoOfYear(int year) {
    try {
      return _origEtoOfYear(year);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcEtoOfYear, [year]);
      rethrow;
    }
  }

  static String _origEtoOfYear(int year) {
    DatesCore.needYear(year);
    final i = DatesCore.fmod(year - 4, 60); // 4 年が甲子
    return _stems[i % 10] + _branches[i % 12];
  }

  /// 日の干支（60 日の周期。2000-01-01 は戊午）。
  static String etoOfDay(Ymd date) {
    try {
      return _origEtoOfDay(date);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.calcEtoOfDay, [lookDate(date)]);
      rethrow;
    }
  }

  static String _origEtoOfDay(Ymd date) {
    final n = DatesCore.ordOf(date);
    final i = DatesCore.fmod(n + 1721425 + 49, 60); // 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
    return _stems[i % 10] + _branches[i % 12];
  }

  /// 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）。
  static int schoolGrade(Ymd birth, Ymd on) {
    try {
      return _origSchoolGrade(birth, on);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalcErrorLook.agesSchoolGrade, [lookDate(birth), lookDate(on)]);
      rethrow;
    }
  }

  static int _origSchoolGrade(Ymd birth, Ymd on) {
    final b = DatesCore.ordOf(birth), o = DatesCore.ordOf(on);
    if (o < b) throw DatesCore.invalid('基準日が生年月日より前です', DatesErrorCodes.baseBeforeBirth);
    final (by, bm, bd) = DatesCore.fromOrd(b);
    final (oy, om, _) = DatesCore.fromOrd(o);
    final schoolYear = om >= 4 ? oy : oy - 1;
    final entry = (bm < 4 || (bm == 4 && bd <= 1)) ? by + 6 : by + 7;
    final g = schoolYear - entry + 1;
    if (g < 1) return 0;
    return g > 12 ? 13 : g;
  }
}
