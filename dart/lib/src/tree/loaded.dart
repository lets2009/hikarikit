// 親子の表の読み込み（tree と hiercode が使う内部の部品）。再帰を使わない。公開 API ではない。
import '../bizcore/bizcore.dart';
import 'error_codes.dart';

/// 読み込んだ親子の表。[ids] は出てきた順の id（重複は最初の行だけ）、[par] は親（根なら null）、[kids] は子（表の順）。
class Loaded {
  final List<String> ids = [];
  final Map<String, List<String>> row = {};
  final Map<String, int> dups = {}; // id -> 出てきた回数（2 以上）
  final Map<String, String> rawpar = {};
  final Map<String, String?> par = {};
  final List<String> orphans = [];
  Set<String> cyc = {};
  final Map<String, List<String>> kids = {};
  final List<String> roots = [];
}

/// 親子の表 `子|親|…` を読む。[tolerant] なら重複・循環があっても読む（診断用）。
/// 重複した id は最初の行を採る。親が表に無い行（親なし扱い）は orphans に入れ、根として扱う。
/// tolerant でなくて重複・循環があれば !INVALID。
Loaded load(List<List<String>> rows, [bool tolerant = false]) {
  final t = Loaded();
  for (final r in rows) {
    if (r.length < 2 || r[0] == '') throw invalid(null, '行の形が不正です（子|親|…）', TreeErrorCodes.badRow);
  }
  for (final r in rows) {
    final k = r[0];
    if (t.row.containsKey(k)) {
      t.dups[k] = (t.dups[k] ?? 1) + 1;
      continue;
    }
    t.row[k] = r;
    t.ids.add(k);
    t.rawpar[k] = r[1];
  }
  for (final k in t.ids) {
    final p = t.rawpar[k]!;
    if (p == '') {
      t.par[k] = null;
    } else if (t.row.containsKey(p)) {
      t.par[k] = p;
    } else {
      t.par[k] = null;
      t.orphans.add(k);
    }
  }
  t.cyc = cycleSet(t.ids, t.par);
  if (!tolerant && (t.dups.isNotEmpty || t.cyc.isNotEmpty)) throw invalid(null, 'id の重複か循環があります', TreeErrorCodes.dupOrCycle);
  for (final k in t.ids) {
    t.kids[k] = [];
  }
  for (final k in t.ids) {
    final p = t.par[k];
    if (p == null) {
      t.roots.add(k);
    } else {
      t.kids[p]!.add(k);
    }
  }
  return t;
}

/// 親をたどる辺でできる循環に含まれる id の集合。
Set<String> cycleSet(List<String> ids, Map<String, String?> par) {
  final state = <String, int>{};
  final cyc = <String>{};
  for (final s in ids) {
    if (state.containsKey(s)) continue;
    final path = <String>[];
    String? u = s;
    while (u != null && !state.containsKey(u)) {
      state[u] = 1;
      path.add(u);
      u = par[u];
    }
    if (u != null && state[u] == 1) {
      final j = path.indexOf(u);
      cyc.addAll(path.sublist(j));
    }
    for (final v in path) {
      state[v] = 2;
    }
  }
  return cyc;
}
