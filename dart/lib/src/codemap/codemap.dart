// コード変換表（旧コード→新コード）: 適用（ゆれの吸収・見つからないとき・1 対多の扱い）、検査（空・重複・1 対多・循環・連鎖）、
// ひっくり返す・つなぐ（仕様は 説明書_データ移行モジュール.md）。
import '../bizcore/errors.dart';
import '../migrate/migrate_core.dart';
import 'error_codes.dart';
import '../com_error_codes.dart';
import '../com_error_detail.dart';

const Map<int, String> _reasonsMap = {
  1: '旧コードが空です',
  2: '新コードが空です',
  3: '同じ行が重複しています',
  4: '同じ旧コードに別の新コードがあります（1対多）',
  5: '旧コードと新コードが同じです',
  6: '循環しています',
  7: '連鎖しています（新コードがさらに別のコードに変わります）',
};

class _O {
  int missing = 0, dup = 0, fold = 0, header = 0, blank = 0, unmatched = 0;
  String? dflt;
}

_O _mapOptsOf(String options, List<String> allowed) {
  final o = parseOpts(options, allowed);
  final r = _O()
    ..missing = optInt(o, 'missing', 0, 3, 0)
    ..dup = optInt(o, 'dup', 0, 2, 0)
    ..fold = optInt(o, 'fold', 0, 7, 0)
    ..header = optInt(o, 'header', 0, 1, 0)
    ..blank = optInt(o, 'blank', 0, 1, 0)
    ..unmatched = optInt(o, 'unmatched', 0, 2, 0)
    ..dflt = o['default'];
  if (r.missing == 3 && r.dflt == null) throw invalid('default', '不正な値です', CodemapErrorCodes.missingDefault);
  return r;
}

List<(int, String, String)> _loadMap(List<List<String>> table, int header, [String label = 'map']) {
  checkTable(table);
  final out = <(int, String, String)>[];
  for (var i = 1; i <= table.length; i++) {
    final r = table[i - 1];
    if (header != 0 && i == 1) continue;
    if (r.length < 2) throw invalid('$label:$i', '不正な値です', CodemapErrorCodes.shortMapRow);
    out.add((i, r[0], r[1]));
  }
  return out;
}

Map<String, List<String>> _index(List<(int, String, String)> entries, int fold) {
  final idx = <String, List<String>>{};
  for (final (_, old, nw) in entries) {
    idx.putIfAbsent(foldKey(old, fold), () => []).add(nw);
  }
  return idx;
}

String _lookup(String code, Map<String, List<String>> idx, _O o) {
  if (o.blank != 0 && strip(code) == '') return code;
  final key = foldKey(code, o.fold);
  final news = idx[key];
  if (news == null) {
    final m = o.missing;
    if (m == 0) throw invalid(null, '不正な値です', CodemapErrorCodes.codeNotFound);
    if (m == 1) return code;
    if (m == 2) return '';
    return o.dflt!;
  }
  if (news.toSet().length > 1) {
    if (o.dup == 0) throw invalid(null, '不正な値です', CodemapErrorCodes.conflictingMapping);
    return o.dup == 1 ? news.first : news.last;
  }
  return news.first;
}

/// 辺 旧→新（空・自分自身は除く）。(行, 旧キー, 新キー) の並び。
List<(int, String, String)> _graph(List<(int, String, String)> entries, int fold) {
  final out = <(int, String, String)>[];
  for (final (i, old, nw) in entries) {
    final a = foldKey(old, fold), b = foldKey(nw, fold);
    if (strip(old) != '' && strip(nw) != '' && a != b) out.add((i, a, b));
  }
  return out;
}

/// 強連結成分（Tarjan・再帰なし）。ノード → 成分番号 と 成分ごとの要素数。
(Map<String, int>, Map<int, int>) _scc(List<(int, String, String)> edges) {
  final adj = <String, List<String>>{};
  for (final (_, a, b) in edges) {
    adj.putIfAbsent(a, () => []).add(b);
    adj.putIfAbsent(b, () => []);
  }
  final index = <String, int>{}, low = <String, int>{};
  final onst = <String>{};
  final comp = <String, int>{};
  final stack = <String>[];
  var counter = 0, ncomp = 0;
  final sizes = <int, int>{};
  final roots = adj.keys.toList()..sort(cmpStr);
  for (final root in roots) {
    if (index.containsKey(root)) continue;
    final work = <(String, int)>[(root, 0)];
    index[root] = low[root] = counter;
    counter += 1;
    stack.add(root);
    onst.add(root);
    while (work.isNotEmpty) {
      final (v, pi) = work.last;
      if (pi < adj[v]!.length) {
        work[work.length - 1] = (v, pi + 1);
        final w = adj[v]![pi];
        if (!index.containsKey(w)) {
          index[w] = low[w] = counter;
          counter += 1;
          stack.add(w);
          onst.add(w);
          work.add((w, 0));
        } else if (onst.contains(w)) {
          low[v] = low[v]! < index[w]! ? low[v]! : index[w]!;
        }
      } else {
        work.removeLast();
        if (work.isNotEmpty) {
          final u = work.last.$1;
          low[u] = low[u]! < low[v]! ? low[u]! : low[v]!;
        }
        if (low[v] == index[v]) {
          var n = 0;
          while (true) {
            final w = stack.removeLast();
            onst.remove(w);
            comp[w] = ncomp;
            n += 1;
            if (w == v) break;
          }
          sizes[ncomp] = n;
          ncomp += 1;
        }
      }
    }
  }
  return (comp, sizes);
}

List<String> _sortedStrs(Iterable<String> xs) => xs.toList()..sort(cmpStr);

/// コード変換表（旧コード→新コード）の適用・検査・組み替え（関数 id `codemap.map.*`）。表は「旧|新」の 2 列の行（足りない行は !INVALID@map:行）。
abstract final class CodemapMap {
  /// 変換表のキーのゆれをそろえる
  static String normalizeKey(String code, int fold) {
    try {
      return _origNormalizeKey(code, fold);
    } catch (lookErr) {
      lookAt(lookErr, CodemapErrorLook.mapNormalizeKey, [null, fold]);
      rethrow;
    }
  }

  static String _origNormalizeKey(String code, int fold) {
    if (fold < 0 || fold > 7) throw invalid(null, '不正な値です', ComErrorCodes.badEnum);
    return foldKey(code, fold);
  }

  static const List<String> _applyOpts = ['missing', 'default', 'dup', 'fold', 'header', 'blank'];

  /// 旧コードを新コードに変える（見つからないときの扱いを選ぶ）
  static String apply(String code, List<List<String>> mp, String options) {
    try {
      return _origApply(code, mp, options);
    } catch (lookErr) {
      lookAt(lookErr, CodemapErrorLook.mapApply, [code, mp, options]);
      rethrow;
    }
  }

  static String _origApply(String code, List<List<String>> mp, String options) {
    final o = _mapOptsOf(options, _applyOpts);
    return _lookup(code, _index(_loadMap(mp, o.header), o.fold), o);
  }

  /// コードの一覧をまとめて変える
  static List<String> applyAll(List<String> codes, List<List<String>> mp, String options) {
    try {
      return _origApplyAll(codes, mp, options);
    } catch (lookErr) {
      lookAt(lookErr, CodemapErrorLook.mapApplyAll, [null, mp, options]);
      rethrow;
    }
  }

  static List<String> _origApplyAll(List<String> codes, List<List<String>> mp, String options) {
    final o = _mapOptsOf(options, _applyOpts);
    if (codes.length > maxList) throw rangeError('範囲の外です', CodemapErrorCodes.listTooLong);
    final idx = _index(_loadMap(mp, o.header), o.fold);
    final out = <String>[];
    for (var i = 1; i <= codes.length; i++) {
      try {
        out.add(_lookup(codes[i - 1], idx, o));
      } catch (e) {
        if (!isCatch(e)) rethrow;
        throw at(e, '$i');
      }
    }
    return out;
  }

  /// 表の 1 列のコードを変える
  static List<List<String>> applyColumn(List<List<String>> table, int col, List<List<String>> mp, String options) {
    try {
      return _origApplyColumn(table, col, mp, options);
    } catch (lookErr) {
      lookAt(lookErr, CodemapErrorLook.mapApplyColumn, [null, col, mp, options]);
      rethrow;
    }
  }

  static List<List<String>> _origApplyColumn(List<List<String>> table, int col, List<List<String>> mp, String options) {
    final o = _mapOptsOf(options, _applyOpts);
    needCol(col);
    // 変換表には header を付けない（header オプションはデータ表の見出し行）
    final idx = _index(_loadMap(mp, 0), o.fold);
    checkTable(table);
    final out = <List<String>>[];
    for (var ri = 1; ri <= table.length; ri++) {
      final row = List<String>.of(table[ri - 1]);
      if (!(o.header != 0 && ri == 1)) {
        String v;
        try {
          v = _lookup(cell(row, col), idx, o);
        } catch (e) {
          if (!isCatch(e)) rethrow;
          throw at(e, '$ri:$col');
        }
        while (col > row.length) {
          row.add('');
        }
        row[col - 1] = v;
      }
      out.add(row);
    }
    return out;
  }

  /// 変換表の誤りを調べる（空・重複・1 対多・旧=新・循環・連鎖）
  static List<List<String>> check(List<List<String>> mp, String options) {
    try {
      return _origCheck(mp, options);
    } catch (lookErr) {
      lookAt(lookErr, CodemapErrorLook.mapCheck, [mp, options]);
      rethrow;
    }
  }

  static List<List<String>> _origCheck(List<List<String>> mp, String options) {
    final o = _mapOptsOf(options, const ['fold', 'header']);
    final ent = _loadMap(mp, o.header);
    final fold = o.fold;
    final problems = <(int, int, String, String)>[];
    final seen = <(String, String), int>{};
    final newsOf = <String, Set<String>>{};
    for (final (_, old, nw) in ent) {
      newsOf.putIfAbsent(foldKey(old, fold), () => {}).add(foldKey(nw, fold));
    }
    final edges = _graph(ent, fold);
    final (comp, sizes) = _scc(edges);
    final outgoing = <String, bool>{};
    for (final (_, a, _) in edges) {
      outgoing[a] = true;
    }
    for (final (i, old, nw) in ent) {
      final ko = foldKey(old, fold), kn = foldKey(nw, fold);
      final blankO = strip(old) == '', blankN = strip(nw) == '';
      if (blankO) problems.add((i, 1, old, nw));
      if (blankN) problems.add((i, 2, old, nw));
      if (!blankO) {
        final sk = (ko, kn);
        if (seen.containsKey(sk)) problems.add((i, 3, old, nw));
        seen.putIfAbsent(sk, () => i);
        if (newsOf[ko]!.length > 1) problems.add((i, 4, old, nw));
      }
      if (!blankO && !blankN && ko == kn) problems.add((i, 5, old, nw));
      if (!blankO && !blankN && ko != kn) {
        if (sizes[comp[ko]]! >= 2 && comp[ko] == comp[kn]) {
          problems.add((i, 6, old, nw));
        } else if (outgoing[kn] == true) {
          problems.add((i, 7, old, nw));
        }
      }
    }
    // 安定な並べ替え（行・理由の順。同じなら出てきた順）
    final idx = List<int>.generate(problems.length, (k) => k)
      ..sort((x, y) {
        final a = problems[x], b = problems[y];
        if (a.$1 != b.$1) return a.$1.compareTo(b.$1);
        if (a.$2 != b.$2) return a.$2.compareTo(b.$2);
        return x.compareTo(y); // 同じ行・同じ理由の問題は 1 つしか出ないので、この並びの決めは動かない // coverage:ignore-line
      });
    return [
      for (final k in idx) ['${problems[k].$1}', problems[k].$3, problems[k].$4, '${problems[k].$2}', _reasonsMap[problems[k].$2]!]
    ];
  }

  /// 変換表の循環を見つける
  static List<List<String>> findCycles(List<List<String>> mp, String options) {
    try {
      return _origFindCycles(mp, options);
    } catch (lookErr) {
      lookAt(lookErr, CodemapErrorLook.mapFindCycles, [mp, options]);
      rethrow;
    }
  }

  static List<List<String>> _origFindCycles(List<List<String>> mp, String options) {
    final o = _mapOptsOf(options, const ['fold', 'header']);
    final edges = _graph(_loadMap(mp, o.header), o.fold);
    final (comp, sizes) = _scc(edges);
    final groups = <int, List<String>>{};
    comp.forEach((node, c) {
      if (sizes[c]! >= 2) groups.putIfAbsent(c, () => []).add(node);
    });
    final ordered = [for (final v in groups.values) _sortedStrs(v)]..sort((a, b) => cmpStr(a[0], b[0]));
    final out = <List<String>>[];
    for (var n = 1; n <= ordered.length; n++) {
      for (final m in ordered[n - 1]) {
        out.add(['$n', m]);
      }
    }
    return out;
  }

  /// 多対 1（別の旧コードが同じ新コードになる）を見つける
  static List<List<String>> manyToOne(List<List<String>> mp, String options) {
    try {
      return _origManyToOne(mp, options);
    } catch (lookErr) {
      lookAt(lookErr, CodemapErrorLook.mapManyToOne, [mp, options]);
      rethrow;
    }
  }

  static List<List<String>> _origManyToOne(List<List<String>> mp, String options) {
    final o = _mapOptsOf(options, const ['fold', 'header']);
    final byNew = <String, Set<String>>{};
    for (final (_, old, nw) in _loadMap(mp, o.header)) {
      byNew.putIfAbsent(nw, () => {}).add(foldKey(old, o.fold));
    }
    return [
      for (final n in _sortedStrs(byNew.keys))
        if (byNew[n]!.length >= 2)
          for (final old in _sortedStrs(byNew[n]!)) [n, old]
    ];
  }

  /// 1 対多（同じ旧コードに別の新コードがある）を見つける
  static List<List<String>> oneToMany(List<List<String>> mp, String options) {
    try {
      return _origOneToMany(mp, options);
    } catch (lookErr) {
      lookAt(lookErr, CodemapErrorLook.mapOneToMany, [mp, options]);
      rethrow;
    }
  }

  static List<List<String>> _origOneToMany(List<List<String>> mp, String options) {
    final o = _mapOptsOf(options, const ['fold', 'header']);
    final byOld = <String, Set<String>>{};
    for (final (_, old, nw) in _loadMap(mp, o.header)) {
      byOld.putIfAbsent(foldKey(old, o.fold), () => {}).add(nw);
    }
    return [
      for (final k in _sortedStrs(byOld.keys))
        if (byOld[k]!.length >= 2)
          for (final n in _sortedStrs(byOld[k]!)) [k, n]
    ];
  }

  /// 新から旧への表にひっくり返す
  static List<List<String>> invert(List<List<String>> mp, String options) {
    try {
      return _origInvert(mp, options);
    } catch (lookErr) {
      lookAt(lookErr, CodemapErrorLook.mapInvert, [mp, options]);
      rethrow;
    }
  }

  static List<List<String>> _origInvert(List<List<String>> mp, String options) {
    final o = _mapOptsOf(options, const ['dup', 'header']);
    final order = <String>[];
    final olds = <String, List<String>>{};
    for (final (i, old, nw) in _loadMap(mp, o.header)) {
      if (strip(old) == '' || strip(nw) == '') throw invalid('map:$i', '不正な値です', CodemapErrorCodes.blankCodeInMap);
      if (!olds.containsKey(nw)) {
        olds[nw] = [];
        order.add(nw);
      }
      if (!olds[nw]!.contains(old)) {
        olds[nw]!.add(old);
        if (olds[nw]!.length > 1 && o.dup == 0) throw invalid('map:$i', '不正な値です', CodemapErrorCodes.conflictingMapping);
      }
    }
    return [
      for (final n in order) [n, o.dup != 2 ? olds[n]!.first : olds[n]!.last]
    ];
  }

  /// 変換表に無いコード（抜け）を探す
  static List<String> unmapped(List<String> codes, List<List<String>> mp, String options) {
    try {
      return _origUnmapped(codes, mp, options);
    } catch (lookErr) {
      lookAt(lookErr, CodemapErrorLook.mapUnmapped, [null, mp, options]);
      rethrow;
    }
  }

  static List<String> _origUnmapped(List<String> codes, List<List<String>> mp, String options) {
    final o = _mapOptsOf(options, const ['fold', 'header']);
    if (codes.length > maxList) throw rangeError('範囲の外です', CodemapErrorCodes.listTooLong);
    final keys = {for (final (_, old, _) in _loadMap(mp, o.header)) foldKey(old, o.fold)};
    final out = <String>[];
    final seen = <String>{};
    for (final c in codes) {
      final k = foldKey(c, o.fold);
      if (!keys.contains(k) && !seen.contains(k)) {
        seen.add(k);
        out.add(k);
      }
    }
    return out;
  }

  /// 使われていない旧コードを探す
  static List<String> unused(List<String> codes, List<List<String>> mp, String options) {
    try {
      return _origUnused(codes, mp, options);
    } catch (lookErr) {
      lookAt(lookErr, CodemapErrorLook.mapUnused, [null, mp, options]);
      rethrow;
    }
  }

  static List<String> _origUnused(List<String> codes, List<List<String>> mp, String options) {
    final o = _mapOptsOf(options, const ['fold', 'header']);
    if (codes.length > maxList) throw rangeError('範囲の外です', CodemapErrorCodes.listTooLong);
    final used = {for (final c in codes) foldKey(c, o.fold)};
    final out = <String>[];
    final seen = <String>{};
    for (final (_, old, _) in _loadMap(mp, o.header)) {
      final k = foldKey(old, o.fold);
      if (!used.contains(k) && !seen.contains(k)) {
        seen.add(k);
        out.add(k);
      }
    }
    return out;
  }

  /// 2 つの変換表をつなぐ（旧→中間→新）
  static List<List<String>> compose(List<List<String>> a, List<List<String>> b, String options) {
    try {
      return _origCompose(a, b, options);
    } catch (lookErr) {
      lookAt(lookErr, CodemapErrorLook.mapCompose, [a, b, options]);
      rethrow;
    }
  }

  static List<List<String>> _origCompose(List<List<String>> a, List<List<String>> b, String options) {
    final o = _mapOptsOf(options, const ['unmatched', 'dup', 'fold']);
    final idx = _index(_loadMap(b, 0, 'b'), o.fold);
    final out = <List<String>>[];
    for (final (i, old, mid) in _loadMap(a, 0, 'a')) {
      final news = idx[foldKey(mid, o.fold)];
      if (news == null) {
        if (o.unmatched == 0) continue;
        if (o.unmatched == 1) {
          out.add([old, mid]);
          continue;
        }
        throw invalid('a:$i', '不正な値です', CodemapErrorCodes.unmatchedMiddle);
      }
      if (news.toSet().length > 1) {
        if (o.dup == 0) throw invalid('a:$i', '不正な値です', CodemapErrorCodes.conflictingMapping);
        out.add([old, o.dup == 1 ? news.first : news.last]);
      } else {
        out.add([old, news.first]);
      }
    }
    return out;
  }
}
