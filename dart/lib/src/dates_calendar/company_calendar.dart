import '../dates_calc/core.dart';
import 'hikarikit_calendar_exception.dart';
import '../com_error_codes.dart';
import '../dates/error_codes.dart';
import '../dates_calc/error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 会社のカレンダー：文字で書いた定義（`base=std;weekly=wed;dates=…`）から営業日を数える・探す・動かす／営業時間で期限を求める。
///
/// 定義の書き方・誤りの場所つきの INVALID（[HikariKitCalendarException.where]）は `docs/dates-ext.md`。
/// 祝日を使う定義（`holiday=jp`・`base` が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。
/// 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
/// 関数 id は `dates.calendar.*`。最後の引数 `calendar` が定義の文字列。
abstract final class CompanyCalendar {
  // ---- adjust の寄せ方（既存の `Adjust` と同じ番号）
  static const int adjustNone = 0;
  static const int adjustNext = 1;
  static const int adjustPrev = 2;

  /// 翌営業日（月をまたぐなら前営業日）
  static const int adjustNextOrPrev = 3;

  /// 前営業日（月をまたぐなら翌営業日）
  static const int adjustPrevOrNext = 4;

  static const List<String> _calWd = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  static const List<String> _calNames = ['base', 'weekly', 'nth', 'yearly', 'holiday', 'dates', 'work'];
  static const List<String> _calBases = ['none', 'std', 'bank', 'gov'];
  static const List<String> _nthHeads = ['1', '2', '3', '4', '5', '-1', '-2', '-3', '-4', '-5'];

  static const int _semi = 0x3B, _comma = 0x2C, _eq = 0x3D, _dotc = 0x2E, _hyphen = 0x2D, _colon = 0x3A, _space = 0x20;

  // ---------------------------------------------------------------- 定義の読み取り
  static bool _isWs(int c) => c == 0x20 || c == 0x09 || c == 0x0D || c == 0x0A || c == 0x3000;

  /// 区切りで分ける（空の要素も残す。Python の split と同じ）
  static List<List<int>> _split(List<int> s, int sep) {
    final out = <List<int>>[];
    var cur = <int>[];
    for (final c in s) {
      if (c == sep) {
        out.add(cur);
        cur = <int>[];
      } else {
        cur.add(c);
      }
    }
    out.add(cur);
    return out;
  }

  /// 2 文字の区切り `..` で分ける
  static List<List<int>> _splitDots(List<int> s) {
    final out = <List<int>>[];
    var cur = <int>[];
    var i = 0;
    while (i < s.length) {
      if (s[i] == _dotc && i + 1 < s.length && s[i + 1] == _dotc) {
        out.add(cur);
        cur = <int>[];
        i += 2;
      } else {
        cur.add(s[i]);
        i += 1;
      }
    }
    out.add(cur);
    return out;
  }

  static List<List<int>> _items(List<int> value) => value.isEmpty ? [] : _split(value, _comma);

  static (int, int) _parseMd(List<int> t, String name, int idx) {
    if (t.length != 5 || t[2] != _hyphen || !DatesCore.isdig(t, 0, 2) || !DatesCore.isdig(t, 3, 5)) {
      throw HikariKitCalendarException.invalidAt('$name:$idx', DatesCalendarErrorCodes.badYearlyItem);
    }
    final m = DatesCore.digVal(t, 0, 2), d = DatesCore.digVal(t, 3, 5);
    if (m < 1 || m > 12 || d < 1 || d > DatesCore.dim(2000, m)) {
      // 2/29 は書いてよい（うるう年だけ休み）
      throw HikariKitCalendarException.invalidAt('$name:$idx', DatesCalendarErrorCodes.badYearlyItem);
    }
    return (m, d);
  }

  static (int, int) _parseDateItem(List<int> t, String name, int idx) {
    final parts = _splitDots(t);
    if (parts.length > 2) throw HikariKitCalendarException.invalidAt('$name:$idx', DatesCalendarErrorCodes.badDateItem);
    final int a, b;
    try {
      a = DatesCore.parseIso(parts[0]);
      b = parts.length == 1 ? a : DatesCore.parseIso(parts[1]);
    } on HikariKitDateException {
      throw HikariKitCalendarException.invalidAt('$name:$idx', DatesCalendarErrorCodes.badDateItem);
    }
    if (a > b) throw HikariKitCalendarException.invalidAt('$name:$idx', DatesCalendarErrorCodes.badDateItem);
    return (a, b);
  }

  static String _fmtMd((int, int) t) => '${DatesCore.zpad(t.$1, 2)}-${DatesCore.zpad(t.$2, 2)}';

  static String _fmtRanges(List<(int, int)> v) => v
      .map((r) => r.$1 == r.$2 ? DatesCore.fmtDate(r.$1) : '${DatesCore.fmtDate(r.$1)}..${DatesCore.fmtDate(r.$2)}')
      .join(',');

  static int _cmpPair((int, int) a, (int, int) b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2);

  /// カレンダーの定義を読む。決め: 空の区切り（末尾の `;` など）は無視。`名前` だけで `=` が無いものは INVALID@名前。
  /// 値が空の `weekly=` などの並びは「なし」、`base=`・`holiday=` は INVALID@名前。
  static _Cal _parseCalendar(String text) {
    final cal = _Cal();
    final s = [for (final c in text.runes) if (!_isWs(c)) c];
    final seen = <String>{};
    for (final seg in _split(s, _semi)) {
      if (seg.isEmpty) continue;
      final eq = seg.indexOf(_eq);
      final name = DatesCore.str(eq < 0 ? seg : seg.sublist(0, eq));
      final value = eq < 0 ? <int>[] : seg.sublist(eq + 1);
      if (!_calNames.contains(name)) throw HikariKitCalendarException.invalidAt(name, DatesCalendarErrorCodes.unknownOrDuplicateName);
      if (seen.contains(name)) throw HikariKitCalendarException.invalidAt(name, DatesCalendarErrorCodes.unknownOrDuplicateName);
      seen.add(name);
      if (eq < 0) throw HikariKitCalendarException.invalidAt(name, DatesCalendarErrorCodes.missingEquals);
      final v = DatesCore.str(value);
      switch (name) {
        case 'base':
          if (!_calBases.contains(v)) throw HikariKitCalendarException.invalidAt(name, DatesCalendarErrorCodes.badBaseOrHoliday);
          cal.base = v;
        case 'holiday':
          if (v != 'jp' && v != 'none') throw HikariKitCalendarException.invalidAt(name, DatesCalendarErrorCodes.badBaseOrHoliday);
          cal.holiday = v;
        case 'weekly':
          final got = <int>{};
          var k = 0;
          for (final t in _items(value)) {
            k++;
            final w = _calWd.indexOf(DatesCore.str(t));
            if (w < 0) throw HikariKitCalendarException.invalidAt('weekly:$k', DatesCalendarErrorCodes.badWeeklyOrNth);
            got.add(w + 1);
          }
          cal.weekly = got.toList()..sort();
        case 'nth':
          final got = <(int, int)>{}; // (曜日, n)（曜日・n の順に並べるため）
          var k = 0;
          for (final t in _items(value)) {
            k++;
            final w = DatesCore.str(t.length >= 3 ? t.sublist(t.length - 3) : t);
            final head = t.length >= 3 ? DatesCore.str(t.sublist(0, t.length - 3)) : '';
            final wi = _calWd.indexOf(w);
            if (wi < 0 || !_nthHeads.contains(head)) throw HikariKitCalendarException.invalidAt('nth:$k', DatesCalendarErrorCodes.badWeeklyOrNth);
            got.add((wi + 1, int.parse(head)));
          }
          final sorted = got.toList()..sort(_cmpPair);
          cal.nth = [for (final (w, n) in sorted) (n, w)];
        case 'yearly':
          final got = <String, ((int, int), (int, int))>{};
          var k = 0;
          for (final t in _items(value)) {
            k++;
            final parts = _splitDots(t);
            if (parts.length > 2) throw HikariKitCalendarException.invalidAt('yearly:$k', DatesCalendarErrorCodes.badYearlyItem);
            final a = _parseMd(parts[0], 'yearly', k);
            final b = parts.length == 1 ? a : _parseMd(parts[1], 'yearly', k);
            got['${_fmtMd(a)}..${_fmtMd(b)}'] = (a, b);
          }
          final keys = got.keys.toList()..sort(); // 'MM-DD..MM-DD' の文字列順 = (始め, 終わり) の順
          cal.yearly = [for (final key in keys) got[key]!];
        default: // dates / work
          final got = <(int, int)>{};
          var k = 0;
          for (final t in _items(value)) {
            k++;
            got.add(_parseDateItem(t, name, k));
          }
          final sorted = got.toList()..sort(_cmpPair);
          if (name == 'dates') {
            cal.dates = sorted;
          } else {
            cal.work = sorted;
          }
      }
    }
    cal.usesHoliday = cal.base != 'none' || cal.holiday == 'jp';
    // 決まった形
    final parts = <String>[];
    if (seen.contains('base')) parts.add('base=${cal.base}');
    if (cal.weekly.isNotEmpty) parts.add('weekly=${cal.weekly.map((w) => _calWd[w - 1]).join(',')}');
    if (cal.nth.isNotEmpty) parts.add('nth=${cal.nth.map((x) => '${x.$1}${_calWd[x.$2 - 1]}').join(',')}');
    if (cal.yearly.isNotEmpty) {
      parts.add('yearly=${cal.yearly.map((r) => r.$1 == r.$2 ? _fmtMd(r.$1) : '${_fmtMd(r.$1)}..${_fmtMd(r.$2)}').join(',')}');
    }
    if (seen.contains('holiday')) parts.add('holiday=${cal.holiday}');
    if (cal.dates.isNotEmpty) parts.add('dates=${_fmtRanges(cal.dates)}');
    if (cal.work.isNotEmpty) parts.add('work=${_fmtRanges(cal.work)}');
    cal.text = parts.join(';');
    return cal;
  }

  // ---------------------------------------------------------------- 休みの判定
  static bool _inRanges(int n, List<(int, int)> rs) {
    for (final r in rs) {
      if (r.$1 <= n && n <= r.$2) return true;
    }
    return false;
  }

  static String? _closedReason(_Cal cal, int n) {
    if (_inRanges(n, cal.work)) return null; // 決め: work に当たれば祝日の範囲も見ずに営業日
    final (y, m, d) = DatesCore.fromOrd(n);
    if (cal.usesHoliday && (y < DatesCore.holMin || y > DatesCore.holMax)) throw DatesCore.rangeError('日付が範囲外です', DatesErrorCodes.holidayYearOutOfRange);
    final w = DatesCore.isoWd(n);
    if (cal.base != 'none') {
      if (w == 6) return '土曜';
      if (w == 7) return '日曜';
    }
    if (cal.usesHoliday) {
      final h = DatesCore.holidayName(n);
      if (h != null) return h;
    }
    if (cal.base == 'bank' && ((m == 12 && d == 31) || (m == 1 && d <= 3))) return '年末年始';
    if (cal.base == 'gov' && ((m == 12 && d >= 29) || (m == 1 && d <= 3))) return '年末年始';
    if (cal.weekly.contains(w)) return '毎週';
    if (cal.nth.isNotEmpty) {
      final k = (d - 1) ~/ 7 + 1;
      final back = (DatesCore.dim(y, m) - d) ~/ 7 + 1;
      for (final (nn, ww) in cal.nth) {
        if (ww == w && (k == nn || back == -nn)) {
          final k1 = String.fromCharCode(DatesCore.wdKanjiRunes[w - 1]);
          if (nn > 0) return '第$nn$k1曜';
          if (nn == -1) return '最終$k1曜';
          return '後ろから第${-nn}$k1曜';
        }
      }
    }
    for (final r in cal.yearly) {
      final a = r.$1, b = r.$2;
      final c = _cmpPair((m, d), a) >= 0;
      final e = _cmpPair((m, d), b) <= 0;
      if (_cmpPair(a, b) <= 0 ? (c && e) : (c || e)) return '毎年';
    }
    if (_inRanges(n, cal.dates)) return '指定日';
    return null;
  }

  static bool _isBd(_Cal cal, int n) => _closedReason(cal, n) == null;

  /// [n] の次（[direction]=1）か前（-1）の営業日。LIST_LIMIT 日探して無ければ RANGE
  static int _step(_Cal cal, int n, int direction) {
    var c = n;
    for (var i = 0; i < DatesCore.listLimit; i++) {
      c += direction;
      if (c < DatesCore.minOrd || c > DatesCore.maxOrd) throw DatesCore.rangeError('日付が範囲外です', DatesErrorCodes.dateOutOfRange);
      if (_isBd(cal, c)) return c;
    }
    throw DatesCore.rangeError('日付が範囲外です', DatesCalendarErrorCodes.noBusinessDayInLimit);
  }

  static (int, int) _monthRange(int y, int m) {
    DatesCore.needMonth(m);
    DatesCore.needYear(y);
    final first = DatesCore.toOrd(y, m, 1);
    return (first, first + DatesCore.dim(y, m) - 1);
  }

  static int _nthBd(_Cal cal, int y, int m, int k) {
    if (k == 0) throw HikariKitCalendarException.invalidAt(null, DatesErrorCodes.badNthOrMonth);
    final (first, last) = _monthRange(y, m);
    var c = 0;
    var n = k > 0 ? first : last;
    final stepBy = k > 0 ? 1 : -1;
    final want = k > 0 ? k : -k;
    while (n >= first && n <= last) {
      if (_isBd(cal, n)) {
        c += 1;
        if (c == want) return n;
      }
      n += stepBy;
    }
    throw HikariKitCalendarException.invalidAt(null, DatesErrorCodes.notEnoughBusinessDays);
  }

  // ---------------------------------------------------------------- 営業時間
  /// 営業時間の定義 `09:00-12:00,13:00-18:00` → [(開始の分, 終了の分)]。誤りは INVALID。
  /// 決め: 空白は許さない（空白があれば INVALID）。時間帯が接している（09:00-12:00,12:00-13:00）のは可。
  static List<(int, int)> _parseHours(String text) {
    final t = text.runes.toList();
    if (t.isEmpty) throw HikariKitCalendarException.invalidAt(null, DatesCalendarErrorCodes.badHours);
    final out = <(int, int)>[];
    for (final part in _split(t, _comma)) {
      if (part.length != 11 || part[5] != _hyphen) throw HikariKitCalendarException.invalidAt(null, DatesCalendarErrorCodes.badHours);
      final a = _hm(part.sublist(0, 5), false, DatesCalendarErrorCodes.badHours), b = _hm(part.sublist(6), true, DatesCalendarErrorCodes.badHours);
      if (a >= b || (out.isNotEmpty && a < out.last.$2)) throw HikariKitCalendarException.invalidAt(null, DatesCalendarErrorCodes.badHours);
      out.add((a, b));
    }
    return out;
  }

  static int _hm(List<int> t, bool allow24, String code) {
    if (t.length != 5 || t[2] != _colon || !DatesCore.isdig(t, 0, 2) || !DatesCore.isdig(t, 3, 5)) {
      throw HikariKitCalendarException.invalidAt(null, code);
    }
    final h = DatesCore.digVal(t, 0, 2), mi = DatesCore.digVal(t, 3, 5);
    if (mi > 59 || h > 24 || (h == 24 && (mi != 0 || !allow24))) throw HikariKitCalendarException.invalidAt(null, code);
    return h * 60 + mi;
  }

  /// `YYYY-MM-DD HH:MM` → (通日, 0 時からの分)。形の誤りは INVALID
  static (int, int) _parseDt(String text) {
    final s = text.runes.toList();
    if (s.length != 16 || s[10] != _space) throw HikariKitCalendarException.invalidAt(null, DatesCalendarErrorCodes.badDatetime);
    final n = DatesCore.parseIso(s.sublist(0, 10));
    return (n, _hm(s.sublist(11), false, DatesCalendarErrorCodes.badDatetime));
  }

  static String _fmtDt(int n0, int hm0) {
    var n = n0, h = hm0;
    if (h >= 1440) {
      n += 1;
      h -= 1440;
      DatesCore.chk(n);
    }
    return '${DatesCore.fmtDate(n)} ${DatesCore.zpad(h ~/ 60, 2)}:${DatesCore.zpad(h % 60, 2)}';
  }

  // ---------------------------------------------------------------- 内部用（他のモジュールの部品。公開 API ではない）
  /// 定義を読み込む（誤りは [HikariKitCalendarException]）。戻り値は他の内部用の関数に渡す
  static Object internalParse(String text) => _parseCalendar(text);

  /// 読み込んだ定義 [cal] で、通日 [n] が営業日か
  static bool internalIsBd(Object cal, int n) => _isBd(cal as _Cal, n);

  /// 読み込んだ定義 [cal] で、[n] の次（[direction]=1）・前（-1）の営業日（通日）
  static int internalStep(Object cal, int n, int direction) => _step(cal as _Cal, n, direction);

  /// y 年 m 月の (初日, 末日)（通日）
  static (int, int) internalMonthRange(int y, int m) => _monthRange(y, m);

  /// 営業時間の定義 → [(開始の分, 終了の分)]
  static List<(int, int)> internalParseHours(String text) => _parseHours(text);

  /// `YYYY-MM-DD HH:MM` → (通日, 0 時からの分)
  static (int, int) internalParseDt(String text) => _parseDt(text);

  // ---------------------------------------------------------------- 公開
  /// 定義を検査して決まった形に並べ直す。誤りは [HikariKitCalendarException]（where に場所）。
  static String normalize(String calendar) {
    try {
      return _origNormalize(calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarNormalize, [calendar]);
      rethrow;
    }
  }

  static String _origNormalize(String calendar) => _parseCalendar(calendar).text;

  /// 営業日か
  static bool isBusinessDay(Ymd date, String calendar) {
    try {
      return _origIsBusinessDay(date, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarIsBusinessDay, [lookDate(date), calendar]);
      rethrow;
    }
  }

  static bool _origIsBusinessDay(Ymd date, String calendar) {
    final n = DatesCore.ordOf(date);
    return _isBd(_parseCalendar(calendar), n);
  }

  /// 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら null。
  static String? closedReason(Ymd date, String calendar) {
    try {
      return _origClosedReason(date, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarClosedReason, [lookDate(date), calendar]);
      rethrow;
    }
  }

  static String? _origClosedReason(Ymd date, String calendar) {
    final n = DatesCore.ordOf(date);
    return _closedReason(_parseCalendar(calendar), n);
  }

  /// 翌営業日
  static Ymd nextBusinessDay(Ymd date, String calendar) {
    try {
      return _origNextBusinessDay(date, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarNextBusinessDay, [lookDate(date), calendar]);
      rethrow;
    }
  }

  static Ymd _origNextBusinessDay(Ymd date, String calendar) {
    final n = DatesCore.ordOf(date);
    return DatesCore.dateOf(_step(_parseCalendar(calendar), n, 1));
  }

  /// 前営業日
  static Ymd prevBusinessDay(Ymd date, String calendar) {
    try {
      return _origPrevBusinessDay(date, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarPrevBusinessDay, [lookDate(date), calendar]);
      rethrow;
    }
  }

  static Ymd _origPrevBusinessDay(Ymd date, String calendar) {
    final n = DatesCore.ordOf(date);
    return DatesCore.dateOf(_step(_parseCalendar(calendar), n, -1));
  }

  /// [n] 営業日後（起点は数えない。n=0 は起点のまま、負なら前）。
  static Ymd addBusinessDays(Ymd date, int n, String calendar) {
    try {
      return _origAddBusinessDays(date, n, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarAddBusinessDays, [lookDate(date), n, calendar]);
      rethrow;
    }
  }

  static Ymd _origAddBusinessDays(Ymd date, int n, String calendar) {
    var cur = DatesCore.ordOf(date);
    final cal = _parseCalendar(calendar);
    final s = n >= 0 ? 1 : -1;
    var left = n.abs();
    while (left > 0) {
      cur = _step(cal, cur, s);
      left -= 1;
    }
    return DatesCore.dateOf(cur);
  }

  /// 休みの日を営業日に寄せる（[mode] は 0〜4。[adjustNone] ほか）。
  static Ymd adjust(Ymd date, int mode, String calendar) {
    try {
      return _origAdjust(date, mode, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarAdjust, [lookDate(date), mode, calendar]);
      rethrow;
    }
  }

  static Ymd _origAdjust(Ymd date, int mode, String calendar) {
    final n = DatesCore.ordOf(date);
    if (mode < 0 || mode > 4) throw HikariKitCalendarException.invalidAt(null, ComErrorCodes.badEnum); // 列挙の番号の誤りは、定義の誤りより先
    final cal = _parseCalendar(calendar);
    if (mode == 0 || _isBd(cal, n)) return date;
    if (mode == 1) return DatesCore.dateOf(_step(cal, n, 1));
    if (mode == 2) return DatesCore.dateOf(_step(cal, n, -1));
    final (y0, m0, _) = DatesCore.fromOrd(n);
    if (mode == 3) {
      final f = _step(cal, n, 1);
      final (fy, fm, _) = DatesCore.fromOrd(f);
      return DatesCore.dateOf((fy == y0 && fm == m0) ? f : _step(cal, n, -1));
    }
    final p = _step(cal, n, -1);
    final (py, pm, _) = DatesCore.fromOrd(p);
    return DatesCore.dateOf((py == y0 && pm == m0) ? p : _step(cal, n, 1));
  }

  /// 両端を含む営業日数。[from] が後なら負。
  static int countBusinessDays(Ymd from, Ymd to, String calendar) {
    try {
      return _origCountBusinessDays(from, to, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarCountBusinessDays, [lookDate(from), lookDate(to), calendar]);
      rethrow;
    }
  }

  static int _origCountBusinessDays(Ymd from, Ymd to, String calendar) {
    var a = DatesCore.ordOf(from), b = DatesCore.ordOf(to);
    final cal = _parseCalendar(calendar);
    var sign = 1;
    if (a > b) {
      final t = a;
      a = b;
      b = t;
      sign = -1;
    }
    var c = 0;
    for (var n = a; n <= b; n++) {
      if (_isBd(cal, n)) c += 1;
    }
    return c * sign;
  }

  /// 期間の営業日の一覧（3,700 個を超えると RANGE）。
  static List<Ymd> listBusinessDays(Ymd from, Ymd to, String calendar) {
    try {
      return _origListBusinessDays(from, to, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarListBusinessDays, [lookDate(from), lookDate(to), calendar]);
      rethrow;
    }
  }

  static List<Ymd> _origListBusinessDays(Ymd from, Ymd to, String calendar) {
    final a = DatesCore.ordOf(from), b = DatesCore.ordOf(to);
    final cal = _parseCalendar(calendar);
    final out = <Ymd>[];
    for (var n = a; n <= b; n++) {
      if (_isBd(cal, n)) {
        out.add(DatesCore.dateOf(n));
        if (out.length > DatesCore.listLimit) throw DatesCore.rangeError('日付が範囲外です', DatesCalcErrorCodes.listTooLong);
      }
    }
    return out;
  }

  /// 休みの日と理由の表 `[[YYYY-MM-DD, 理由], ...]`。
  static List<List<String>> listClosedDays(Ymd from, Ymd to, String calendar) {
    try {
      return _origListClosedDays(from, to, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarListClosedDays, [lookDate(from), lookDate(to), calendar]);
      rethrow;
    }
  }

  static List<List<String>> _origListClosedDays(Ymd from, Ymd to, String calendar) {
    final a = DatesCore.ordOf(from), b = DatesCore.ordOf(to);
    final cal = _parseCalendar(calendar);
    final out = <List<String>>[];
    for (var n = a; n <= b; n++) {
      final r = _closedReason(cal, n);
      if (r != null) {
        out.add([DatesCore.fmtDate(n), r]);
        if (out.length > DatesCore.listLimit) throw DatesCore.rangeError('日付が範囲外です', DatesCalcErrorCodes.listTooLong);
      }
    }
    return out;
  }

  /// 月の営業日数
  static int businessDaysInMonth(int year, int month, String calendar) {
    try {
      return _origBusinessDaysInMonth(year, month, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarBusinessDaysInMonth, [year, month, calendar]);
      rethrow;
    }
  }

  static int _origBusinessDaysInMonth(int year, int month, String calendar) {
    final cal = _parseCalendar(calendar);
    final (first, last) = _monthRange(year, month);
    var c = 0;
    for (var n = first; n <= last; n++) {
      if (_isBd(cal, n)) c += 1;
    }
    return c;
  }

  /// 月の [n] 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID。
  static Ymd nthBusinessDay(int year, int month, int n, String calendar) {
    try {
      return _origNthBusinessDay(year, month, n, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarNthBusinessDay, [year, month, n, calendar]);
      rethrow;
    }
  }

  static Ymd _origNthBusinessDay(int year, int month, int n, String calendar) =>
      DatesCore.dateOf(_nthBd(_parseCalendar(calendar), year, month, n));

  /// 月の最終営業日
  static Ymd lastBusinessDay(int year, int month, String calendar) {
    try {
      return _origLastBusinessDay(year, month, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarLastBusinessDay, [year, month, calendar]);
      rethrow;
    }
  }

  static Ymd _origLastBusinessDay(int year, int month, String calendar) =>
      DatesCore.dateOf(_nthBd(_parseCalendar(calendar), year, month, -1));

  /// 営業時間だけを数えて [minutes] 分後の日時（`YYYY-MM-DD HH:MM`）。[hours] は `09:00-12:00,13:00-18:00` の形。
  static String addBusinessMinutes(String datetime, int minutes, String hours, String calendar) {
    try {
      return _origAddBusinessMinutes(datetime, minutes, hours, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarAddBusinessMinutes, [datetime, minutes, hours, calendar]);
      rethrow;
    }
  }

  static String _origAddBusinessMinutes(String datetime, int minutes, String hours, String calendar) {
    final (n, t0) = _parseDt(datetime);
    if (minutes < 0) throw HikariKitCalendarException.invalidAt(null, DatesCalendarErrorCodes.negativeMinutes);
    final periods = _parseHours(hours);
    final cal = _parseCalendar(calendar);
    var day = n;
    var t = t0;
    if (!_isBd(cal, day)) {
      day = _step(cal, day, 1);
      t = 0;
    }
    var remaining = minutes;
    while (true) {
      for (final (s, e) in periods) {
        if (e <= t) continue; // もう終わった時間帯
        final start = s > t ? s : t;
        if (remaining <= e - start) return _fmtDt(day, start + remaining);
        remaining -= e - start;
      }
      day = _step(cal, day, 1);
      t = 0;
    }
  }

  /// 2 つの日時の間の営業時間（分）。[fromDatetime] が後なら負。
  static int businessMinutesBetween(String fromDatetime, String toDatetime, String hours, String calendar) {
    try {
      return _origBusinessMinutesBetween(fromDatetime, toDatetime, hours, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesCalendarErrorLook.calendarBusinessMinutesBetween, [fromDatetime, toDatetime, hours, calendar]);
      rethrow;
    }
  }

  static int _origBusinessMinutesBetween(String fromDatetime, String toDatetime, String hours, String calendar) {
    var a = _parseDt(fromDatetime);
    var b = _parseDt(toDatetime);
    final periods = _parseHours(hours);
    final cal = _parseCalendar(calendar);
    var sign = 1;
    if (a.$1 > b.$1 || (a.$1 == b.$1 && a.$2 > b.$2)) {
      final t = a;
      a = b;
      b = t;
      sign = -1;
    }
    var total = 0;
    for (var n = a.$1; n <= b.$1; n++) {
      if (!_isBd(cal, n)) continue;
      final lo = n == a.$1 ? a.$2 : 0;
      final hi = n == b.$1 ? b.$2 : 1440;
      for (final (s, e) in periods) {
        final v = (e < hi ? e : hi) - (s > lo ? s : lo);
        if (v > 0) total += v;
      }
    }
    return total * sign;
  }
}

/// 読み込んだカレンダーの定義
class _Cal {
  String base = 'none';

  /// ISO の曜日（昇順）
  List<int> weekly = [];

  /// (n, 曜日)（曜日・n の昇順）
  List<(int, int)> nth = [];

  /// ((月, 日), (月, 日))（昇順）
  List<((int, int), (int, int))> yearly = [];
  String holiday = 'none';
  List<(int, int)> dates = [];
  List<(int, int)> work = [];
  String text = '';
  bool usesHoliday = false;
}
