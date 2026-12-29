/// 比率・伸び率（ratio.rate.*・ratio.series.*）。小数は文字列で受け渡し、浮動小数点を使わない。
/// 仕様は docs/analytics.md・docs/analytics-design.md。
library;

import '../bizcore/bizcore.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

const List<int> _units = [100, 1000, 1];

/// (mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0。
/// 途中（mn × factor × 10^(d+sd−sn)）は 64 ビットを超えてよい。
int _decRatio(BigInt mn, int sn, BigInt md, int sd, int factor, int d, int mode) {
  var num = mn * factor.big;
  var den = md;
  if (den.isNegative) {
    num = -num;
    den = -den;
  }
  return divRound(num, den, d + sd - sn, mode);
}

(List<int>, int) _colDec(List<List<String>> rows, int c) {
  final ps = <(int, int)>[];
  for (final r in rows) {
    if (r.length <= c) throw invalid(null, '行の列が足りません', RatioErrorCodes.rowTooShort);
    ps.add(parseDec(r[c]));
  }
  if (ps.isEmpty) return (<int>[], 0);
  var S = 0;
  for (final p in ps) {
    if (p.$2 > S) S = p.$2;
  }
  return ([for (final p in ps) rescale(p.$1, p.$2, S)], S);
}

int _needFlag(int v) {
  if (v < 0 || v > 1) throw invalid(null, '0 か 1 です', ComErrorCodes.badEnum);
  return v;
}

(int, int) _seriesKey(String s) {
  if (s.length == 4 && isAsciiDigits(s)) {
    final y = int.parse(s);
    if (y < 1) throw rangeError('0000 年は扱えません', RatioErrorCodes.yearZero);
    return (0, y);
  }
  if (s.length == 7 && s[4] == '-' && isAsciiDigits(s.substring(0, 4)) && isAsciiDigits(s.substring(5))) {
    final y = int.parse(s.substring(0, 4)), mo = int.parse(s.substring(5));
    if (mo < 1 || mo > 12) throw invalid(null, '月が不正です', RatioErrorCodes.badPeriodMonth);
    if (y < 1) throw rangeError('0000 年は扱えません', RatioErrorCodes.yearZero);
    return (1, y * 12 + mo - 1);
  }
  throw invalid(null, '期の書き方が不正です', RatioErrorCodes.badPeriodText);
}

/// 割合・伸び率（ratio.rate.*）
abstract final class RatioRate {
  /// 割合（unit 0 百分率・1 千分率・2 倍）。分母が 0 なら null
  static String? percent(String numer, String denom, int unit, int digits, int mode) {
    try {
      return _origPercent(numer, denom, unit, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, RatioErrorLook.ratePercent, [numer, denom, unit, digits, mode]);
      rethrow;
    }
  }

  static String? _origPercent(String numer, String denom, int unit, int digits, int mode) {
    final (nm, ns) = parseDec(numer);
    final (dm, ds) = parseDec(denom);
    if (unit < 0 || unit > 2) throw invalid(null, '単位は 0〜2 です', ComErrorCodes.badEnum);
    final d = pDigits(digits), m = pMode(mode);
    if (dm == 0) return null;
    return fmtDec(_decRatio(nm.big, ns, dm.big, ds, _units[unit], d, m), d);
  }

  /// 構成比（%）。合計が 0 なら null
  static List<String>? share(List<String> values, int digits, int mode) {
    try {
      return _origShare(values, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, RatioErrorLook.rateShare, [values, digits, mode]);
      rethrow;
    }
  }

  static List<String>? _origShare(List<String> values, int digits, int mode) {
    final (xs, S) = parseDlist(values);
    final d = pDigits(digits), m = pMode(mode);
    if (xs.isEmpty) return [];
    final total = sumB(xs);
    if (total == BigInt.zero) return null;
    return [for (final x in xs) fmtDec(_decRatio(x.big, S, total, S, 100, d, m), d)];
  }

  /// 構成比（%）の合計がちょうど 100 になる版（最大剰余法）
  static List<String>? shareFit(List<String> values, int digits) {
    try {
      return _origShareFit(values, digits);
    } catch (lookErr) {
      lookAt(lookErr, RatioErrorLook.rateShareFit, [values, digits]);
      rethrow;
    }
  }

  static List<String>? _origShareFit(List<String> values, int digits) {
    final (xs, _) = parseDlist(values);
    final d = pDigits(digits);
    if (xs.any((x) => x < 0)) throw invalid(null, '値が負です', RatioErrorCodes.negativeValue);
    if (xs.isEmpty) return [];
    final total = sumB(xs);
    if (total == BigInt.zero) return null;
    final u = 100 * pow10(d);
    final fl = <BigInt>[];
    final rem = <BigInt>[];
    for (final x in xs) {
      final v = x.big * u.big;
      fl.add(v ~/ total);
      rem.add(v.remainder(total));
    }
    var flSum = BigInt.zero;
    for (final f in fl) {
      flSum += f;
    }
    final left = (u.big - flSum).toInt();
    final order = List<int>.generate(xs.length, (i) => i)
      ..sort((a, b) {
        final c = rem[b].compareTo(rem[a]);
        return c != 0 ? c : a.compareTo(b);
      });
    for (final i in order.take(left)) {
      fl[i] += BigInt.one;
    }
    return [for (final v in fl) fmtDecB(v, d)];
  }

  /// 伸び率（%）。前期が 0 なら null
  static String? growth(String current, String previous, int digits, int mode) {
    try {
      return _origGrowth(current, previous, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, RatioErrorLook.rateGrowth, [current, previous, digits, mode]);
      rethrow;
    }
  }

  static String? _origGrowth(String current, String previous, int digits, int mode) {
    final (cm, cs) = parseDec(current);
    final (pm, ps) = parseDec(previous);
    final d = pDigits(digits), m = pMode(mode);
    final s = cs > ps ? cs : ps;
    final c = rescale(cm, cs, s), p = rescale(pm, ps, s);
    if (p == 0) return null;
    return fmtDec(_decRatio((c - p).big, s, p.abs().big, s, 100, d, m), d);
  }

  /// 達成率（%）。cap が空でなければ上限。目標が 0 なら null
  static String? achievement(String actual, String target, String cap, int digits, int mode) {
    try {
      return _origAchievement(actual, target, cap, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, RatioErrorLook.rateAchievement, [actual, target, cap, digits, mode]);
      rethrow;
    }
  }

  static String? _origAchievement(String actual, String target, String cap, int digits, int mode) {
    final (am, as_) = parseDec(actual);
    final (tm, ts) = parseDec(target);
    final d = pDigits(digits), m = pMode(mode);
    BigInt? capv;
    if (cap != '') {
      final (cm, cs) = parseDec(cap);
      if (cm < 0) throw invalid(null, '上限が負です', RatioErrorCodes.negativeValue);
      capv = divRoundNock(cm.big, BigInt.one, d - cs, m); // 上限は 64 ビットに入らなくてよい（比べるだけ）
    }
    if (am < 0 || tm < 0) throw invalid(null, '実績・目標が負です', RatioErrorCodes.negativeValue);
    if (tm == 0) return null;
    var v = _decRatio(am.big, as_, tm.big, ts, 100, d, m).big;
    if (capv != null && v > capv) v = capv;
    return fmtAns(v, d);
  }

  /// 寄与度（kind 0 前期の合計に対して・1 増減の合計に対して）
  static List<String>? contribution(List<String> current, List<String> previous, int kind, int digits, int mode) {
    try {
      return _origContribution(current, previous, kind, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, RatioErrorLook.rateContribution, [current, previous, kind, digits, mode]);
      rethrow;
    }
  }

  static List<String>? _origContribution(List<String> current, List<String> previous, int kind, int digits, int mode) {
    final (cs_, sc) = parseDlist(current);
    final (ps_, sp) = parseDlist(previous);
    final k = _needFlag(kind);
    final d = pDigits(digits), m = pMode(mode);
    if (cs_.length != ps_.length) throw invalid(null, '件数が違います', RatioErrorCodes.countMismatch);
    if (cs_.isEmpty) return [];
    final s = sc > sp ? sc : sp;
    final cs2 = realign(cs_, sc, s), ps2 = realign(ps_, sp, s);
    final cAll = sumB(cs2), pAll = sumB(ps2);
    final den = k == 0 ? pAll : cAll - pAll;
    if (den == BigInt.zero) return null;
    return [for (var i = 0; i < cs2.length; i++) fmtDec(_decRatio((cs2[i] - ps2[i]).big, s, den, s, 100, d, m), d)];
  }

  /// 期ごとの前年（前期）比と伸び率。table は 期|値
  static List<List<String>> seriesChange(List<List<String>> table, int lag, int digits, int mode) {
    try {
      return _origSeriesChange(table, lag, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, RatioErrorLook.rateSeriesChange, [table, lag, digits, mode]);
      rethrow;
    }
  }

  static List<List<String>> _origSeriesChange(List<List<String>> table, int lag, int digits, int mode) {
    final rows = needRows(table);
    if (lag < 1 || lag > 1200) throw invalid(null, '期数は 1〜1200 です', RatioErrorCodes.badLag);
    final d = pDigits(digits), m = pMode(mode);
    for (final r in rows) {
      if (r.length < 2) throw invalid(null, '行の列が足りません', RatioErrorCodes.rowTooShort);
    }
    final keys = [for (final r in rows) _seriesKey(r[0])];
    final (xs, S) = _colDec(rows, 1);
    if (rows.isEmpty) return [];
    if (keys.map((k) => k.$1).toSet().length > 1) throw invalid(null, '期の書き方がそろっていません', RatioErrorCodes.periodStyleMixed);
    final pos = <int, int>{};
    for (var i = 0; i < keys.length; i++) {
      final idx = keys[i].$2;
      if (pos.containsKey(idx)) throw invalid(null, '同じ期が 2 回あります', RatioErrorCodes.duplicatePeriod);
      pos[idx] = xs[i];
    }
    final out = <List<String>>[];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      final x = xs[i];
      final base = pos[keys[i].$2 - lag];
      if (base == null) {
        out.add([r[0], fmtDec(x, S), '', '', '']);
      } else if (base == 0) {
        out.add([r[0], fmtDec(x, S), fmtDec(base, S), '', '']);
      } else {
        final ratio = _decRatio(x.big, S, base.big, S, 100, d, m);
        final growth = _decRatio((x - base).big, S, base.abs().big, S, 100, d, m);
        out.add([r[0], fmtDec(x, S), fmtDec(base, S), fmtDec(ratio, d), fmtDec(growth, d)]);
      }
    }
    return out;
  }
}

/// 時系列（ratio.series.*）
abstract final class Series {
  /// 移動平均（partial 0 なら窓が満たない所は空）
  static List<String> movingAverage(List<String> values, int window, int partial, int digits, int mode) {
    try {
      return _origMovingAverage(values, window, partial, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, RatioErrorLook.seriesMovingAverage, [values, window, partial, digits, mode]);
      rethrow;
    }
  }

  static List<String> _origMovingAverage(List<String> values, int window, int partial, int digits, int mode) {
    final (xs, S) = parseDlist(values);
    if (window < 1 || window > nMax) throw invalid(null, '窓は 1〜100000 です', RatioErrorCodes.badWindow);
    final pt = _needFlag(partial);
    final d = pDigits(digits), m = pMode(mode);
    final pre = <BigInt>[BigInt.zero];
    for (final x in xs) {
      pre.add(pre.last + x.big);
    }
    final out = <String>[];
    for (var i = 0; i < xs.length; i++) {
      final lo = i - window + 1 > 0 ? i - window + 1 : 0;
      final cnt = i - lo + 1;
      if (cnt < window && pt == 0) {
        out.add('');
      } else {
        out.add(fmtDec(divRound(pre[i + 1] - pre[lo], cnt.big, d - S, m), d));
      }
    }
    return out;
  }

  /// 累計
  static List<String> cumulative(List<String> values) {
    try {
      return _origCumulative(values);
    } catch (lookErr) {
      lookAt(lookErr, RatioErrorLook.seriesCumulative, [values]);
      rethrow;
    }
  }

  static List<String> _origCumulative(List<String> values) {
    final (xs, S) = parseDlist(values);
    final out = <String>[];
    var t = BigInt.zero;
    for (final x in xs) {
      t += x.big;
      out.add(fmtAns(t, S));
    }
    return out;
  }

  /// 累計構成比（%）。合計が 0 なら null
  static List<String>? cumulativeShare(List<String> values, int digits, int mode) {
    try {
      return _origCumulativeShare(values, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, RatioErrorLook.seriesCumulativeShare, [values, digits, mode]);
      rethrow;
    }
  }

  static List<String>? _origCumulativeShare(List<String> values, int digits, int mode) {
    final (xs, S) = parseDlist(values);
    final d = pDigits(digits), m = pMode(mode);
    if (xs.isEmpty) return [];
    final total = sumB(xs);
    if (total == BigInt.zero) return null;
    final out = <String>[];
    var t = BigInt.zero;
    for (final x in xs) {
      t += x.big;
      out.add(fmtDec(_decRatio(t, S, total, S, 100, d, m), d));
    }
    return out;
  }

  /// 指数（基準の位置 basePos（1 始まり）の値を 100 とする）。基準が 0 なら null
  static List<String>? index(List<String> values, int basePos, int digits, int mode) {
    try {
      return _origIndex(values, basePos, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, RatioErrorLook.seriesIndex, [values, basePos, digits, mode]);
      rethrow;
    }
  }

  static List<String>? _origIndex(List<String> values, int basePos, int digits, int mode) {
    final (xs, S) = parseDlist(values);
    if (basePos < 1) throw invalid(null, '基準の位置は 1 以上です', RatioErrorCodes.badBasePosition);
    final d = pDigits(digits), m = pMode(mode);
    if (basePos > xs.length) throw invalid(null, '基準の位置が件数を超えています', RatioErrorCodes.badBasePosition);
    final base = xs[basePos - 1];
    if (base == 0) return null;
    return [for (final x in xs) fmtDec(_decRatio(x.big, S, base.big, S, 100, d, m), d)];
  }
}
