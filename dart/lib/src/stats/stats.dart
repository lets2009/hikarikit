/// 基本の統計（件数・合計・平均・中央値・最頻値・分位・分散・標準偏差・共分散・加重平均・平方根・端数処理）。
///
/// 小数は文字列（`12.345` の形）で受け渡し、浮動小数点を使わない。仕様は docs/analytics.md・docs/analytics-design.md。
/// 値の一覧は小数の文字列のリスト（空のリストは 0 件）。答えが無いときは null。
library;

import '../bizcore/bizcore.dart';
import '../bizcore/error_codes.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

Map<int, int> _modeCounts(List<int> xs) {
  final cnt = <int, int>{};
  for (final x in xs) {
    cnt[x] = (cnt[x] ?? 0) + 1;
  }
  return cnt;
}

/// 昇順の ys（整数）の p=a/b 分位を有理数 (分子, 分母) で返す。方法 1〜9 は Hyndman & Fan (1996)。
/// 途中の積（値 × 分母）は 64 ビットを超えてよい。
(BigInt, BigInt) _quantileRat(List<int> ys, int a, int b, int method) {
  final n = ys.length;
  BigInt X(int k) {
    if (k < 1) return ys[0].big;
    if (k > n) return ys[n - 1].big;
    return ys[k - 1].big;
  }

  if (method == 1) {
    final j = fdiv(n * a + b - 1, b);
    return (X(j), BigInt.one);
  }
  if (method == 2) {
    final na = n * a;
    if (fmod(na, b) == 0) {
      final j = fdiv(na, b);
      return (X(j) + X(j + 1), BigInt.two);
    }
    return (X(fdiv(na + b - 1, b)), BigInt.one);
  }
  if (method == 3) {
    final H = 2 * n * a - b;
    final d2 = 2 * b;
    final j = fdiv(H, d2);
    final r = fmod(H, d2);
    final gamma0 = r == 0 && fmod(j, 2) == 0;
    return (gamma0 ? X(j) : X(j + 1), BigInt.one);
  }
  final na = n * a;
  int H, dn;
  if (method == 4) {
    H = na;
    dn = b;
  } else if (method == 5) {
    H = 2 * na + b;
    dn = 2 * b;
  } else if (method == 6) {
    H = (n + 1) * a;
    dn = b;
  } else if (method == 7) {
    H = (n - 1) * a + b;
    dn = b;
  } else if (method == 8) {
    H = (3 * n + 1) * a + b;
    dn = 3 * b;
  } else {
    H = (8 * n + 2) * a + 3 * b;
    dn = 8 * b;
  }
  final j = fdiv(H, dn);
  final r = fmod(H, dn);
  return (X(j) * BigInt.from(dn - r) + X(j + 1) * BigInt.from(r), BigInt.from(dn));
}

/// 分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ (分子, 分母)。
(int, int) _parseP(String p) {
  final (m, s) = parseDec(p);
  if (s > 4 || m < 0 || m > tenPow(s)) throw invalid(null, '位置は 0〜1（小数点以下 4 桁まで）です', StatsErrorCodes.badQuantilePosition);
  return (m, tenPow(s));
}

int _needMethod(int method) {
  if (method < 1 || method > 9) throw invalid(null, '方法は 1〜9 です', ComErrorCodes.badEnum);
  return method;
}

int _needFlag(int v) {
  if (v < 0 || v > 1) throw invalid(null, '0 か 1 です', ComErrorCodes.badEnum);
  return v;
}

/// n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）。n² × 分散（母集団）に等しい。
(BigInt, BigInt) _ss(List<int> xs) {
  final n = xs.length.big;
  var t = BigInt.zero;
  var q = BigInt.zero;
  for (final x in xs) {
    final r = (x - xs[0]).big;
    t += r;
    q += r * r;
  }
  return (n * q - t * t, t);
}

BigInt _varDen(int n, int kind) => kind == 0 ? (n * n).big : (n * (n - 1)).big;

/// 基本の統計（stats.basic.*）
abstract final class Stats {
  /// 件数
  static int count(List<String> values) {
    try {
      return _origCount(values);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicCount, [values]);
      rethrow;
    }
  }

  static int _origCount(List<String> values) => parseDlist(values).$1.length;

  /// 合計
  static String sum(List<String> values) {
    try {
      return _origSum(values);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicSum, [values]);
      rethrow;
    }
  }

  static String _origSum(List<String> values) {
    final (xs, S) = parseDlist(values);
    return fmtAns(sumB(xs), S);
  }

  /// 最小。空なら null
  static String? min(List<String> values) {
    try {
      return _origMin(values);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicMin, [values]);
      rethrow;
    }
  }

  static String? _origMin(List<String> values) {
    final (xs, S) = parseDlist(values);
    if (xs.isEmpty) return null;
    return fmtDec(xs.reduce((a, b) => a < b ? a : b), S);
  }

  /// 最大。空なら null
  static String? max(List<String> values) {
    try {
      return _origMax(values);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicMax, [values]);
      rethrow;
    }
  }

  static String? _origMax(List<String> values) {
    final (xs, S) = parseDlist(values);
    if (xs.isEmpty) return null;
    return fmtDec(xs.reduce((a, b) => a > b ? a : b), S);
  }

  /// 範囲（最大 − 最小）。空なら null
  static String? range(List<String> values) {
    try {
      return _origRange(values);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicRange, [values]);
      rethrow;
    }
  }

  static String? _origRange(List<String> values) {
    final (xs, S) = parseDlist(values);
    if (xs.isEmpty) return null;
    final mx = xs.reduce((a, b) => a > b ? a : b);
    final mn = xs.reduce((a, b) => a < b ? a : b);
    return fmtDec(mx - mn, S);
  }

  /// 平均
  static String? mean(List<String> values, int digits, int mode) {
    try {
      return _origMean(values, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicMean, [values, digits, mode]);
      rethrow;
    }
  }

  static String? _origMean(List<String> values, int digits, int mode) {
    final (xs, S) = parseDlist(values);
    final d = pDigits(digits), m = pMode(mode);
    if (xs.isEmpty) return null;
    return fmtDec(scaledDiv(sumB(xs), xs.length.big, S, d, m), d);
  }

  /// 中央値
  static String? median(List<String> values, int digits, int mode) {
    try {
      return _origMedian(values, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicMedian, [values, digits, mode]);
      rethrow;
    }
  }

  static String? _origMedian(List<String> values, int digits, int mode) {
    final (xs, S) = parseDlist(values);
    final d = pDigits(digits), m = pMode(mode);
    if (xs.isEmpty) return null;
    final ys = [...xs]..sort();
    final n = ys.length;
    if (n % 2 == 1) return fmtDec(scaledDiv(ys[n ~/ 2].big, BigInt.one, S, d, m), d);
    return fmtDec(scaledDiv((ys[n ~/ 2 - 1] + ys[n ~/ 2]).big, BigInt.two, S, d, m), d);
  }

  /// 最頻値（同数なら tie=0 で小さい方・1 で大きい方）。全部 1 回なら null
  static String? mode(List<String> values, int tie) {
    try {
      return _origMode(values, tie);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicMode, [values, tie]);
      rethrow;
    }
  }

  static String? _origMode(List<String> values, int tie) {
    final (xs, S) = parseDlist(values);
    final t = _needFlag(tie);
    if (xs.isEmpty) return null;
    final cnt = _modeCounts(xs);
    final mx = cnt.values.reduce((a, b) => a > b ? a : b);
    if (mx == 1) return null;
    final cands = [for (final e in cnt.entries) if (e.value == mx) e.key]..sort();
    return fmtDec(t == 0 ? cands.first : cands.last, S);
  }

  /// 最頻値の全部（昇順）
  static List<String>? modes(List<String> values) {
    try {
      return _origModes(values);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicModes, [values]);
      rethrow;
    }
  }

  static List<String>? _origModes(List<String> values) {
    final (xs, S) = parseDlist(values);
    if (xs.isEmpty) return null;
    final cnt = _modeCounts(xs);
    final mx = cnt.values.reduce((a, b) => a > b ? a : b);
    if (mx == 1) return null;
    final ks = [for (final e in cnt.entries) if (e.value == mx) e.key]..sort();
    return [for (final k in ks) fmtDec(k, S)];
  }

  /// 分位
  static String? quantile(List<String> values, String p, int method, int digits, int mode) {
    try {
      return _origQuantile(values, p, method, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicQuantile, [values, p, method, digits, mode]);
      rethrow;
    }
  }

  static String? _origQuantile(List<String> values, String p, int method, int digits, int mode) {
    final (xs, S) = parseDlist(values);
    final (num, den) = _parseP(p);
    final meth = _needMethod(method);
    final d = pDigits(digits), m = pMode(mode);
    if (xs.isEmpty) return null;
    final (n_, dn) = _quantileRat([...xs]..sort(), num, den, meth);
    return fmtDec(scaledDiv(n_, dn, S, d, m), d);
  }

  /// 四分位範囲
  static String? iqr(List<String> values, int method, int digits, int mode) {
    try {
      return _origIqr(values, method, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicIqr, [values, method, digits, mode]);
      rethrow;
    }
  }

  static String? _origIqr(List<String> values, int method, int digits, int mode) {
    final (xs, S) = parseDlist(values);
    final meth = _needMethod(method);
    final d = pDigits(digits), m = pMode(mode);
    if (xs.isEmpty) return null;
    final ys = [...xs]..sort();
    final (n1, d1) = _quantileRat(ys, 1, 4, meth);
    final (n3, d3) = _quantileRat(ys, 3, 4, meth);
    return fmtDec(scaledDiv(n3 * d1 - n1 * d3, d1 * d3, S, d, m), d);
  }

  /// 分散（kind 0 母分散・1 標本分散）
  static String? variance(List<String> values, int kind, int digits, int mode) {
    try {
      return _origVariance(values, kind, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicVariance, [values, kind, digits, mode]);
      rethrow;
    }
  }

  static String? _origVariance(List<String> values, int kind, int digits, int mode) {
    final (xs, S) = parseDlist(values);
    final k = _needFlag(kind);
    final d = pDigits(digits), m = pMode(mode);
    final n = xs.length;
    if (n == 0 || (k == 1 && n < 2)) return null;
    final (w, _) = _ss(xs);
    return fmtDec(scaledDiv(w, _varDen(n, k), 2 * S, d, m), d);
  }

  /// 標準偏差
  static String? stddev(List<String> values, int kind, int digits, int mode) {
    try {
      return _origStddev(values, kind, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicStddev, [values, kind, digits, mode]);
      rethrow;
    }
  }

  static String? _origStddev(List<String> values, int kind, int digits, int mode) {
    final (xs, S) = parseDlist(values);
    final k = _needFlag(kind);
    final d = pDigits(digits), m = pMode(mode);
    final n = xs.length;
    if (n == 0 || (k == 1 && n < 2)) return null;
    final (w, _) = _ss(xs);
    return fmtDec(sqrtRatioRound(w, _varDen(n, k) * pow10B(2 * S), d, m), d);
  }

  /// 共分散
  static String? covariance(List<String> xsIn, List<String> ysIn, int kind, int digits, int mode) {
    try {
      return _origCovariance(xsIn, ysIn, kind, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicCovariance, [xsIn, ysIn, kind, digits, mode]);
      rethrow;
    }
  }

  static String? _origCovariance(List<String> xsIn, List<String> ysIn, int kind, int digits, int mode) {
    final (xs, sx) = parseDlist(xsIn);
    final (ys, sy) = parseDlist(ysIn);
    final k = _needFlag(kind);
    final d = pDigits(digits), m = pMode(mode);
    if (xs.length != ys.length) throw invalid(null, '件数が違います', StatsErrorCodes.countMismatch);
    final n = xs.length;
    if (n == 0 || (k == 1 && n < 2)) return null;
    var tx = BigInt.zero, ty = BigInt.zero, q = BigInt.zero;
    for (var i = 0; i < n; i++) {
      final rx = (xs[i] - xs[0]).big, ry = (ys[i] - ys[0]).big;
      tx += rx;
      ty += ry;
      q += rx * ry;
    }
    return fmtDec(scaledDiv(n.big * q - tx * ty, _varDen(n, k), sx + sy, d, m), d);
  }

  /// 加重平均
  static String? weightedMean(List<String> values, List<String> weights, int digits, int mode) {
    try {
      return _origWeightedMean(values, weights, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicWeightedMean, [values, weights, digits, mode]);
      rethrow;
    }
  }

  static String? _origWeightedMean(List<String> values, List<String> weights, int digits, int mode) {
    final (xs, sx) = parseDlist(values);
    final (ws, _) = parseDlist(weights);
    final d = pDigits(digits), m = pMode(mode);
    if (xs.length != ws.length) throw invalid(null, '件数が違います', StatsErrorCodes.countMismatch);
    if (ws.any((w) => w < 0)) throw invalid(null, '重みが負です', StatsErrorCodes.negativeWeight);
    if (xs.isEmpty) return null;
    var num = BigInt.zero;
    for (var i = 0; i < xs.length; i++) {
      num += xs[i].big * ws[i].big;
    }
    final tw = sumB(ws);
    if (tw == BigInt.zero) return null;
    return fmtDec(scaledDiv(num, tw, sx, d, m), d);
  }

  /// 平方根
  static String sqrt(String value, int digits, int mode) {
    try {
      return _origSqrt(value, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicSqrt, [value, digits, mode]);
      rethrow;
    }
  }

  static String _origSqrt(String value, int digits, int mode) {
    final (mm, s) = parseDec(value);
    final d = pDigits(digits), m = pMode(mode);
    if (mm < 0) throw invalid(null, '負の値の平方根です', BizcoreErrorCodes.negativeSqrt);
    return fmtDec(sqrtRatioRound(mm.big, pow10B(s), d, m), d);
  }

  /// 端数処理
  static String round(String value, int digits, int mode) {
    try {
      return _origRound(value, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, StatsErrorLook.basicRound, [value, digits, mode]);
      rethrow;
    }
  }

  static String _origRound(String value, int digits, int mode) {
    final (mm, s) = parseDec(value);
    final d = pDigits(digits), m = pMode(mode);
    if (d >= s) return fmtDec(ck(mm.big * pow10B(d - s)), d);
    return fmtDec(roundDiv(mm, pow10(s - d), m), d);
  }
}
