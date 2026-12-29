/// 期間・分類の集計（aggregate.period.*・age.*・histogram.*・cross.*・group.*）。
/// 小数は文字列で受け渡し、浮動小数点を使わない。仕様は docs/analytics.md・docs/analytics-design.md。
library;

import '../bizcore/bizcore.dart';
import '../dates_calc/core.dart';
import '../dates_calc/date_calc.dart';
import '../dates_terms/terms.dart';
import 'error_codes.dart';
import '../bizcore/error_codes.dart';
import '../com_error_codes.dart';
import '../dates_calc/error_codes.dart';
import '../com_error_detail.dart';

const int _spanMax = 36600; // 期間の一覧・欠けた期間の補いで数える日数の上限
const int _ageMax = 200;
const int _histMax = 10000;

final RegExp _iso = RegExp(r'^([0-9]{4})-([0-9]{2})-([0-9]{2})$');

/// YYYY-MM-DD（ゼロ埋め・半角）→ 通日。形の誤り・存在しない日・0000 年は !INVALID。
int _pdate(String s) {
  final m = _iso.firstMatch(s);
  if (m == null) throw invalid(null, '日付の形が不正です', DatesCalcErrorCodes.dateFormat);
  final y = int.parse(m.group(1)!), mo = int.parse(m.group(2)!), d = int.parse(m.group(3)!);
  if (y < 1 || mo < 1 || mo > 12 || d < 1 || d > DatesCore.dim(y, mo)) throw invalid(null, '存在しない日付です', ComErrorCodes.noSuchDate);
  return DatesCore.toOrd(y, mo, d);
}

Ymd _ymd(int n) {
  final (y, m, d) = DatesCore.fromOrd(n);
  return Ymd(y, m, d);
}

(List<int>, int) _colDec(List<List<String>> rows, int c) {
  final ps = <(int, int)>[];
  for (final r in rows) {
    if (r.length <= c) throw invalid(null, '行の列が足りません', AggregateErrorCodes.rowTooShort);
    ps.add(parseDec(r[c]));
  }
  if (ps.isEmpty) return (<int>[], 0);
  var S = 0;
  for (final p in ps) {
    if (p.$2 > S) S = p.$2;
  }
  return ([for (final p in ps) rescale(p.$1, p.$2, S)], S);
}

const List<String> _periodKnown = ['start', 'closing', 'naming', 'fill'];

/// 指定を読む。年度の始まりの月 start は単位 3〜5、締め日 closing は単位 7 で必須（既定値を持たない）。
(int, int, int, int) _periodArgs(String spec, int unit) {
  final sp = parseSpec(spec, _periodKnown);
  if ((unit == 3 || unit == 4 || unit == 5) && !sp.containsKey('start')) throw invalid('start', 'start が必要です', BizcoreErrorCodes.specMissingName);
  if (unit == 7 && !sp.containsKey('closing')) throw invalid('closing', 'closing が必要です', BizcoreErrorCodes.specMissingName);
  final start = specInt(sp, 'start', lo: 1, hi: 12, defaultValue: 4);
  final closing = specInt(sp, 'closing', lo: 0, hi: 31, defaultValue: 31);
  final naming = specInt(sp, 'naming', lo: 0, hi: 1, defaultValue: 0);
  if (unit == 7 && naming == 1 && closing > 28) throw invalid('naming', 'naming=1 の締め日は 0〜28 です', AggregateErrorCodes.badNamingClosing);
  final fill = specInt(sp, 'fill', lo: 0, hi: 1, defaultValue: 0);
  return (start, closing, naming, fill);
}

int _needUnit(int unit) {
  if (unit < 0 || unit > 7) throw invalid(null, '単位は 0〜7 です', ComErrorCodes.badEnum);
  return unit;
}

String _z(int v, int w) => v.toString().padLeft(w, '0');

String _periodLabel(int n, int unit, int start, int closing, int naming) {
  final d = _ymd(n);
  if (unit == 0) return DatesCore.fmtDate(n);
  if (unit == 1) return '${_z(DateCalc.isoWeekYear(d), 4)}-W${_z(DateCalc.isoWeek(d), 2)}';
  if (unit == 2) return '${_z(d.year, 4)}-${_z(d.month, 2)}';
  if (unit == 3) return '${_z(DateCalc.fiscalYear(d, start), 4)}-Q${DateCalc.fiscalQuarter(d, start)}';
  if (unit == 4) return '${_z(DateCalc.fiscalYear(d, start), 4)}-H${DateCalc.fiscalHalf(d, start)}';
  if (unit == 5) return _z(DateCalc.fiscalYear(d, start), 4);
  if (unit == 6) return _z(d.year, 4);
  return Terms.fiscalMonth(d, closing, naming);
}

List<String> _allLabels(int n1, int n2, int unit, int start, int closing, int naming) {
  if (n2 - n1 > _spanMax) throw rangeError('期間が長すぎます', AggregateErrorCodes.periodTooLong);
  final seen = <String>{};
  for (var n = n1; n <= n2; n++) {
    seen.add(_periodLabel(n, unit, start, closing, naming));
  }
  return seen.toList()..sort(compareCp);
}

/// 期間の名前（aggregate.period.*）
abstract final class AggregatePeriod {
  /// 日付の属する期間の名前
  static String periodOf(String date, int unit, String spec) {
    try {
      return _origPeriodOf(date, unit, spec);
    } catch (lookErr) {
      lookAt(lookErr, AggregateErrorLook.periodPeriodOf, [date, unit, spec]);
      rethrow;
    }
  }

  static String _origPeriodOf(String date, int unit, String spec) {
    final d = _pdate(date);
    final u = _needUnit(unit);
    final (start, closing, naming, _) = _periodArgs(spec, u);
    return _periodLabel(d, u, start, closing, naming);
  }

  /// 期間の名前の一覧
  static List<String> listPeriods(String fromDate, String toDate, int unit, String spec) {
    try {
      return _origListPeriods(fromDate, toDate, unit, spec);
    } catch (lookErr) {
      lookAt(lookErr, AggregateErrorLook.periodListPeriods, [fromDate, toDate, unit, spec]);
      rethrow;
    }
  }

  static List<String> _origListPeriods(String fromDate, String toDate, int unit, String spec) {
    final a = _pdate(fromDate), b = _pdate(toDate);
    final u = _needUnit(unit);
    final (start, closing, naming, _) = _periodArgs(spec, u);
    if (a > b) throw invalid(null, '開始が終了より後です', DatesCalcErrorCodes.periodReversed);
    return _allLabels(a, b, u, start, closing, naming);
  }

  /// 期間ごとの件数と合計（table は 日付|金額）
  static List<List<String>> byPeriod(List<List<String>> table, int unit, String spec) {
    try {
      return _origByPeriod(table, unit, spec);
    } catch (lookErr) {
      lookAt(lookErr, AggregateErrorLook.periodByPeriod, [table, unit, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origByPeriod(List<List<String>> table, int unit, String spec) {
    final rows = needRows(table);
    final u = _needUnit(unit);
    final (start, closing, naming, fill) = _periodArgs(spec, u);
    final dates = <int>[];
    for (final r in rows) {
      if (r.length < 2) throw invalid(null, '行の列が足りません', AggregateErrorCodes.rowTooShort);
      dates.add(_pdate(r[0]));
    }
    final (xs, S) = _colDec(rows, 1);
    if (rows.isEmpty) return [];
    final cntM = <String, int>{};
    final totM = <String, BigInt>{};
    for (var i = 0; i < dates.length; i++) {
      final lab = _periodLabel(dates[i], u, start, closing, naming);
      cntM[lab] = (cntM[lab] ?? 0) + 1;
      totM[lab] = (totM[lab] ?? BigInt.zero) + xs[i].big;
    }
    List<String> labs;
    if (fill == 1) {
      var mn = dates[0], mx = dates[0];
      for (final d in dates) {
        if (d < mn) mn = d;
        if (d > mx) mx = d;
      }
      labs = _allLabels(mn, mx, u, start, closing, naming);
    } else {
      labs = cntM.keys.toList()..sort(compareCp);
    }
    return [
      for (final lab in labs) [lab, '${cntM[lab] ?? 0}', fmtAns(totM[lab] ?? BigInt.zero, S)]
    ];
  }
}

int _age(int by, int bm, int bd, int oy, int om, int od) {
  var a = oy - by;
  if (om * 100 + od < bm * 100 + bd) a -= 1;
  return a;
}

void _needBand(int width, int openFrom) {
  if (width < 1 || width > 100) throw invalid(null, '幅は 1〜100 です', AggregateErrorCodes.badBandWidth);
  if (openFrom < 0 || openFrom > _ageMax) throw invalid(null, 'まとめる年齢は 0〜200 です', AggregateErrorCodes.badOpenFrom);
  if (openFrom > 0 && openFrom % width != 0) throw invalid(null, 'まとめる年齢は幅の倍数です', AggregateErrorCodes.badOpenFrom);
}

/// 年齢階級（aggregate.age.*）
abstract final class Age {
  /// 年齢の階級の名前（`20-29`・`60+`）
  static String ageBand(int age, int width, int openFrom) {
    try {
      return _origAgeBand(age, width, openFrom);
    } catch (lookErr) {
      lookAt(lookErr, AggregateErrorLook.ageAgeBand, [age, width, openFrom]);
      rethrow;
    }
  }

  static String _origAgeBand(int age, int width, int openFrom) {
    if (age < 0) throw invalid(null, '年齢が負です', AggregateErrorCodes.ageNegative);
    if (age > _ageMax) throw rangeError('年齢は 200 までです', AggregateErrorCodes.ageTooLarge);
    _needBand(width, openFrom);
    if (openFrom > 0 && age >= openFrom) return '$openFrom+';
    final lo = age ~/ width * width;
    return '$lo-${lo + width - 1}';
  }

  /// 生年月日の一覧を基準日の年齢の階級ごとに数える
  static List<List<String>> byAgeBand(List<String> births, String asof, int width, int openFrom) {
    try {
      return _origByAgeBand(births, asof, width, openFrom);
    } catch (lookErr) {
      lookAt(lookErr, AggregateErrorLook.ageByAgeBand, [births, asof, width, openFrom]);
      rethrow;
    }
  }

  static List<List<String>> _origByAgeBand(List<String> births, String asof, int width, int openFrom) {
    final bs = needList(births);
    final on = _pdate(asof);
    _needBand(width, openFrom);
    final ds = [for (final b in bs) _pdate(b)];
    if (ds.any((d) => d > on)) throw invalid(null, '基準日より後の生年月日があります', AggregateErrorCodes.birthAfterBaseDate);
    if (ds.isEmpty) return [];
    final (oy, om, od) = DatesCore.fromOrd(on);
    final ages = <int>[];
    for (final d in ds) {
      final (y, m, dd) = DatesCore.fromOrd(d);
      ages.add(_age(y, m, dd, oy, om, od));
    }
    if (ages.reduce((a, b) => a > b ? a : b) > _ageMax) throw rangeError('年齢は 200 までです', AggregateErrorCodes.ageTooLarge);
    final key = [for (final a in ages) (openFrom > 0 && a >= openFrom) ? openFrom : a ~/ width * width];
    final lo = key.reduce((a, b) => a < b ? a : b), hi = key.reduce((a, b) => a > b ? a : b);
    final cnt = <int, int>{};
    for (final k in key) {
      cnt[k] = (cnt[k] ?? 0) + 1;
    }
    final out = <List<String>>[];
    var k = lo;
    while (k <= hi) {
      final lab = (openFrom > 0 && k >= openFrom) ? '$openFrom+' : '$k-${k + width - 1}';
      out.add([lab, '${cnt[k] ?? 0}']);
      k += width;
    }
    return out;
  }
}

const List<String> _histKnown = ['width', 'start', 'right'];

int _classIndex(int x, int w, int st, int right) {
  final q = x - st;
  if (right == 0) return fdiv(q, w);
  return -fdiv(-q, w) - 1;
}

/// 度数分布（aggregate.histogram.*）
abstract final class Histogram {
  /// 階級ごとの度数（下限|上限|件数）
  static List<List<String>> bins(List<String> values, String spec) {
    try {
      return _origBins(values, spec);
    } catch (lookErr) {
      lookAt(lookErr, AggregateErrorLook.histogramBins, [values, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origBins(List<String> values, String spec) {
    final (xs, S) = parseDlist(values);
    final sp = parseSpec(spec, _histKnown, ['width']);
    final (wm, ws) = sDec(sp, 'width');
    final (sm, ss) = sp.containsKey('start') ? sDec(sp, 'start') : (0, 0);
    final right = specInt(sp, 'right', lo: 0, hi: 1, defaultValue: 0);
    if (wm <= 0) throw invalid('width', '階級の幅は正です', AggregateErrorCodes.badClassWidth);
    if (xs.isEmpty) return [];
    var sh = S;
    if (ws > sh) sh = ws;
    if (ss > sh) sh = ss;
    final xs2 = realign(xs, S, sh);
    final w = rescale(wm, ws, sh);
    final st = rescale(sm, ss, sh);
    final ks = [for (final x in xs2) _classIndex(x, w, st, right)];
    final k0 = ks.reduce((a, b) => a < b ? a : b), k1 = ks.reduce((a, b) => a > b ? a : b);
    if (k1 - k0 + 1 > _histMax) throw rangeError('階級が多すぎます', AggregateErrorCodes.tooManyClasses);
    final cnt = <int, int>{};
    for (final k in ks) {
      cnt[k] = (cnt[k] ?? 0) + 1;
    }
    final out = <List<String>>[];
    for (var k = k0; k <= k1; k++) {
      final lo = st.big + k.big * w.big;
      out.add([fmtAns(lo, sh), fmtAns(lo + w.big, sh), '${cnt[k] ?? 0}']);
    }
    return out;
  }

  /// 値の階級（下限・上限）
  static List<String> classOf(String value, String width, String start, int right) {
    try {
      return _origClassOf(value, width, start, right);
    } catch (lookErr) {
      lookAt(lookErr, AggregateErrorLook.histogramClassOf, [value, width, start, right]);
      rethrow;
    }
  }

  static List<String> _origClassOf(String value, String width, String start, int right) {
    final (vm, vs) = parseDec(value);
    final (wm, ws) = parseDec(width);
    final (sm, ss) = parseDec(start);
    if (right < 0 || right > 1) throw invalid(null, 'right は 0 か 1 です', ComErrorCodes.badEnum);
    if (wm <= 0) throw invalid(null, '階級の幅は正です', AggregateErrorCodes.badClassWidth);
    var sh = vs;
    if (ws > sh) sh = ws;
    if (ss > sh) sh = ss;
    final x = rescale(vm, vs, sh);
    final w = rescale(wm, ws, sh);
    final st = rescale(sm, ss, sh);
    final k = _classIndex(x, w, st, right);
    final lo = st.big + k.big * w.big;
    return [fmtAns(lo, sh), fmtAns(lo + w.big, sh)];
  }
}

const List<String> _crossKnown = ['agg', 'order', 'total', 'label'];
const List<String> _groupKnown = ['order', 'digits', 'mode'];

List<String> _orderKeys(Iterable<String> keysInOrder, String order) {
  final l = keysInOrder.toList();
  return order == 'first' ? l : (l..sort(compareCp));
}

/// クロス集計（aggregate.cross.*）
abstract final class Cross {
  /// クロス集計（table は 行|列|値）
  static List<List<String>> crosstab(List<List<String>> table, String spec) {
    try {
      return _origCrosstab(table, spec);
    } catch (lookErr) {
      lookAt(lookErr, AggregateErrorLook.crossCrosstab, [table, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origCrosstab(List<List<String>> table, String spec) {
    final rows = needRows(table);
    final sp = parseSpec(spec, _crossKnown);
    final agg = sp['agg'] ?? 'sum';
    final order = sp['order'] ?? 'first';
    final total = specInt(sp, 'total', lo: 0, hi: 1, defaultValue: 0);
    final label = sp['label'] ?? '合計';
    if (agg != 'sum' && agg != 'count') throw invalid('agg', 'agg は sum か count です', AggregateErrorCodes.badAgg);
    if (order != 'first' && order != 'asc') throw invalid('order', 'order は first か asc です', AggregateErrorCodes.badOrder);
    for (final r in rows) {
      if (r.length < (agg == 'sum' ? 3 : 2)) throw invalid(null, '行の列が足りません', AggregateErrorCodes.rowTooShort);
    }
    List<int> xs;
    int S;
    if (agg == 'sum') {
      (xs, S) = _colDec(rows, 2);
    } else {
      xs = List<int>.filled(rows.length, 0);
      S = 0;
    }
    if (rows.isEmpty) return [];
    final rk = <String>{}, ck_ = <String>{};
    for (final r in rows) {
      rk.add(r[0]);
      ck_.add(r[1]);
    }
    final rkeys = _orderKeys(rk, order);
    final ckeys = _orderKeys(ck_, order);
    final cell = <(String, String), BigInt>{};
    for (var i = 0; i < rows.length; i++) {
      final key = (rows[i][0], rows[i][1]);
      cell[key] = (cell[key] ?? BigInt.zero) + (agg == 'sum' ? xs[i].big : BigInt.one);
    }
    String f(BigInt v) => agg == 'sum' ? fmtAns(v, S) : '${ck(v)}';
    final out = <List<String>>[
      ['', ...ckeys, if (total == 1) label]
    ];
    final coltot = List<BigInt>.filled(ckeys.length, BigInt.zero);
    var grand = BigInt.zero;
    for (final rkey in rkeys) {
      final line = <String>[rkey];
      var rt = BigInt.zero;
      for (var j = 0; j < ckeys.length; j++) {
        final v = cell[(rkey, ckeys[j])] ?? BigInt.zero;
        line.add(f(v));
        rt += v;
        coltot[j] += v;
      }
      grand += rt;
      if (total == 1) line.add(f(rt));
      out.add(line);
    }
    if (total == 1) out.add([label, for (final v in coltot) f(v), f(grand)]);
    return out;
  }
}

/// キーごとの集計（aggregate.group.*）
abstract final class Group {
  /// キーごとの 件数・合計・最小・最大・平均（table は キー|値）
  static List<List<String>> groupBy(List<List<String>> table, String spec) {
    try {
      return _origGroupBy(table, spec);
    } catch (lookErr) {
      lookAt(lookErr, AggregateErrorLook.groupGroupBy, [table, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origGroupBy(List<List<String>> table, String spec) {
    final rows = needRows(table);
    final sp = parseSpec(spec, _groupKnown);
    final order = sp['order'] ?? 'first';
    final d = specInt(sp, 'digits', lo: 0, hi: digFrac, defaultValue: 2);
    final m = specInt(sp, 'mode', lo: 0, hi: 3, defaultValue: 1);
    if (order != 'first' && order != 'asc') throw invalid('order', 'order は first か asc です', AggregateErrorCodes.badOrder);
    final (xs, S) = _colDec(rows, 1);
    if (rows.isEmpty) return [];
    final g = <String, List<int>>{};
    for (var i = 0; i < rows.length; i++) {
      g.putIfAbsent(rows[i][0], () => []).add(xs[i]);
    }
    final out = <List<String>>[];
    for (final key in _orderKeys(g.keys, order)) {
      final v = g[key]!;
      final t = sumB(v);
      final mn = v.reduce((a, b) => a < b ? a : b), mx = v.reduce((a, b) => a > b ? a : b);
      out.add([key, '${v.length}', fmtAns(t, S), fmtDec(mn, S), fmtDec(mx, S), fmtDec(scaledDiv(t, v.length.big, S, d, m), d)]);
    }
    return out;
  }
}
