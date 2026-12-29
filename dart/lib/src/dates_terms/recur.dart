// 繰り返しの予定（関数 id `dates.terms.recur_next`）。
import '../bizcore/errors.dart';
import '../bizcore/num.dart';
import '../bizcore/spec.dart';
import '../dates_calendar/company_calendar.dart';
import 'terms_util.dart';
import '../bizcore/error_codes.dart';
import '../dates/error_codes.dart';
import '../dates_calendar/error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

const List<String> _recCommon = ['type', 'include', 'adjust'];
const Map<String, List<String>> _recKeys = {
  'daily': ['interval'],
  'weekly': ['interval', 'weekday'],
  'monthly_day': ['interval', 'day', 'short'],
  'monthly_end': ['interval'],
  'monthly_nth': ['interval', 'nth', 'weekday'],
  'monthly_bd': ['interval', 'nth'],
  'yearly': ['interval', 'month', 'day', 'short'],
};
const Map<String, int> _recIntervalMax = {
  'daily': 3700,
  'weekly': 520,
  'monthly_day': 120,
  'monthly_end': 120,
  'monthly_nth': 120,
  'monthly_bd': 120,
  'yearly': 100,
};
const List<String> _wd = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
const int _recScanLimit = 200000;
const int _recBack = 62; // 寄せた日が起点以降のものを数えるため、起点の何日前の予定から数え始めるか

class _Rule {
  String type = '';
  int interval = 1;
  int include = 0;
  int adjust = 0;
  String short = 'clip';
  List<int> weekdays = const [];
  int weekday = 0;
  int day = 0;
  int nth = 0;
  int month = 0;
}

_Rule _parseRule(String rule) {
  final allowed = <String>{..._recCommon};
  for (final ks in _recKeys.values) {
    allowed.addAll(ks);
  }
  final spec = parseSpec(rule, allowed);
  final typ = spec['type'];
  if (typ == null || !_recKeys.containsKey(typ)) throw invalid('type', '不正な値です', DatesTermsErrorCodes.badRule);
  for (final k in spec.keys) {
    if (!_recCommon.contains(k) && !_recKeys[typ]!.contains(k)) throw invalid(k, '不正な値です', DatesTermsErrorCodes.specKeyNotAllowed);
  }
  final r = _Rule()..type = typ;
  r.interval = specInt(spec, 'interval', lo: 1, hi: _recIntervalMax[typ], defaultValue: 1);
  r.include = specInt(spec, 'include', lo: 0, hi: 1, defaultValue: 0);
  r.adjust = specInt(spec, 'adjust', lo: 0, hi: 4, defaultValue: 0);
  if (_recKeys[typ]!.contains('short')) {
    final sh = spec['short'] ?? 'clip';
    if (sh != 'clip' && sh != 'skip') throw invalid('short', '不正な値です', DatesTermsErrorCodes.badRule);
    r.short = sh;
  }
  if (typ == 'weekly') {
    if (!spec.containsKey('weekday')) throw invalid('weekday', '不正な値です', DatesTermsErrorCodes.badRule);
    final items = spec['weekday']!.split(',');
    if (items.any((t) => !_wd.contains(t))) throw invalid('weekday', '不正な値です', DatesTermsErrorCodes.badRule);
    r.weekdays = (items.map((t) => _wd.indexOf(t) + 1).toSet().toList())..sort();
  }
  if (typ == 'monthly_day') {
    r.day = specInt(spec, 'day', lo: 1, hi: 31);
  }
  if (typ == 'monthly_nth') {
    final nth = specInt(spec, 'nth', lo: -5, hi: 5);
    if (nth == 0) throw invalid('nth', '不正な値です', DatesTermsErrorCodes.badRule);
    r.nth = nth;
    final wd = spec['weekday'];
    if (wd == null || !_wd.contains(wd)) throw invalid('weekday', '不正な値です', DatesTermsErrorCodes.badRule);
    r.weekday = _wd.indexOf(wd) + 1;
  }
  if (typ == 'monthly_bd') {
    final nth = specInt(spec, 'nth', lo: -23, hi: 23);
    if (nth == 0) throw invalid('nth', '不正な値です', DatesTermsErrorCodes.badRule);
    r.nth = nth;
  }
  if (typ == 'yearly') {
    r.month = specInt(spec, 'month', lo: 1, hi: 12);
    r.day = specInt(spec, 'day', lo: 1, hi: 31);
    if (r.day > DatesCore.dim(2000, r.month)) throw invalid('day', '不正な値です', DatesTermsErrorCodes.badRule);
  }
  return r;
}

/// anchor 以降で lo 以上の元の予定の日（寄せる前）を昇順に出す。9999-12-31 を超えたら終わり
Iterable<int> _candidates(_Rule r, int anchor, int lo, _Budget cal) sync* {
  final typ = r.type, itv = r.interval;
  var scans = 0;
  if (typ == 'daily') {
    var k = -fdiv(anchor - lo, itv);
    if (k < 0) k = 0;
    while (true) {
      final c = anchor + k * itv;
      if (c > DatesCore.maxOrd) return;
      yield c;
      k += 1;
    }
  }
  if (typ == 'weekly') {
    final w0 = anchor - (DatesCore.isoWd(anchor) - 1);
    final step = 7 * itv;
    var k = fdiv(lo - w0, step);
    if (k < 0) k = 0;
    while (true) {
      final base = w0 + k * step;
      if (base > DatesCore.maxOrd) return;
      for (final wd in r.weekdays) {
        final c = base + wd - 1;
        if (c >= anchor && c >= lo) {
          if (c > DatesCore.maxOrd) return;
          yield c;
        }
      }
      k += 1;
    }
  }
  final (ay, am, _) = DatesCore.fromOrd(anchor);
  if (typ == 'yearly') {
    var k = fdiv(DatesCore.fromOrd(lo).$1 - ay, itv);
    if (k < 0) k = 0;
    while (true) {
      final y = ay + k * itv;
      if (y > 9999) return;
      scans += 1;
      if (scans > _recScanLimit) throw rangeError('探す範囲が広すぎます', DatesTermsErrorCodes.searchTooWide);
      final mo = r.month, d = r.day;
      int? c;
      if (d <= DatesCore.dim(y, mo)) {
        c = DatesCore.toOrd(y, mo, d);
      } else if (r.short == 'clip') {
        c = DatesCore.toOrd(y, mo, DatesCore.dim(y, mo));
      }
      if (c != null && c >= anchor && c >= lo) yield c;
      k += 1;
    }
  }
  final idx0 = ay * 12 + am - 1;
  final (ly, lm, _) = DatesCore.fromOrd(lo);
  var k = fdiv(ly * 12 + lm - 1 - idx0, itv);
  if (k < 0) k = 0;
  while (true) {
    final t = idx0 + k * itv;
    final y = fdiv(t, 12);
    final m = fmod(t, 12) + 1;
    if (y > 9999) return;
    scans += 1;
    if (scans > _recScanLimit) throw rangeError('探す範囲が広すぎます', DatesTermsErrorCodes.searchTooWide);
    final dm = DatesCore.dim(y, m);
    int? c;
    if (typ == 'monthly_day') {
      if (r.day <= dm) {
        c = DatesCore.toOrd(y, m, r.day);
      } else if (r.short == 'clip') {
        c = DatesCore.toOrd(y, m, dm);
      }
    } else if (typ == 'monthly_end') {
      c = DatesCore.toOrd(y, m, dm);
    } else if (typ == 'monthly_nth') {
      final nth = r.nth, wd = r.weekday;
      int day;
      if (nth > 0) {
        final first = DatesCore.toOrd(y, m, 1);
        day = 1 + (wd - DatesCore.isoWd(first)) % 7 + (nth - 1) * 7;
      } else {
        final last = DatesCore.toOrd(y, m, dm);
        day = dm - (DatesCore.isoWd(last) - wd) % 7 - (-nth - 1) * 7;
      }
      if (day >= 1 && day <= dm) c = DatesCore.toOrd(y, m, day);
    } else {
      // monthly_bd
      try {
        c = cal.nthBd(y, m, r.nth);
      } on HikariKitDateException catch (e) {
        if (e.kind != DateErrorKind.invalid) rethrow;
      }
    }
    if (c != null && c >= anchor && c >= lo) yield c;
    k += 1;
  }
}

/// カレンダーを引く回数の上限（1 回の呼び出しで。休みが多い定義でも計算の時間を抑える。超えたら !RANGE）。
/// 数えるのは「その日が営業日か」を調べた回数: 寄せる（その日 1 回＋次・前へ 1 日ずつ）と、第 n 営業日（月の頭か末から 1 日ずつ）。
const int recBdBudget = 300000;

/// カレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める（手本 tools/dates_terms_ref.py の _Budget と同じ順で数える）。
class _Budget {
  final Object cal;
  int n = 0;
  _Budget(this.cal);

  bool bd(int d) {
    n += 1;
    if (n > recBdBudget) throw rangeError('カレンダーを調べる回数が多すぎます', DatesTermsErrorCodes.searchTooWide);
    return isBusinessDay(cal, d);
  }

  int step(int d, int direction) {
    var c = d;
    for (var i = 0; i < DatesCore.listLimit; i++) {
      c += direction;
      if (c < DatesCore.minOrd || c > DatesCore.maxOrd) throw rangeError('範囲の外です', DatesErrorCodes.dateOutOfRange);
      if (bd(c)) return c;
    }
    throw rangeError('範囲の外です', DatesCalendarErrorCodes.noBusinessDayInLimit);
  }

  int _ym(int d) {
    final (y, m, _) = DatesCore.fromOrd(d);
    return y * 100 + m;
  }

  int adjust(int d, int mode) {
    if (mode == 0 || bd(d)) return d;
    if (mode == 1) return step(d, 1);
    if (mode == 2) return step(d, -1);
    final ym = _ym(d);
    if (mode == 3) {
      final f = step(d, 1);
      return _ym(f) == ym ? f : step(d, -1);
    }
    final p = step(d, -1);
    return _ym(p) == ym ? p : step(d, 1);
  }

  int nthBd(int y, int m, int k) {
    if (k == 0) throw DatesCore.invalid('n が 0 です', DatesErrorCodes.notEnoughBusinessDays);
    final (first, last) = CompanyCalendar.internalMonthRange(y, m);
    var c = 0;
    final want = k < 0 ? -k : k;
    if (k > 0) {
      for (var d = first; d <= last; d++) {
        if (bd(d)) {
          c += 1;
          if (c == want) return d;
        }
      }
    } else {
      for (var d = last; d >= first; d--) {
        if (bd(d)) {
          c += 1;
          if (c == want) return d;
        }
      }
    }
    throw DatesCore.invalid('その月に無い営業日です', DatesErrorCodes.notEnoughBusinessDays);
  }
}

/// 繰り返しの予定（関数 id `dates.terms.recur_next`）。
abstract final class Recur {
  /// 規則 [rule]（`type=monthly_nth;nth=2;weekday=tue` など）の予定を、起点 [anchor] から数えて [fromDate] より後
  /// （`include=1` ならその日も）の [n] 件（1〜3700）返す。休みの日の寄せ方は規則の `adjust`。9999-12-31 までに n 件なければ !RANGE。
  static List<Ymd> recurNext(String rule, Ymd anchor, Ymd fromDate, int n, String calendar) {
    try {
      return _origRecurNext(rule, anchor, fromDate, n, calendar);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsRecurNext, [rule, lookDate(anchor), lookDate(fromDate), n, calendar]);
      rethrow;
    }
  }

  static List<Ymd> _origRecurNext(String rule, Ymd anchor, Ymd fromDate, int n, String calendar) {
    final r = _parseRule(rule);
    if (n < 1) throw invalid(null, '個数は 1 以上です', DatesTermsErrorCodes.badCount);
    if (n > listLimit) throw rangeError('個数は 3700 までです', BizcoreErrorCodes.tooManyItems);
    final cal = _Budget(parseCalendar(calendar));
    final a = DatesCore.ordOf(anchor), f = DatesCore.ordOf(fromDate);
    final lo = a > f + (r.include != 0 ? 0 : 1) ? a : f + (r.include != 0 ? 0 : 1);
    final rawLo = a > lo - _recBack ? a : lo - _recBack;
    final out = <Ymd>[];
    var last = 0;
    for (final c in _candidates(r, a, rawLo, cal)) {
      final adj = cal.adjust(c, r.adjust);
      if (adj <= last) continue;
      last = adj;
      if (adj >= lo) {
        out.add(DatesCore.dateOf(adj));
        if (out.length == n) return out;
      }
    }
    throw rangeError('予定が 9999-12-31 までに足りません', DatesErrorCodes.dateOutOfRange);
  }
}
