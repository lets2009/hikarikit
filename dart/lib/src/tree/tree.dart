/// 親子の表（tree.tree.*）。表は `子|親|…`（親が空なら根。3 列目は path なら表示名・rollup なら値）。
/// 仕様は docs/hierarchy.md・docs/hierarchy-design.md。
library;

import '../bizcore/bizcore.dart';
import 'loaded.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

const int _outlineChars = 10000000; // dfs_order の番号の長さの合計の上限

typedef _Pre = (String, int, String?);

List<_Pre> _preorder(Loaded t, [int sort = 0, bool nums = false]) {
  List<String> roots;
  Map<String, List<String>> kids;
  if (sort == 0) {
    roots = t.roots;
    kids = t.kids;
  } else {
    roots = [...t.roots]..sort(compareCp);
    kids = {for (final e in t.kids.entries) e.key: ([...e.value]..sort(compareCp))};
  }
  final out = <_Pre>[];
  final stack = <_Pre>[];
  var used = 0;
  for (var i = roots.length - 1; i >= 0; i--) {
    stack.add((roots[i], 1, nums ? '${i + 1}' : null));
  }
  while (stack.isNotEmpty) {
    final (k, dep, num) = stack.removeLast();
    out.add((k, dep, num));
    final ch = kids[k]!;
    for (var i = ch.length - 1; i >= 0; i--) {
      String? nn;
      if (nums) {
        nn = '$num.${i + 1}';
        used += nn.length;
        if (used > _outlineChars) throw rangeError('番号が長すぎます', TreeErrorCodes.outlineTooLong);
      }
      stack.add((ch[i], dep + 1, nn));
    }
  }
  return out;
}

void _need(Loaded t, String k) {
  if (!t.row.containsKey(k)) throw invalid(null, '表に無い id です', TreeErrorCodes.unknownId);
}

Loaded _tree(List<List<String>> table) => load(needRows(table));

/// k の子孫（k を含まない）を深さ優先で。
List<String> _descend(Loaded t, String k) {
  final out = <String>[];
  final stack = [...t.kids[k]!.reversed];
  while (stack.isNotEmpty) {
    final u = stack.removeLast();
    out.add(u);
    stack.addAll(t.kids[u]!.reversed);
  }
  return out;
}

List<String> _up(Loaded t, String k) {
  final out = <String>[];
  var p = t.par[k];
  while (p != null) {
    out.add(p);
    p = t.par[p];
  }
  return out;
}

int _need01(int v) {
  if (v < 0 || v > 1) throw invalid(null, '0 か 1 です', ComErrorCodes.badEnum);
  return v;
}

/// 親子の表（tree.tree.*）
abstract final class Tree {
  /// 表の点検（DUPLICATE・ORPHAN・CYCLE の行）
  static List<List<String>> check(List<List<String>> table) {
    try {
      return _origCheck(table);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeCheck, [table]);
      rethrow;
    }
  }

  static List<List<String>> _origCheck(List<List<String>> table) {
    final t = load(needRows(table), true);
    final out = <List<String>>[];
    for (final k in t.ids) {
      if (t.dups.containsKey(k)) out.add(['DUPLICATE', k, '${t.dups[k]}']);
    }
    for (final k in t.orphans) {
      out.add(['ORPHAN', k, t.rawpar[k]!]);
    }
    for (final k in t.ids) {
      if (t.cyc.contains(k)) out.add(['CYCLE', k, '']);
    }
    return out;
  }

  /// 循環があるか
  static bool hasCycle(List<List<String>> table) {
    try {
      return _origHasCycle(table);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeHasCycle, [table]);
      rethrow;
    }
  }

  static bool _origHasCycle(List<List<String>> table) => load(needRows(table), true).cyc.isNotEmpty;

  /// 循環に含まれる id（表の順）
  static List<String> cycleMembers(List<List<String>> table) {
    try {
      return _origCycleMembers(table);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeCycleMembers, [table]);
      rethrow;
    }
  }

  static List<String> _origCycleMembers(List<List<String>> table) {
    final t = load(needRows(table), true);
    return [for (final k in t.ids) if (t.cyc.contains(k)) k];
  }

  /// 根
  static List<String> roots(List<List<String>> table) {
    try {
      return _origRoots(table);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeRoots, [table]);
      rethrow;
    }
  }

  static List<String> _origRoots(List<List<String>> table) => [..._tree(table).roots];

  /// 親が表に無い行の id
  static List<String> orphans(List<List<String>> table) {
    try {
      return _origOrphans(table);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeOrphans, [table]);
      rethrow;
    }
  }

  static List<String> _origOrphans(List<List<String>> table) => [..._tree(table).orphans];

  /// 子
  static List<String> children(List<List<String>> table, String id) {
    try {
      return _origChildren(table, id);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeChildren, [table, id]);
      rethrow;
    }
  }

  static List<String> _origChildren(List<List<String>> table, String id) {
    final t = _tree(table);
    _need(t, id);
    return [...t.kids[id]!];
  }

  /// 子孫（深さ優先）
  static List<String> descendants(List<List<String>> table, String id, bool includeSelf) {
    try {
      return _origDescendants(table, id, includeSelf);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeDescendants, [table, id]);
      rethrow;
    }
  }

  static List<String> _origDescendants(List<List<String>> table, String id, bool includeSelf) {
    final t = _tree(table);
    _need(t, id);
    return [if (includeSelf) id, ..._descend(t, id)];
  }

  /// 先祖（親から根へ）
  static List<String> ancestors(List<List<String>> table, String id) {
    try {
      return _origAncestors(table, id);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeAncestors, [table, id]);
      rethrow;
    }
  }

  static List<String> _origAncestors(List<List<String>> table, String id) {
    final t = _tree(table);
    _need(t, id);
    return _up(t, id);
  }

  /// 根から id までの経路（表示名を sep でつなぐ）
  static String path(List<List<String>> table, String id, String sep) {
    try {
      return _origPath(table, id, sep);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treePath, [table, id]);
      rethrow;
    }
  }

  static String _origPath(List<List<String>> table, String id, String sep) {
    final t = _tree(table);
    _need(t, id);
    String label(String k) {
      final r = t.row[k]!;
      return r.length >= 3 && r[2] != '' ? r[2] : k;
    }

    final chain = [id, ..._up(t, id)].reversed;
    return chain.map(label).join(sep);
  }

  /// 深さ（base 0 なら根が 0・1 なら根が 1）
  static int depth(List<List<String>> table, String id, int base) {
    try {
      return _origDepth(table, id, base);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeDepth, [table, id, base]);
      rethrow;
    }
  }

  static int _origDepth(List<List<String>> table, String id, int base) {
    final t = _tree(table);
    final b = _need01(base);
    _need(t, id);
    return _up(t, id).length + b;
  }

  /// 葉か
  static bool isLeaf(List<List<String>> table, String id) {
    try {
      return _origIsLeaf(table, id);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeIsLeaf, [table, id]);
      rethrow;
    }
  }

  static bool _origIsLeaf(List<List<String>> table, String id) {
    final t = _tree(table);
    _need(t, id);
    return t.kids[id]!.isEmpty;
  }

  /// 葉（深さ優先の順）
  static List<String> leaves(List<List<String>> table) {
    try {
      return _origLeaves(table);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeLeaves, [table]);
      rethrow;
    }
  }

  static List<String> _origLeaves(List<List<String>> table) {
    final t = _tree(table);
    return [for (final (k, _, _) in _preorder(t)) if (t.kids[k]!.isEmpty) k];
  }

  /// 部分木の大きさ（自分を含む）
  static int subtreeSize(List<List<String>> table, String id) {
    try {
      return _origSubtreeSize(table, id);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeSubtreeSize, [table, id]);
      rethrow;
    }
  }

  static int _origSubtreeSize(List<List<String>> table, String id) {
    final t = _tree(table);
    _need(t, id);
    return 1 + _descend(t, id).length;
  }

  /// id は ancestor の子孫か
  static bool isDescendant(List<List<String>> table, String id, String ancestor) {
    try {
      return _origIsDescendant(table, id, ancestor);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeIsDescendant, [table, id, ancestor]);
      rethrow;
    }
  }

  static bool _origIsDescendant(List<List<String>> table, String id, String ancestor) {
    final t = _tree(table);
    _need(t, id);
    _need(t, ancestor);
    return _up(t, id).contains(ancestor);
  }

  /// 最も近い共通の先祖。無ければ null
  static String? lowestCommonAncestor(List<List<String>> table, String a, String b) {
    try {
      return _origLowestCommonAncestor(table, a, b);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeLowestCommonAncestor, [table, a, b]);
      rethrow;
    }
  }

  static String? _origLowestCommonAncestor(List<List<String>> table, String a, String b) {
    final t = _tree(table);
    _need(t, a);
    _need(t, b);
    final sa = {a, ..._up(t, a)};
    for (final k in [b, ..._up(t, b)]) {
      if (sa.contains(k)) return k;
    }
    return null;
  }

  /// id の親を newParent に付け替えると循環になるか（newParent が空なら根にするので false）
  static bool wouldCycle(List<List<String>> table, String id, String newParent) {
    try {
      return _origWouldCycle(table, id, newParent);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeWouldCycle, [table, id, newParent]);
      rethrow;
    }
  }

  static bool _origWouldCycle(List<List<String>> table, String id, String newParent) {
    final t = _tree(table);
    _need(t, id);
    if (newParent == '') return false;
    _need(t, newParent);
    return newParent == id || _up(t, newParent).contains(id);
  }

  /// 深さ優先の順（番号|id|深さ）。sort 1 なら兄弟を id の順に
  static List<List<String>> dfsOrder(List<List<String>> table, int sort) {
    try {
      return _origDfsOrder(table, sort);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeDfsOrder, [table, sort]);
      rethrow;
    }
  }

  static List<List<String>> _origDfsOrder(List<List<String>> table, int sort) {
    final t = _tree(table);
    final s = _need01(sort);
    return [for (final (k, dep, num) in _preorder(t, s, true)) [num!, k, '$dep']];
  }

  /// 子の値の集計（agg 0 合計・1 件数・2 最大・3 最小）。行は 子|親|値
  static List<List<String>> rollup(List<List<String>> table, int agg) {
    try {
      return _origRollup(table, agg);
    } catch (lookErr) {
      lookAt(lookErr, TreeErrorLook.treeRollup, [table, agg]);
      rethrow;
    }
  }

  static List<List<String>> _origRollup(List<List<String>> table, int agg) {
    final rows = needRows(table);
    if (agg < 0 || agg > 3) throw invalid(null, '集計は 0〜3 です', ComErrorCodes.badEnum);
    final t = load(rows);
    final vals = <String, int>{};
    final ps = <(String, int, int)>[];
    for (final k in t.ids) {
      final r = t.row[k]!;
      if (r.length >= 3 && r[2] != '') {
        final (m, sc) = parseDec(r[2]);
        ps.add((k, m, sc));
      }
    }
    var s = 0;
    for (final p in ps) {
      if (p.$3 > s) s = p.$3;
    }
    for (final (k, m, sc) in ps) {
      vals[k] = rescale(m, sc, s);
    }
    final order = _preorder(t);
    final cnt = {for (final k in t.ids) k: vals.containsKey(k) ? 1 : 0};
    final tot = {for (final k in t.ids) k: (vals[k] ?? 0).big};
    final mx = <String, int?>{for (final k in t.ids) k: vals[k]};
    final mn = <String, int?>{for (final k in t.ids) k: vals[k]};
    for (final (k, _, _) in order.reversed) {
      final p = t.par[k];
      if (p == null) continue;
      cnt[p] = cnt[p]! + cnt[k]!;
      tot[p] = tot[p]! + tot[k]!;
      if (mx[k] != null && (mx[p] == null || mx[k]! > mx[p]!)) mx[p] = mx[k];
      if (mn[k] != null && (mn[p] == null || mn[k]! < mn[p]!)) mn[p] = mn[k];
    }
    final out = <List<String>>[];
    for (final (k, _, _) in order) {
      final own = vals.containsKey(k) ? fmtDec(vals[k]!, s) : '';
      String tv;
      if (agg == 0) {
        tv = fmtDec(ck(tot[k]!), s);
      } else if (agg == 1) {
        tv = '${cnt[k]}';
      } else if (agg == 2) {
        tv = mx[k] != null ? fmtDec(mx[k]!, s) : '';
      } else {
        tv = mn[k] != null ? fmtDec(mn[k]!, s) : '';
      }
      out.add([k, own, tv]);
    }
    return out;
  }
}
