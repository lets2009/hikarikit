import '../nayose/nayose.dart';
import 'results.dart';
import 'hikarikit_doitsu_exception.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 項目の指定（列・種類・重み。block では重みの代わりに長さ）。内部用。
class DoitsuField {
  final int col;
  final String kind;
  final int weight;
  DoitsuField(this.col, this.kind, this.weight);
}

/// spec の解釈結果。内部用。
class DoitsuSpec {
  List<DoitsuField> fields = [];
  int threshold = 80;
  List<DoitsuField> block = [];
  int maxPairs = 1000000;
}

const _kinds = {'exact', 'company', 'person', 'kana', 'address', 'phone', 'postal', 'similar'};

/// 同一判定の共通部分（内部用。仕様は 説明書_同一判定モジュール.md）
class DoitsuCore {
  DoitsuCore._(); // インスタンスを作らせないための private コンストラクタ // coverage:ignore-line

  static HikariKitDoitsuException bad(String m, [String? errorCode]) => HikariKitDoitsuException(m, errorCode);

  /// 先頭が 0 でない半角数字だけ（最大 maxLen 桁）なら数値、そうでなければ null
  static int? _number(String s, int maxLen) {
    if (s.isEmpty || s.length > maxLen || s.codeUnitAt(0) == 0x30) return null;
    var v = 0;
    for (final c in s.codeUnits) {
      if (c < 0x30 || c > 0x39) return null;
      v = v * 10 + (c - 0x30);
    }
    return v;
  }

  static bool _isKindName(String s) => s.isNotEmpty && s.codeUnits.every((c) => c >= 0x61 && c <= 0x7A);

  static List<DoitsuField> _parseFields(String v, int valueMax, int valueLen, String msg, String code) {
    final out = <DoitsuField>[];
    for (final x in v.split(',')) {
      final p = x.split(':');
      if (p.length != 3) throw bad(msg, code);
      final col = _number(p[0], 9);
      final w = _number(p[2], valueLen);
      if (col == null || w == null || w > valueMax || !_isKindName(p[1]) || !_kinds.contains(p[1])) throw bad(msg, code);
      out.add(DoitsuField(col, p[1], w));
    }
    return out;
  }

  static DoitsuSpec parseSpec(String spec, List<String> allowed) {
    final seen = <String, String>{};
    for (final part in spec.split(';')) {
      final i = part.indexOf('=');
      if (i < 0) throw bad('spec は 名前=値 を ; でつなぐ', DoitsuErrorCodes.specSyntax);
      final name = part.substring(0, i);
      if (!allowed.contains(name) || seen.containsKey(name)) throw bad('spec の名前が不正です: $name', DoitsuErrorCodes.badSpecName);
      seen[name] = part.substring(i + 1);
    }
    final fv = seen['fields'];
    if (fv == null) throw bad('spec に fields がありません', DoitsuErrorCodes.missingFields);
    final sp = DoitsuSpec();
    sp.fields = _parseFields(fv, 1000, 4, 'fields は 列:種類:重み を , でつなぐ', DoitsuErrorCodes.badFields);
    if (sp.fields.length > 100) throw bad('fields が多すぎます', DoitsuErrorCodes.tooManyFields);
    final th = seen['threshold'];
    if (th != null) {
      final t = _number(th, 3);
      if (t == null || t > 100) throw bad('threshold は 1〜100', DoitsuErrorCodes.badThreshold);
      sp.threshold = t;
    }
    final bl = seen['block'];
    if (bl != null) {
      sp.block = _parseFields(bl, 20, 2, 'block は 列:種類:長さ を , でつなぐ', DoitsuErrorCodes.badBlock);
      if (sp.block.length > 10) throw bad('block が多すぎます', DoitsuErrorCodes.tooManyBlocks);
    }
    final mp = seen['max_pairs'];
    if (mp != null) {
      final m = _number(mp, 8);
      if (m == null || m > 10000000) throw bad('max_pairs は 1〜10000000', DoitsuErrorCodes.badMaxPairs);
      sp.maxPairs = m;
    }
    return sp;
  }

  static List<int> _digits(String s) {
    final out = <int>[];
    for (var c in s.runes) {
      if (c >= 0xFF10 && c <= 0xFF19) c -= 0xFEE0;
      if (c >= 0x30 && c <= 0x39) out.add(c);
    }
    return out;
  }

  /// 種類に応じた正規化（コードポイントの並び）
  static List<int> normalize(String kind, String v) {
    switch (kind) {
      case 'exact':
        return v.runes.toList();
      case 'company':
        return Nayose.normalizeCompany(v, Nayose.standard, Nayose.corpRemove).runes.toList();
      case 'person':
        return Nayose.normalizePerson(v, Nayose.standard).runes.toList();
      case 'kana':
        return Nayose.normalizeKana(v, Nayose.loose).runes.toList();
      case 'address':
        return Nayose.normalizeAddress(v, Nayose.standard).runes.toList();
      case 'similar':
        return Nayose.normalizeText(v, Nayose.standard).runes.toList();
      case 'phone':
        var d = _digits(v);
        final t = v.runes.toList();
        var k = 0;
        while (k < t.length && (t[k] == 0x20 || t[k] == 0x3000)) {
          k++;
        }
        if (k < t.length && (t[k] == 0x2B || t[k] == 0xFF0B) && d.length >= 2 && d[0] == 0x38 && d[1] == 0x31) {
          d = [0x30, ...d.sublist(2)];
        }
        return d;
      default: // postal
        final d = _digits(v);
        return d.length == 7 ? d : <int>[];
    }
  }

  static bool _eq(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _eqRange(List<int> a, int ai, List<int> b, int bi, int n) {
    for (var i = 0; i < n; i++) {
      if (a[ai + i] != b[bi + i]) return false;
    }
    return true;
  }

  static int _lev(List<int> x, List<int> y) {
    var a = x, b = y;
    if (a.length < b.length) {
      a = y;
      b = x;
    }
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0);
      cur[0] = i;
      final ca = a[i - 1];
      for (var j = 1; j <= b.length; j++) {
        final cost = ca == b[j - 1] ? 0 : 1;
        var m = prev[j] + 1;
        if (cur[j - 1] + 1 < m) m = cur[j - 1] + 1;
        if (prev[j - 1] + cost < m) m = prev[j - 1] + cost;
        cur[j] = m;
      }
      prev = cur;
    }
    return prev[b.length];
  }

  static int _similar(List<int> a, List<int> b) {
    final n = a.length > b.length ? a.length : b.length;
    return (100 * (n - _lev(a, b))) ~/ n;
  }

  static int _firstDigit(List<int> s) {
    for (var i = 0; i < s.length; i++) {
      if (s[i] >= 0x30 && s[i] <= 0x39) return i;
    }
    return -1;
  }

  static int _points(String kind, List<int> a, List<int> b) {
    switch (kind) {
      case 'exact':
        return _eq(a, b) ? 100 : 0;
      case 'phone':
        if (_eq(a, b)) return 100;
        return a.length >= 4 && b.length >= 4 && _eqRange(a, a.length - 4, b, b.length - 4, 4) ? 30 : 0;
      case 'postal':
        if (_eq(a, b)) return 100;
        return _eqRange(a, 0, b, 0, 3) ? 30 : 0; // postal は比べるとき必ず 7 桁
      case 'address':
        if (_eq(a, b)) return 100;
        final ia = _firstDigit(a), ib = _firstDigit(b);
        final pa = ia < 0 ? a : a.sublist(0, ia), ta = ia < 0 ? <int>[] : a.sublist(ia);
        final pb = ib < 0 ? b : b.sublist(0, ib), tb = ib < 0 ? <int>[] : b.sublist(ib);
        if ((ta.isEmpty && tb.isEmpty) || _eq(ta, tb)) return _similar(a, b);
        return _eq(pa, pb) ? 50 : 0;
      default:
        return _similar(a, b);
    }
  }

  /// 1 件の指定列（1 始まり。足りなければ空）
  static String cell(List<String> row, int col) => col <= row.length ? row[col - 1] : '';

  /// 項目ごとの正規化
  static List<List<int>> normRow(List<String> row, List<DoitsuField> fields) =>
      [for (final f in fields) normalize(f.kind, cell(row, f.col))];

  /// 点数と項目ごとの点（null は比べなかった項目）
  static (int, List<int?>) score(List<List<int>> na, List<List<int>> nb, List<DoitsuField> fields) {
    var total = 0;
    var wsum = 0;
    final per = <int?>[];
    for (var i = 0; i < fields.length; i++) {
      final x = na[i], y = nb[i];
      if (x.isEmpty || y.isEmpty) {
        per.add(null);
        continue;
      }
      final p = _points(fields[i].kind, x, y);
      per.add(p);
      total += p * fields[i].weight;
      wsum += fields[i].weight;
    }
    return (wsum > 0 ? total ~/ wsum : 0, per);
  }

  /// 項目ごとの点の書式
  static String fmtPer(List<DoitsuField> fields, List<int?> per) =>
      [for (var i = 0; i < fields.length; i++) '${fields[i].col}:${per[i] ?? '-'}'].join(',');
}

/// 2 件の似ている度合いの点数。
class Score {
  Score._(); // インスタンスを作らせないための private コンストラクタ // coverage:ignore-line

  /// 1 件 [a]・[b]（文字列の並び）を [spec]（`fields=列:種類:重み,…`）で比べる。
  /// spec が不正なら [HikariKitDoitsuException]。
  static PairScore pair(List<String> a, List<String> b, String spec) {
    try {
      return _origPair(a, b, spec);
    } catch (lookErr) {
      lookAt(lookErr, DoitsuErrorLook.scorePair, [null, null, spec]);
      rethrow;
    }
  }

  static PairScore _origPair(List<String> a, List<String> b, String spec) {
    final sp = DoitsuCore.parseSpec(spec, ['fields']);
    final (s, per) = DoitsuCore.score(DoitsuCore.normRow(a, sp.fields), DoitsuCore.normRow(b, sp.fields), sp.fields);
    return PairScore(s, [for (var i = 0; i < per.length; i++) (sp.fields[i].col, per[i])]);
  }
}
