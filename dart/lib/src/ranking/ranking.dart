/// 順位・ABC 分析（ranking.rank.*・ranking.abc.*）。小数は文字列で受け渡し、浮動小数点を使わない。
/// 仕様は docs/analytics.md・docs/analytics-design.md。
library;

import '../bizcore/bizcore.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID。
(List<int>, int) _colDec(List<List<String>> rows, int c) {
  final ps = <(int, int)>[];
  for (final r in rows) {
    if (r.length <= c) throw invalid(null, '行の列が足りません', RankingErrorCodes.rowTooShort);
    ps.add(parseDec(r[c]));
  }
  if (ps.isEmpty) return (<int>[], 0);
  var S = 0;
  for (final p in ps) {
    if (p.$2 > S) S = p.$2;
  }
  return ([for (final p in ps) rescale(p.$1, p.$2, S)], S);
}

int _need01(int v) {
  if (v < 0 || v > 1) throw invalid(null, '0 か 1 です', ComErrorCodes.badEnum);
  return v;
}

int _needTies(int v) {
  if (v < 0 || v > 3) throw invalid(null, '同順位の付け方は 0〜3 です', ComErrorCodes.badEnum);
  return v;
}

/// 順位づけの並び（順位 1 が先頭）。同じ値は入力の順。
List<int> _orderIdx(List<int> xs, int order) {
  final idx = List<int>.generate(xs.length, (i) => i);
  if (order == 0) {
    idx.sort((a, b) => xs[a] != xs[b] ? xs[b].compareTo(xs[a]) : a.compareTo(b));
  } else {
    idx.sort((a, b) => xs[a] != xs[b] ? xs[a].compareTo(xs[b]) : a.compareTo(b));
  }
  return idx;
}

/// 各要素の順位（文字列）を入力の順に返す。
(List<String>, List<int>) _ranks(List<int> xs, int order, int ties) {
  final idx = _orderIdx(xs, order);
  final out = List<String>.filled(xs.length, '');
  var pos = 0;
  var dense = 0;
  while (pos < idx.length) {
    var q = pos;
    while (q < idx.length && xs[idx[q]] == xs[idx[pos]]) {
      q++;
    }
    dense++;
    final k = q - pos;
    for (var t = pos; t < q; t++) {
      String r;
      if (ties == 0) {
        r = '${pos + 1}';
      } else if (ties == 1) {
        r = '$dense';
      } else if (ties == 2) {
        final v2 = 2 * (pos + 1) + k - 1;
        r = '${v2 ~/ 2}.${v2 % 2 != 0 ? 5 : 0}';
      } else {
        r = '${t + 1}';
      }
      out[idx[t]] = r;
    }
    pos = q;
  }
  return (out, idx);
}

/// n·Σ(x−x0)² − (Σ(x−x0))² と Σ(x−x0)。
(BigInt, BigInt) _ss(List<int> xs) {
  final n = xs.length.big;
  var t = BigInt.zero, q = BigInt.zero;
  for (final x in xs) {
    final r = (x - xs[0]).big;
    t += r;
    q += r * r;
  }
  return (n * q - t * t, t);
}

/// 順位づけ（ranking.rank.*）
abstract final class Rank {
  /// 順位（値の並びごと。order 0 降順・1 昇順、ties 0〜3）
  static List<String> rank(List<String> values, int order, int ties) {
    try {
      return _origRank(values, order, ties);
    } catch (lookErr) {
      lookAt(lookErr, RankingErrorLook.rankRank, [values, order, ties]);
      rethrow;
    }
  }

  static List<String> _origRank(List<String> values, int order, int ties) {
    final (xs, _) = parseDlist(values);
    final o = _need01(order), t = _needTies(ties);
    return _ranks(xs, o, t).$1;
  }

  /// 順位つきの表（順位の順に並べ替えた 名前|値|順位）
  static List<List<String>> rankTable(List<List<String>> table, int order, int ties) {
    try {
      return _origRankTable(table, order, ties);
    } catch (lookErr) {
      lookAt(lookErr, RankingErrorLook.rankRankTable, [table, order, ties]);
      rethrow;
    }
  }

  static List<List<String>> _origRankTable(List<List<String>> table, int order, int ties) {
    final rows = needRows(table);
    final o = _need01(order), t = _needTies(ties);
    final (xs, _) = _colDec(rows, 1);
    final (rk, idx) = _ranks(xs, o, t);
    return [for (final i in idx) [rows[i][0], rows[i][1], rk[i]]];
  }

  /// 上位 n 件（withTies なら n 位と同じ値も含める）
  static List<List<String>> topN(List<List<String>> table, int n, int order, bool withTies) {
    try {
      return _origTopN(table, n, order, withTies);
    } catch (lookErr) {
      lookAt(lookErr, RankingErrorLook.rankTopN, [table, n, order]);
      rethrow;
    }
  }

  static List<List<String>> _origTopN(List<List<String>> table, int n, int order, bool withTies) {
    final rows = needRows(table);
    if (n < 0) throw invalid(null, '件数が負です', RankingErrorCodes.topNNegative);
    if (n > nMax) throw rangeError('件数が多すぎます', RankingErrorCodes.topNTooLarge);
    final o = _need01(order);
    final (xs, _) = _colDec(rows, 1);
    final (rk, idx) = _ranks(xs, o, 0);
    if (n == 0 || rows.isEmpty) return [];
    var cut = n < idx.length ? n : idx.length;
    if (withTies) {
      while (cut < idx.length && xs[idx[cut]] == xs[idx[cut - 1]]) {
        cut++;
      }
    }
    return [for (final i in idx.take(cut)) [rk[i], rows[i][0], rows[i][1]]];
  }

  /// パーセンタイル順位
  static String? percentRank(List<String> values, String value, int digits, int mode) {
    try {
      return _origPercentRank(values, value, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, RankingErrorLook.rankPercentRank, [values, value, digits, mode]);
      rethrow;
    }
  }

  static String? _origPercentRank(List<String> values, String value, int digits, int mode) {
    final (xs, S) = parseDlist(values);
    final (vm, vs) = parseDec(value);
    final d = pDigits(digits), m = pMode(mode);
    final s2 = S > vs ? S : vs;
    final xs2 = realign(xs, S, s2);
    final v2 = rescale(vm, vs, s2);
    final n = xs2.length;
    if (n < 2 || !xs2.contains(v2)) return null;
    final less = xs2.where((x) => x < v2).length;
    return fmtDec(scaledDiv((less * 100).big, (n - 1).big, 0, d, m), d);
  }

  /// 偏差値
  static List<String> deviationScore(List<String> values, int digits, int mode) {
    try {
      return _origDeviationScore(values, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, RankingErrorLook.rankDeviationScore, [values, digits, mode]);
      rethrow;
    }
  }

  static List<String> _origDeviationScore(List<String> values, int digits, int mode) {
    final (xs, _) = parseDlist(values);
    final d = pDigits(digits), m = pMode(mode);
    final n = xs.length;
    if (n == 0) return [];
    final (w, tt) = _ss(xs);
    final out = <String>[];
    final base = 50.big * pow10B(d);
    for (final x in xs) {
      if (w == BigInt.zero) {
        out.add(fmtDecB(base, d));
        continue;
      }
      final dev = n.big * (x - xs[0]).big - tt; // n·x − Σx
      final v = sqrtRatioRound(dev * dev, w, d + 1, m).big;
      out.add(fmtAns(base + (dev.isNegative ? -v : v), d));
    }
    return out;
  }
}

/// spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数。誤りは !INVALID@名前。
int _pct2(Map<String, String> sp, String name) {
  final (mm, sc) = sDec(sp, name);
  if (sc > 2) throw invalid(name, '小数点以下は 2 桁までです', RankingErrorCodes.percentTooManyDecimals);
  return mm * tenPow(2 - sc);
}

int _pct2Arg(String s) {
  final (mm, sc) = parseDec(s);
  if (sc > 2) throw invalid(null, '小数点以下は 2 桁までです', RankingErrorCodes.percentTooManyDecimals);
  return mm * tenPow(2 - sc);
}

const _abcKnown = ['a', 'b', 'edge', 'digits', 'mode'];

/// ABC 分析（ranking.abc.*）
abstract final class Abc {
  /// 分類（順位|名前|金額|構成比|累積構成比|区分）
  static List<List<String>> classify(List<List<String>> table, String spec) {
    try {
      return _origClassify(table, spec);
    } catch (lookErr) {
      lookAt(lookErr, RankingErrorLook.abcClassify, [table, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origClassify(List<List<String>> table, String spec) {
    final rows = needRows(table);
    final sp = parseSpec(spec, _abcKnown, ['a', 'b']);
    final a100 = _pct2(sp, 'a'); // 境目は会社・業界ごとに違うので既定値を持たない
    final b100 = _pct2(sp, 'b');
    if (!(0 < a100 && a100 < b100 && b100 <= 10000)) throw invalid('b', '境目は 0 < a < b <= 100 です', RankingErrorCodes.badAbcBoundary);
    final edge = specInt(sp, 'edge', lo: 0, hi: 1, defaultValue: 0);
    final d = specInt(sp, 'digits', lo: 0, hi: digFrac, defaultValue: 2);
    final m = specInt(sp, 'mode', lo: 0, hi: 3, defaultValue: 1);
    final (xs, S) = _colDec(rows, 1);
    if (xs.any((x) => x < 0)) throw invalid(null, '金額が負です', RankingErrorCodes.negativeAmount);
    if (rows.isEmpty) return [];
    final total = sumB(xs);
    if (total == BigInt.zero) throw invalid(null, '合計が 0 です', RankingErrorCodes.totalZero);
    final idx = List<int>.generate(xs.length, (i) => i)
      ..sort((a, b) => xs[a] != xs[b] ? xs[b].compareTo(xs[a]) : a.compareTo(b));
    final out = <List<String>>[];
    var cum = BigInt.zero;
    final aT = a100.big * total, bT = b100.big * total;
    var rk = 0;
    for (final i in idx) {
      rk++;
      final before = cum;
      cum += xs[i].big;
      final ref = edge == 0 ? cum : before;
      final lhs = ref * 10000.big;
      String cls;
      if (edge == 0) {
        cls = lhs <= aT ? 'A' : (lhs <= bT ? 'B' : 'C');
      } else {
        cls = lhs < aT ? 'A' : (lhs < bT ? 'B' : 'C');
      }
      final share = scaledDiv(xs[i].big * 100.big, total, 0, d, m);
      final cs = scaledDiv(cum * 100.big, total, 0, d, m);
      out.add(['$rk', rows[i][0], fmtDec(xs[i], S), fmtDec(share, d), fmtDec(cs, d), cls]);
    }
    return out;
  }

  /// classify の結果を区分ごとにまとめる
  static List<List<String>>? summary(List<List<String>> result, int digits, int mode) {
    try {
      return _origSummary(result, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, RankingErrorLook.abcSummary, [result, digits, mode]);
      rethrow;
    }
  }

  static List<List<String>>? _origSummary(List<List<String>> result, int digits, int mode) {
    final rows = needRows(result);
    final d = pDigits(digits), m = pMode(mode);
    final (xs, S) = _colDec(rows, 2);
    for (final r in rows) {
      if (r.length < 6 || (r[5] != 'A' && r[5] != 'B' && r[5] != 'C')) {
        throw invalid(null, 'classify の結果の形ではありません', RankingErrorCodes.badClassifyResult);
      }
    }
    final cnt = {'A': 0, 'B': 0, 'C': 0};
    final amt = {'A': BigInt.zero, 'B': BigInt.zero, 'C': BigInt.zero};
    var total = BigInt.zero;
    for (var i = 0; i < rows.length; i++) {
      final c = rows[i][5];
      cnt[c] = cnt[c]! + 1;
      amt[c] = amt[c]! + xs[i].big;
      total += xs[i].big;
    }
    if (total == BigInt.zero) return null;
    return [
      for (final c in const ['A', 'B', 'C'])
        [c, '${cnt[c]}', fmtAns(amt[c]!, S), fmtDec(scaledDiv(amt[c]! * 100.big, total, 0, d, m), d)]
    ];
  }

  /// 累積構成比が pct（%）に届くまでの件数。合計が 0 なら null
  static int? paretoCount(List<String> values, String pct) {
    try {
      return _origParetoCount(values, pct);
    } catch (lookErr) {
      lookAt(lookErr, RankingErrorLook.abcParetoCount, [values, pct]);
      rethrow;
    }
  }

  static int? _origParetoCount(List<String> values, String pct) {
    final (xs, _) = parseDlist(values);
    final p = _pct2Arg(pct);
    if (!(0 < p && p <= 10000)) throw invalid(null, '累積構成比は 0 より大きく 100 以下です', RankingErrorCodes.badParetoPercent);
    if (xs.any((x) => x < 0)) throw invalid(null, '金額が負です', RankingErrorCodes.negativeAmount);
    final total = sumB(xs);
    if (total == BigInt.zero) return null;
    var cum = BigInt.zero;
    final target = p.big * total;
    final sorted = [...xs]..sort((a, b) => b.compareTo(a));
    var k = 0;
    for (final x in sorted) {
      k++;
      cum += x.big;
      if (cum * 10000.big >= target) return k;
    }
    return xs.length; // p が 10000 以下なら累計が合計に届いた時点で上の return に入る // coverage:ignore-line
  }
}
