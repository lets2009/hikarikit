// 前後の 2 つの表をキーで突き合わせた差分（追加・削除・変更した列・件数）の抽出（仕様は 説明書_データ移行モジュール.md）。
import '../bizcore/errors.dart';
import '../migrate/migrate_core.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

class _Spec {
  List<int> key = [];
  List<int>? cols;
  int header = 0, dupkey = 0, trim = 0;
  List<int> num = [];
}

_Spec _deltaSpec(String spec) {
  final o = parseOpts(spec, const ['key', 'cols', 'header', 'dupkey', 'trim', 'num'], const ['key']);
  final s = _Spec();
  s.key = parseCols(o['key']!, 'key', 20);
  s.cols = optCols(o, 'cols', maxCols);
  if (s.cols != null && s.cols!.any(s.key.contains)) throw invalid('cols', '不正な値です', DeltaErrorCodes.colsOverlapKey);
  s.num = optCols(o, 'num', maxCols) ?? [];
  s.header = optInt(o, 'header', 0, 1, 0);
  s.dupkey = optInt(o, 'dupkey', 0, 2, 0);
  s.trim = optInt(o, 'trim', 0, 1, 0);
  return s;
}

/// キーの順に並べた [(キーの組, 行)]。同じキーは dupkey: 0 !INVALID@label:行・1 最初の行・2 最後の行。並べ替えは安定。
List<(List<String>, List<String>)> _loadKeyed(
    List<List<String>> table, List<int> key, int header, int dupkey, int trim, String label) {
  checkTable(table);
  final items = <(List<String>, int, List<String>)>[];
  for (var i = 1; i <= table.length; i++) {
    if (header != 0 && i == 1) continue;
    final r = table[i - 1];
    items.add(([for (final c in key) trim != 0 ? strip(cell(r, c)) : cell(r, c)], i, r));
  }
  items.sort((a, b) {
    final c = cmpKey(a.$1, b.$1);
    return c != 0 ? c : a.$2.compareTo(b.$2); // 安定（同じキーは行の順）
  });
  final out = <(List<String>, List<String>)>[];
  final dups = <int>[];
  for (final (k, i, r) in items) {
    if (out.isNotEmpty && eqKey(out.last.$1, k)) {
      dups.add(i);
      if (dupkey == 2) out[out.length - 1] = (k, r);
      continue;
    }
    out.add((k, r));
  }
  if (dups.isNotEmpty && dupkey == 0) {
    throw invalid('$label:${dups.reduce((a, b) => a < b ? a : b)}', '不正な値です', DeltaErrorCodes.duplicateKey); // 2 回目以降の行のうち、いちばん若い行
  }
  return out;
}

bool _cellsEqual(String a0, String b0, int trim, bool numeric) {
  var a = a0, b = b0;
  if (trim != 0) {
    a = strip(a);
    b = strip(b);
  }
  if (numeric) {
    if (a == '' && b == '') return true;
    try {
      return decCmp(readNumber(a, 0), readNumber(b, 0)) == 0;
    } catch (e) {
      if (!isCatch(e)) rethrow;
      return a == b;
    }
  }
  return a == b;
}

class _Ev {
  final String kind;
  final List<String>? ra, rb;
  final List<int> ch;
  _Ev(this.kind, this.ra, this.rb, this.ch);
}

(List<_Ev>, List<int>) _delta(List<List<String>> before, List<List<String>> after, String specText) {
  final s = _deltaSpec(specText);
  final a = _loadKeyed(before, s.key, s.header, s.dupkey, s.trim, 'before');
  final b = _loadKeyed(after, s.key, s.header, s.dupkey, s.trim, 'after');
  final wa = width(before), wb = width(after);
  final w = wa > wb ? wa : wb;
  final cmpCols = s.cols ?? [for (var c = 1; c <= w; c++) if (!s.key.contains(c)) c];
  final events = <_Ev>[];
  var i = 0, j = 0;
  while (i < a.length || j < b.length) {
    if (j >= b.length || (i < a.length && cmpKey(a[i].$1, b[j].$1) < 0)) {
      events.add(_Ev('D', a[i].$2, null, const []));
      i++;
    } else if (i >= a.length || cmpKey(b[j].$1, a[i].$1) < 0) {
      events.add(_Ev('A', null, b[j].$2, const []));
      j++;
    } else {
      final ra = a[i].$2, rb = b[j].$2;
      final ch = [for (final c in cmpCols) if (!_cellsEqual(cell(ra, c), cell(rb, c), s.trim, s.num.contains(c))) c];
      events.add(_Ev(ch.isNotEmpty ? 'C' : 'U', ra, rb, ch));
      i++;
      j++;
    }
  }
  return (events, s.key);
}

/// 前後の表の差分（追加・変更・削除）の抽出（関数 id `delta.diff.*`）。
abstract final class DeltaDiff {
  /// 前後の表の差分（追加・変更の列・削除）
  static List<List<String>> diff(List<List<String>> before, List<List<String>> after, String spec) {
    try {
      return _origDiff(before, after, spec);
    } catch (lookErr) {
      lookAt(lookErr, DeltaErrorLook.diffDiff, [before, after, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origDiff(List<List<String>> before, List<List<String>> after, String spec) {
    final (events, key) = _delta(before, after, spec);
    final out = <List<String>>[];
    for (final e in events) {
      final base = e.rb ?? e.ra!;
      final keycells = [for (final c in key) cell(base, c)];
      if (e.kind == 'A' || e.kind == 'D') {
        out.add([e.kind, '0', '', '', ...keycells]);
      } else if (e.kind == 'C') {
        for (final c in e.ch) {
          out.add(['C', '$c', cell(e.ra!, c), cell(e.rb!, c), ...keycells]);
        }
      }
    }
    return out;
  }

  /// 追加された行
  static List<List<String>> added(List<List<String>> before, List<List<String>> after, String spec) {
    try {
      return _origAdded(before, after, spec);
    } catch (lookErr) {
      lookAt(lookErr, DeltaErrorLook.diffAdded, [before, after, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origAdded(List<List<String>> before, List<List<String>> after, String spec) =>
      [for (final e in _delta(before, after, spec).$1) if (e.kind == 'A') List<String>.of(e.rb!)];

  /// 削除された行
  static List<List<String>> deleted(List<List<String>> before, List<List<String>> after, String spec) {
    try {
      return _origDeleted(before, after, spec);
    } catch (lookErr) {
      lookAt(lookErr, DeltaErrorLook.diffDeleted, [before, after, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origDeleted(List<List<String>> before, List<List<String>> after, String spec) =>
      [for (final e in _delta(before, after, spec).$1) if (e.kind == 'D') List<String>.of(e.ra!)];

  /// 変更された行（後の姿）
  static List<List<String>> changedRows(List<List<String>> before, List<List<String>> after, String spec) {
    try {
      return _origChangedRows(before, after, spec);
    } catch (lookErr) {
      lookAt(lookErr, DeltaErrorLook.diffChangedRows, [before, after, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origChangedRows(List<List<String>> before, List<List<String>> after, String spec) =>
      [for (final e in _delta(before, after, spec).$1) if (e.kind == 'C') List<String>.of(e.rb!)];

  /// 追加・変更・削除・変更なしの件数
  static List<int> summary(List<List<String>> before, List<List<String>> after, String spec) {
    try {
      return _origSummary(before, after, spec);
    } catch (lookErr) {
      lookAt(lookErr, DeltaErrorLook.diffSummary, [before, after, spec]);
      rethrow;
    }
  }

  static List<int> _origSummary(List<List<String>> before, List<List<String>> after, String spec) {
    final n = {'A': 0, 'C': 0, 'D': 0, 'U': 0};
    for (final e in _delta(before, after, spec).$1) {
      n[e.kind] = n[e.kind]! + 1;
    }
    return [n['A']!, n['C']!, n['D']!, n['U']!];
  }

  /// 列ごとの変更の件数
  static List<List<String>> changedColumns(List<List<String>> before, List<List<String>> after, String spec) {
    try {
      return _origChangedColumns(before, after, spec);
    } catch (lookErr) {
      lookAt(lookErr, DeltaErrorLook.diffChangedColumns, [before, after, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origChangedColumns(List<List<String>> before, List<List<String>> after, String spec) {
    final cnt = <int, int>{};
    for (final e in _delta(before, after, spec).$1) {
      for (final c in e.ch) {
        cnt[c] = (cnt[c] ?? 0) + 1;
      }
    }
    final ks = cnt.keys.toList()..sort();
    return [for (final c in ks) ['$c', '${cnt[c]}']];
  }

  /// 前後で差分が無いか
  static bool isSame(List<List<String>> before, List<List<String>> after, String spec) {
    try {
      return _origIsSame(before, after, spec);
    } catch (lookErr) {
      lookAt(lookErr, DeltaErrorLook.diffIsSame, [before, after, spec]);
      rethrow;
    }
  }

  static bool _origIsSame(List<List<String>> before, List<List<String>> after, String spec) =>
      _delta(before, after, spec).$1.every((e) => e.kind == 'U');
}
