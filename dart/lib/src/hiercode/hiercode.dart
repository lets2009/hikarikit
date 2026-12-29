/// 階層コード（hiercode.code.*）。コードの定義は spec（widths・sep・pad・chars）。
/// 仕様は docs/hierarchy.md・docs/hierarchy-design.md。
library;

import '../bizcore/bizcore.dart';
import '../tree/loaded.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

const List<String> _seps = ['', '-', '.', '/', '_', ':'];
const List<String> _hcKnown = ['widths', 'sep', 'pad', 'chars'];
const int _levelMax = 8;
const int _widthMax = 6;
const int _totalMax = 24;
const String _alnum = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

class _Cfg {
  late final List<int> w;
  late final String sep;
  late final int pad;
  late final bool alnum;
  late final int K;
}

_Cfg _cfg(String spec) {
  final sp = parseSpec(spec, _hcKnown, ['widths']);
  final c = _Cfg();
  final ws = sp['widths']!.split(',');
  if (!ws.every((w) => w.length == 1 && w.codeUnitAt(0) >= 0x30 && w.codeUnitAt(0) <= 0x39) || ws.length > _levelMax) {
    throw invalid('widths', 'widths の書き方が不正です', HiercodeErrorCodes.badWidths);
  }
  c.w = [for (final w in ws) int.parse(w)];
  var mn = c.w[0], mx = c.w[0], sum = 0;
  for (final x in c.w) {
    if (x < mn) mn = x;
    if (x > mx) mx = x;
    sum += x;
  }
  if (mn < 1 || mx > _widthMax || sum > _totalMax) throw invalid('widths', 'widths の範囲が不正です', HiercodeErrorCodes.badWidths);
  c.sep = sp['sep'] ?? '';
  if (!_seps.contains(c.sep)) throw invalid('sep', 'sep が不正です', HiercodeErrorCodes.badSep);
  c.pad = specInt(sp, 'pad', lo: 0, hi: 1, defaultValue: 0);
  final ch = sp['chars'] ?? 'digit';
  if (ch != 'digit' && ch != 'alnum') throw invalid('chars', 'chars は digit か alnum です', HiercodeErrorCodes.badChars);
  c.alnum = ch == 'alnum';
  c.K = c.w.length;
  return c;
}

bool _okseg(String s, int w, _Cfg c) {
  final rs = s.runes.toList();
  if (rs.length != w) return false;
  for (final ch in rs) {
    if (c.alnum) {
      if (ch > 0x7F || !_alnum.contains(String.fromCharCode(ch))) return false;
    } else if (ch < 0x30 || ch > 0x39) {
      return false;
    }
  }
  return true;
}

/// コード → 段ごとの文字列のリスト。誤りは !INVALID。
List<String> _parseCode(String code, _Cfg c) {
  if (code == '') throw invalid(null, 'コードが空です', HiercodeErrorCodes.codeEmpty);
  List<String> parts;
  if (c.sep != '') {
    parts = code.split(c.sep);
  } else {
    final cp = code.runes.toList();
    final n = cp.length;
    var tot = 0;
    final cuts = <int>[];
    for (final w in c.w) {
      tot += w;
      cuts.add(tot);
    }
    int L;
    if (c.pad == 1) {
      if (n != tot) throw invalid(null, 'コードの長さが不正です', HiercodeErrorCodes.badCodeLength);
      L = c.K;
    } else {
      if (!cuts.contains(n)) throw invalid(null, 'コードの長さが不正です', HiercodeErrorCodes.badCodeLength);
      L = cuts.indexOf(n) + 1;
    }
    parts = [];
    var pos = 0;
    for (var i = 0; i < L; i++) {
      parts.add(String.fromCharCodes(cp.sublist(pos, pos + c.w[i])));
      pos += c.w[i];
    }
  }
  if (c.pad == 1) {
    if (parts.length != c.K) throw invalid(null, '段の数が不正です', HiercodeErrorCodes.badLevelCount);
  } else if (parts.length > c.K) {
    throw invalid(null, '段の数が不正です', HiercodeErrorCodes.badLevelCount);
  }
  for (var i = 0; i < parts.length; i++) {
    if (!_okseg(parts[i], c.w[i], c)) throw invalid(null, '段の書き方が不正です', HiercodeErrorCodes.badSegment);
  }
  final zero = [for (final w in c.w) '0' * w];
  final segs = [...parts];
  if (c.pad == 1) {
    while (segs.isNotEmpty && segs.last == zero[segs.length - 1]) {
      segs.removeLast();
    }
  }
  if (segs.isEmpty) throw invalid(null, 'コードが全部 0 です', HiercodeErrorCodes.zeroSegment);
  for (var i = 0; i < segs.length; i++) {
    if (segs[i] == zero[i]) throw invalid(null, '段が 0 です', HiercodeErrorCodes.zeroSegment);
  }
  return segs;
}

String _fmtCode(List<String> segs, _Cfg c) {
  final parts = [...segs];
  if (c.pad == 1) {
    for (var i = parts.length; i < c.K; i++) {
      parts.add('0' * c.w[i]);
    }
  }
  return parts.join(c.sep);
}

int _segval(String s, _Cfg c) => c.alnum ? int.parse(s, radix: 36) : int.parse(s);

String _segstr(int v, int w, _Cfg c) {
  if (v < 1) throw invalid(null, '段の番号は 1 以上です', HiercodeErrorCodes.zeroSegment);
  String s;
  if (c.alnum) {
    final digs = <String>[];
    var x = v;
    while (x != 0) {
      digs.add(_alnum[x % 36]);
      x ~/= 36;
    }
    s = digs.reversed.join();
  } else {
    s = '$v';
  }
  if (s.length > w) throw rangeError('段の桁数に入りません', HiercodeErrorCodes.segmentOverflow);
  return s.padLeft(w, '0');
}

bool _listEq(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

int _cmpSegs(List<String> a, List<String> b) {
  final n = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < n; i++) {
    final c = a[i].compareTo(b[i]);
    if (c != 0) return c;
  }
  return a.length.compareTo(b.length);
}

/// 階層コード（hiercode.code.*）
abstract final class HierCode {
  /// コードが定義に合うか
  static bool validate(String code, String spec) {
    try {
      return _origValidate(code, spec);
    } catch (lookErr) {
      lookAt(lookErr, HiercodeErrorLook.codeValidate, [null, spec]);
      rethrow;
    }
  }

  static bool _origValidate(String code, String spec) {
    final c = _cfg(spec);
    try {
      _parseCode(code, c);
      return true;
    } on HikariKitError catch (e) {
      if (e.kind == ErrorKind.invalid && e.where == null) return false;
      rethrow;
    }
  }

  /// 段の数
  static int level(String code, String spec) {
    try {
      return _origLevel(code, spec);
    } catch (lookErr) {
      lookAt(lookErr, HiercodeErrorLook.codeLevel, [code, spec]);
      rethrow;
    }
  }

  static int _origLevel(String code, String spec) => _parseCode(code, _cfg(spec)).length;

  /// 段ごとの文字列
  static List<String> segments(String code, String spec) {
    try {
      return _origSegments(code, spec);
    } catch (lookErr) {
      lookAt(lookErr, HiercodeErrorLook.codeSegments, [code, spec]);
      rethrow;
    }
  }

  static List<String> _origSegments(String code, String spec) => _parseCode(code, _cfg(spec));

  /// 段をつなぐ
  static String join(List<String> segments, String spec) {
    try {
      return _origJoin(segments, spec);
    } catch (lookErr) {
      lookAt(lookErr, HiercodeErrorLook.codeJoin, [segments, spec]);
      rethrow;
    }
  }

  static String _origJoin(List<String> segments, String spec) {
    final c = _cfg(spec);
    final segs = needList(segments);
    if (segs.isEmpty || segs.length > c.K) throw invalid(null, '段の数が不正です', HiercodeErrorCodes.badLevelCount);
    for (var i = 0; i < segs.length; i++) {
      if (!_okseg(segs[i], c.w[i], c) || segs[i] == '0' * c.w[i]) throw invalid(null, '段の書き方が不正です', HiercodeErrorCodes.badSegment);
    }
    return _fmtCode(segs, c);
  }

  /// 親のコード。根なら null
  static String? parent(String code, String spec) {
    try {
      return _origParent(code, spec);
    } catch (lookErr) {
      lookAt(lookErr, HiercodeErrorLook.codeParent, [code, spec]);
      rethrow;
    }
  }

  static String? _origParent(String code, String spec) {
    final c = _cfg(spec);
    final segs = _parseCode(code, c);
    if (segs.length == 1) return null;
    return _fmtCode(segs.sublist(0, segs.length - 1), c);
  }

  /// 先祖（親から根へ）
  static List<String> ancestors(String code, String spec) {
    try {
      return _origAncestors(code, spec);
    } catch (lookErr) {
      lookAt(lookErr, HiercodeErrorLook.codeAncestors, [code, spec]);
      rethrow;
    }
  }

  static List<String> _origAncestors(String code, String spec) {
    final c = _cfg(spec);
    final segs = _parseCode(code, c);
    return [for (var k = segs.length - 1; k >= 1; k--) _fmtCode(segs.sublist(0, k), c)];
  }

  /// a は b の先祖か
  static bool isAncestor(String a, String b, String spec) {
    try {
      return _origIsAncestor(a, b, spec);
    } catch (lookErr) {
      lookAt(lookErr, HiercodeErrorLook.codeIsAncestor, [a, b, spec]);
      rethrow;
    }
  }

  static bool _origIsAncestor(String a, String b, String spec) {
    final c = _cfg(spec);
    final sa = _parseCode(a, c), sb = _parseCode(b, c);
    return sa.length < sb.length && _listEq(sb.sublist(0, sa.length), sa);
  }

  /// コードの並べ替え（段ごとの順。同じなら入力の順）
  static List<String> sort(List<String> codes, String spec) {
    try {
      return _origSort(codes, spec);
    } catch (lookErr) {
      lookAt(lookErr, HiercodeErrorLook.codeSort, [codes, spec]);
      rethrow;
    }
  }

  static List<String> _origSort(List<String> codes, String spec) {
    final c = _cfg(spec);
    final cs = needList(codes);
    final keyed = <(List<String>, int, String)>[
      for (var i = 0; i < cs.length; i++) (_parseCode(cs[i], c), i, cs[i])
    ];
    keyed.sort((x, y) {
      final k = _cmpSegs(x.$1, y.$1);
      return k != 0 ? k : x.$2.compareTo(y.$2);
    });
    return [for (final t in keyed) t.$3];
  }

  /// コードの一覧 → 親子の表（コード|親）
  static List<List<String>> toTable(List<String> codes, String spec) {
    try {
      return _origToTable(codes, spec);
    } catch (lookErr) {
      lookAt(lookErr, HiercodeErrorLook.codeToTable, [codes, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origToTable(List<String> codes, String spec) {
    final c = _cfg(spec);
    final cs = needList(codes);
    final out = <List<String>>[];
    for (final x in cs) {
      final segs = _parseCode(x, c);
      out.add([x, segs.length > 1 ? _fmtCode(segs.sublist(0, segs.length - 1), c) : '']);
    }
    return out;
  }

  /// 親子の表 → コードの表（id|コード）
  static List<List<String>> fromTable(List<List<String>> table, String spec) {
    try {
      return _origFromTable(table, spec);
    } catch (lookErr) {
      lookAt(lookErr, HiercodeErrorLook.codeFromTable, [table, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origFromTable(List<List<String>> table, String spec) {
    final c = _cfg(spec);
    final t = load(needRows(table));
    final out = <List<String>>[];
    final stack = <(String, int, List<String>)>[];
    for (var i = t.roots.length - 1; i >= 0; i--) {
      stack.add((t.roots[i], i + 1, <String>[]));
    }
    while (stack.isNotEmpty) {
      final (k, no, psegs) = stack.removeLast();
      final L = psegs.length + 1;
      if (L > c.K) throw rangeError('段の数が多すぎます', HiercodeErrorCodes.tooManyLevels);
      final segs = [...psegs, _segstr(no, c.w[L - 1], c)];
      out.add([k, _fmtCode(segs, c)]);
      final ch = t.kids[k]!;
      for (var i = ch.length - 1; i >= 0; i--) {
        stack.add((ch[i], i + 1, segs));
      }
    }
    return out;
  }

  /// 次の兄弟のコード（fill 1 なら空いている最小の番号）
  static String nextSibling(List<String> codes, String parent, String spec, int fill) {
    try {
      return _origNextSibling(codes, parent, spec, fill);
    } catch (lookErr) {
      lookAt(lookErr, HiercodeErrorLook.codeNextSibling, [codes, parent, spec, fill]);
      rethrow;
    }
  }

  static String _origNextSibling(List<String> codes, String parent, String spec, int fill) {
    final c = _cfg(spec);
    if (fill < 0 || fill > 1) throw invalid(null, 'fill は 0 か 1 です', ComErrorCodes.badEnum);
    final cs = [for (final x in needList(codes)) _parseCode(x, c)];
    final psegs = parent == '' ? <String>[] : _parseCode(parent, c);
    final L = psegs.length + 1;
    if (L > c.K) throw rangeError('段の数が多すぎます', HiercodeErrorCodes.tooManyLevels);
    final used = <int>{};
    for (final s in cs) {
      if (s.length == L && _listEq(s.sublist(0, L - 1), psegs)) used.add(_segval(s.last, c));
    }
    int v;
    if (fill == 0) {
      v = (used.isEmpty ? 0 : used.reduce((a, b) => a > b ? a : b)) + 1;
    } else {
      v = 1;
      while (used.contains(v)) {
        v++;
      }
    }
    return _fmtCode([...psegs, _segstr(v, c.w[L - 1], c)], c);
  }
}
