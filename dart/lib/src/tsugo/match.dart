import '../nayose/nayose.dart';
import 'match_row.dart';
import 'hikarikit_tsugo_exception.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

class _Cmp {
  final int left;
  final int right;
  final String kind;
  final BigInt tol;
  _Cmp(this.left, this.right, this.kind, this.tol);
}

class _Spec {
  final List<(int, int)> keys = [];
  final List<_Cmp> cmps = [];
  int norm = 0;
  bool best = false;
}

class _Eval {
  final String status;
  final List<int> cols;
  final int cost;
  final int left;
  final int right;
  _Eval(this.status, this.cols, this.cost, this.left, this.right);
}

/// 2 つの表の突合。仕様は 説明書_突合モジュール.md。浮動小数点は使わない。
/// 整数は [BigInt] で扱うので、Web（53 ビット）でも 18 桁の金額を正しく比べる。
class Match {
  Match._(); // インスタンスを作らせないための private コンストラクタ // coverage:ignore-line

  static final RegExp _cols = RegExp(r'^([1-9][0-9]{0,8}):([1-9][0-9]{0,8})$');
  static final RegExp _tol = RegExp(r'^(0|[1-9][0-9]{0,17})$');
  static final RegExp _norm = RegExp(r'^(0|[1-9][0-9]{0,2})$');
  static final RegExp _int = RegExp(r'^-?[0-9]{1,18}$');
  static final RegExp _date = RegExp(r'^([0-9]{4})-([0-9]{2})-([0-9]{2})$');
  static const List<String> _kinds = ['text', 'amount', 'date', 'number'];
  static const List<String> _statuses = ['MATCH', 'DIFF', 'LEFT', 'RIGHT', 'BAD'];

  static HikariKitTsugoException _bad(String msg, [String? errorCode]) => HikariKitTsugoException(msg, errorCode);

  static _Spec _parseSpec(String spec) {
    final seen = <String, String>{};
    for (final part in spec.split(';')) {
      final i = part.indexOf('=');
      if (i < 0) throw _bad('spec は 名前=値 を ; でつなぐ', TsugoErrorCodes.specSyntax);
      final name = part.substring(0, i);
      if (!(name == 'key' || name == 'cmp' || name == 'norm' || name == 'match') || seen.containsKey(name)) {
        throw _bad('spec の名前が不正です: $name', TsugoErrorCodes.badSpecName);
      }
      seen[name] = part.substring(i + 1);
    }
    if (!seen.containsKey('key')) throw _bad('spec に key がありません', TsugoErrorCodes.missingKey);
    final s = _Spec();
    for (final x in seen['key']!.split(',')) {
      final m = _cols.firstMatch(x);
      if (m == null) throw _bad('key の列の組が不正です', TsugoErrorCodes.badKey);
      s.keys.add((int.parse(m.group(1)!), int.parse(m.group(2)!)));
    }
    if (seen.containsKey('cmp')) {
      for (final x in seen['cmp']!.split(',')) {
        final f = x.split(':');
        if (f.length != 4 || !_kinds.contains(f[2]) || !_tol.hasMatch(f[3])) throw _bad('cmp の項目が不正です', TsugoErrorCodes.badCmp);
        final m = _cols.firstMatch('${f[0]}:${f[1]}');
        if (m == null) throw _bad('cmp の列の組が不正です', TsugoErrorCodes.badCmp);
        final tol = BigInt.parse(f[3]);
        if ((f[2] == 'text' || f[2] == 'number') && tol != BigInt.zero) throw _bad('text・number の許容は 0', TsugoErrorCodes.badCmp);
        s.cmps.add(_Cmp(int.parse(m.group(1)!), int.parse(m.group(2)!), f[2], tol));
      }
    }
    if (seen.containsKey('norm')) {
      final v = seen['norm']!;
      if (!_norm.hasMatch(v) || int.parse(v) > 255) throw _bad('norm は 0〜255', TsugoErrorCodes.badNorm);
      s.norm = int.parse(v);
    }
    final match = seen['match'] ?? 'order';
    if (!(match == 'order' || match == 'best')) throw _bad('match は order か best', TsugoErrorCodes.badMatchMode);
    s.best = match == 'best';
    return s;
  }

  static BigInt? _readInt(String s) => _int.hasMatch(s) ? BigInt.parse(s) : null;

  static int _daysFromCivil(int y0, int m, int d) {
    final y = m <= 2 ? y0 - 1 : y0;
    final era = (y >= 0 ? y : y - 399) ~/ 400;
    final yoe = y - era * 400;
    final doy = (153 * (m > 2 ? m - 3 : m + 9) + 2) ~/ 5 + d - 1;
    final doe = yoe * 365 + yoe ~/ 4 - yoe ~/ 100 + doy;
    return era * 146097 + doe - 719468;
  }

  /// YYYY-MM-DD（暦として正しいもの。年は 0001〜9999）→ 通し日数。読めなければ null。
  static int? _readDate(String s) {
    final m = _date.firstMatch(s);
    if (m == null) return null;
    final y = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final d = int.parse(m.group(3)!);
    if (y < 1 || mo < 1 || mo > 12) return null;
    final leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
    final dim = [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (d < 1 || d > dim[mo - 1]) return null;
    return _daysFromCivil(y, mo, d);
  }

  static String _cell(List<String> row, int c) => c <= row.length ? row[c - 1] : '';

  static String _nz(String s, int norm) => norm != 0 ? Nayose.normalizeText(s, norm) : s;

  static String? _keyOf(List<String> row, _Spec sp, int side) {
    final b = StringBuffer();
    for (final k in sp.keys) {
      final c = _nz(_cell(row, side == 0 ? k.$1 : k.$2), sp.norm);
      if (c.isEmpty) return null;
      b
        ..write(c.length)
        ..write(':')
        ..write(c);
    }
    return b.toString();
  }

  static _Eval _evaluate(List<String> lrow, List<String> rrow, _Spec sp, int li, int ri) {
    final bad = <int>[];
    final diff = <int>[];
    var n = 0;
    for (final c in sp.cmps) {
      n++;
      final a = _cell(lrow, c.left);
      final b = _cell(rrow, c.right);
      if (c.kind == 'text') {
        if (_nz(a, sp.norm) != _nz(b, sp.norm)) diff.add(n);
        continue;
      }
      final BigInt? x;
      final BigInt? y;
      if (c.kind == 'date') {
        final dx = _readDate(a);
        final dy = _readDate(b);
        x = dx == null ? null : BigInt.from(dx);
        y = dy == null ? null : BigInt.from(dy);
      } else {
        x = _readInt(a);
        y = _readInt(b);
      }
      if (x == null || y == null) {
        bad.add(n);
      } else if ((x - y).abs() > c.tol) {
        diff.add(n);
      }
    }
    if (bad.isNotEmpty) return _Eval('BAD', bad, bad.length + diff.length, li, ri);
    if (diff.isNotEmpty) return _Eval('DIFF', diff, diff.length, li, ri);
    return _Eval('MATCH', const [], 0, li, ri);
  }

  /// [left]・[right]（文字列の表）を [spec] に従って突き合わせる。
  ///
  /// spec が不正、列の番号が表の幅を超えるときは [HikariKitTsugoException]。
  static List<MatchRow> reconcile(List<List<String>> left, List<List<String>> right, String spec) {
    try {
      return _origReconcile(left, right, spec);
    } catch (lookErr) {
      lookAt(lookErr, TsugoErrorLook.matchReconcile, [left, right, spec]);
      rethrow;
    }
  }

  static List<MatchRow> _origReconcile(List<List<String>> left, List<List<String>> right, String spec) {
    final sp = _parseSpec(spec);
    for (var side = 0; side < 2; side++) {
      final tbl = side == 0 ? left : right;
      if (tbl.isEmpty) continue;
      var width = 0;
      for (final r in tbl) {
        if (r.length > width) width = r.length;
      }
      for (final k in sp.keys) {
        if ((side == 0 ? k.$1 : k.$2) > width) throw _bad('列の番号が表の幅を超えています', TsugoErrorCodes.columnBeyondWidth);
      }
      for (final c in sp.cmps) {
        if ((side == 0 ? c.left : c.right) > width) throw _bad('列の番号が表の幅を超えています', TsugoErrorCodes.columnBeyondWidth);
      }
    }
    final lkeys = <String?>[];
    final rkeys = <String?>[];
    final lby = <String, List<int>>{};
    final rby = <String, List<int>>{};
    for (var i = 0; i < left.length; i++) {
      final k = _keyOf(left[i], sp, 0);
      lkeys.add(k);
      if (k != null) lby.putIfAbsent(k, () => []).add(i + 1);
    }
    for (var j = 0; j < right.length; j++) {
      final k = _keyOf(right[j], sp, 1);
      rkeys.add(k);
      if (k != null) rby.putIfAbsent(k, () => []).add(j + 1);
    }
    final pairs = <int, _Eval>{};
    final usedRight = <int>{};
    lby.forEach((key, ls) {
      final rs = rby[key];
      if (rs == null) return;
      final chosen = <_Eval>[];
      if (!sp.best) {
        final n = ls.length < rs.length ? ls.length : rs.length;
        for (var t = 0; t < n; t++) {
          chosen.add(_evaluate(left[ls[t] - 1], right[rs[t] - 1], sp, ls[t], rs[t]));
        }
      } else {
        final all = <_Eval>[];
        for (final l in ls) {
          for (final r in rs) {
            all.add(_evaluate(left[l - 1], right[r - 1], sp, l, r));
          }
        }
        all.sort((a, b) {
          if (a.cost != b.cost) return a.cost < b.cost ? -1 : 1;
          if (a.left != b.left) return a.left < b.left ? -1 : 1;
          return a.right.compareTo(b.right);
        });
        final ul = <int>{};
        final ur = <int>{};
        for (final ev in all) {
          if (!ul.contains(ev.left) && !ur.contains(ev.right)) {
            ul.add(ev.left);
            ur.add(ev.right);
            chosen.add(ev);
          }
        }
      }
      for (final ev in chosen) {
        pairs[ev.left] = ev;
        usedRight.add(ev.right);
      }
    });
    final out = <MatchRow>[];
    for (var i = 1; i <= left.length; i++) {
      final ev = pairs[i];
      if (lkeys[i - 1] == null) {
        out.add(MatchRow('BAD', i, 0, ''));
      } else if (ev != null) {
        out.add(MatchRow(ev.status, i, ev.right, ev.cols.join(',')));
      } else {
        out.add(MatchRow('LEFT', i, 0, ''));
      }
    }
    for (var j = 1; j <= right.length; j++) {
      if (rkeys[j - 1] == null) {
        out.add(MatchRow('BAD', 0, j, ''));
      } else if (!usedRight.contains(j)) {
        out.add(MatchRow('RIGHT', 0, j, ''));
      }
    }
    return out;
  }

  /// 結果を数えて `MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数` にする。
  ///
  /// 知らない状態があるときは [HikariKitTsugoException]。
  static String summary(List<MatchRow> result) {
    try {
      return _origSummary(result);
    } catch (lookErr) {
      lookAt(lookErr, TsugoErrorLook.matchSummary, [result]);
      rethrow;
    }
  }

  static String _origSummary(List<MatchRow> result) {
    final counts = List<int>.filled(_statuses.length, 0);
    for (final r in result) {
      final i = _statuses.indexOf(r.status);
      if (i < 0) throw _bad('状態が不正です', TsugoErrorCodes.badStatus);
      counts[i]++;
    }
    return [for (var i = 0; i < counts.length; i++) '${_statuses[i]} ${counts[i]}'].join('|');
  }
}
