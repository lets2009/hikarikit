import 'results.dart';
import 'score.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 1 つの表の中の「同じ」を束ねる。
class Cluster {
  Cluster._(); // インスタンスを作らせないための private コンストラクタ // coverage:ignore-line

  static String _blockKey(String kind, String v, int n) {
    final nv = DoitsuCore.normalize(kind, v);
    if (nv.isEmpty) return '';
    final cut = kind == 'phone'
        ? nv.sublist(nv.length > n ? nv.length - n : 0)
        : nv.sublist(0, nv.length > n ? n : nv.length);
    return String.fromCharCodes(cut);
  }

  static List<(int, int)> _candidates(List<List<String>> rows, DoitsuSpec sp) {
    final n = rows.length;
    if (sp.block.isEmpty) {
      if (n * (n - 1) ~/ 2 > sp.maxPairs) throw DoitsuCore.bad('比べる組の数が max_pairs を超えています', DoitsuErrorCodes.tooManyPairs);
      return [
        for (var i = 0; i < n; i++)
          for (var j = i + 1; j < n; j++) (i, j)
      ];
    }
    final seen = <int>{};
    for (final b in sp.block) {
      final buckets = <String, List<int>>{};
      for (var i = 0; i < n; i++) {
        final k = _blockKey(b.kind, DoitsuCore.cell(rows[i], b.col), b.weight);
        if (k.isNotEmpty) buckets.putIfAbsent(k, () => []).add(i);
      }
      for (final idx in buckets.values) {
        for (var x = 0; x < idx.length; x++) {
          for (var y = x + 1; y < idx.length; y++) {
            seen.add(idx[x] * n + idx[y]);
            if (seen.length > sp.maxPairs) throw DoitsuCore.bad('比べる組の数が max_pairs を超えています', DoitsuErrorCodes.tooManyPairs);
          }
        }
      }
    }
    final sorted = seen.toList()..sort();
    return [for (final k in sorted) (k ~/ n, k % n)];
  }

  static (DoitsuSpec, List<List<List<int>>>, List<(int, int, int, List<int?>)>) _prepare(
      List<List<String>> rows, String spec) {
    final sp = DoitsuCore.parseSpec(spec, ['fields', 'threshold', 'block', 'max_pairs']);
    if (rows.isNotEmpty) {
      var w = 0;
      for (final r in rows) {
        if (r.length > w) w = r.length;
      }
      if ([...sp.fields, ...sp.block].any((f) => f.col > w)) throw DoitsuCore.bad('列の番号が表の幅を超えています', DoitsuErrorCodes.columnBeyondWidth);
    }
    final norms = [for (final r in rows) DoitsuCore.normRow(r, sp.fields)];
    final edges = <(int, int, int, List<int?>)>[];
    for (final (i, j) in _candidates(rows, sp)) {
      final (s, per) = DoitsuCore.score(norms[i], norms[j], sp.fields);
      if (s >= sp.threshold) edges.add((i, j, s, per));
    }
    return (sp, norms, edges);
  }

  /// 表 [rows] の各件をまとまりに束ね、件番号の順に [GroupRow] を返す。
  /// spec・列・比べる組の数が不正なら [HikariKitDoitsuException]。
  static List<GroupRow> group(List<List<String>> rows, String spec) {
    try {
      return _origGroup(rows, spec);
    } catch (lookErr) {
      lookAt(lookErr, DoitsuErrorLook.clusterGroup, [rows, spec]);
      rethrow;
    }
  }

  static List<GroupRow> _origGroup(List<List<String>> rows, String spec) {
    final (sp, norms, edges) = _prepare(rows, spec);
    final n = rows.length;
    final parent = List<int>.generate(n, (i) => i);
    int find(int x0) {
      var x = x0;
      while (parent[x] != x) {
        parent[x] = parent[parent[x]];
        x = parent[x];
      }
      return x;
    }

    final bestScore = List<int>.filled(n, -1);
    final bestPartner = List<int>.filled(n, -1);
    for (final (i, j, s, _) in edges) {
      final ri = find(i), rj = find(j);
      if (ri != rj) {
        if (ri < rj) {
          parent[rj] = ri;
        } else {
          parent[ri] = rj;
        }
      }
      for (final (a, b) in [(i, j), (j, i)]) {
        if (bestPartner[a] < 0 || s > bestScore[a] || (s == bestScore[a] && b < bestPartner[a])) {
          bestScore[a] = s;
          bestPartner[a] = b;
        }
      }
    }
    final out = <GroupRow>[];
    for (var i = 0; i < n; i++) {
      final rep = find(i);
      final rs = rep == i ? 100 : DoitsuCore.score(norms[i], norms[rep], sp.fields).$1;
      if (bestPartner[i] < 0) {
        out.add(GroupRow(i + 1, rep + 1, rep + 1, rs, 0, 0));
      } else {
        out.add(GroupRow(i + 1, rep + 1, rep + 1, rs, bestPartner[i] + 1, bestScore[i]));
      }
    }
    return out;
  }

  /// 比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に [PairRow] で返す。
  /// spec・列・比べる組の数が不正なら [HikariKitDoitsuException]。
  static List<PairRow> pairs(List<List<String>> rows, String spec) {
    try {
      return _origPairs(rows, spec);
    } catch (lookErr) {
      lookAt(lookErr, DoitsuErrorLook.clusterPairs, [rows, spec]);
      rethrow;
    }
  }

  static List<PairRow> _origPairs(List<List<String>> rows, String spec) {
    final (sp, _, edges) = _prepare(rows, spec);
    return [for (final (i, j, s, per) in edges) PairRow(i + 1, j + 1, s, DoitsuCore.fmtPer(sp.fields, per))];
  }
}
