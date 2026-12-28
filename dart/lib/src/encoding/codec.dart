// 1 バイト・2 バイト＋シフトの表で変換する部品（EBCDIC と利用者の変換表で共通）。浮動小数点・言語の変換機能は使わない（内部用）。
import '../bizcore/errors.dart';
import 'tables.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';

const int _subchar = 0x3F; // 「代わりの文字」（?）
const int _ffFd = 0xFFFD;

/// 利用者の変換表の項目数の上限
const int maxTable = 100000;

typedef CodecEntry = (int, List<int>, int);

String _key(List<int> cps) => String.fromCharCodes(cps);

/// 表で変換する。
///
/// sentries は [(バイト, 文字の並び(コードポイント), 印)]、dentries は [(2 バイトのコード, 文字の並び, 印)]。
/// 印は 0 往復・1 Unicode→バイトだけ・3 バイト→Unicode だけ。so・si は null（シフトなし）か 1 バイト。
class Codec {
  final int? so, si;
  final bool stateful;
  final Map<int, List<int>> sdec = {}, ddec = {};
  final Map<String, (int, int)> senc = {}, denc = {};
  late final int maxseq;
  late final Set<int> leads;

  Codec(List<CodecEntry> sentries, List<CodecEntry> dentries, this.so, this.si) : stateful = so != null {
    for (final (b, cps, flag) in sentries) {
      if (flag == 0 || flag == 3) sdec.putIfAbsent(b, () => cps);
      if (flag == 0 || flag == 1) _put(senc, cps, b, flag);
    }
    for (final (code, cps, flag) in dentries) {
      if (flag == 0 || flag == 3) ddec.putIfAbsent(code, () => cps);
      if (flag == 0 || flag == 1) _put(denc, cps, code, flag);
    }
    var m = 1;
    for (final k in [...senc.keys, ...denc.keys]) {
      final n = k.runes.length;
      if (n > m) m = n;
    }
    maxseq = m;
    leads = {for (final c in ddec.keys) c >> 8};
  }

  static void _put(Map<String, (int, int)> enc, List<int> cps, int code, int flag) {
    final k = _key(cps);
    final old = enc[k];
    if (old == null || (flag == 0 && old.$2 != 0) || (flag == old.$2 && code < old.$1)) {
      enc[k] = (code, flag);
    }
  }

  (String, int)? _encodeOne(String key) {
    final v = senc[key];
    if (v != null) return ('S', v.$1);
    final w = denc[key];
    if (w != null) return ('D', w.$1);
    return null;
  }

  /// s[i:] の先頭から変換できる最長の並び → (長さ, 種類, コード)。無ければ null。
  (int, String, int)? find(List<int> s, int i) {
    for (final length in (maxseq >= 2 ? const [2, 1] : const [1])) {
      if (i + length <= s.length) {
        final r = _encodeOne(_key(s.sublist(i, i + length)));
        if (r != null) return (length, r.$1, r.$2);
      }
    }
    return null;
  }

  /// onError 0 エラー・1 代わりの文字（1 バイトの 3F）・2 読み飛ばす。
  List<int> encode(List<int> s, int onError) {
    final out = <int>[];
    var shifted = false;
    var i = 0;
    while (i < s.length) {
      final r = find(s, i);
      if (r == null) {
        if (onError == 0) throw invalid('$i', '不正な値です', EncodingErrorCodes.charNotConvertible);
        if (onError == 1) {
          if (shifted) {
            out.add(si!);
            shifted = false;
          }
          out.add(_subchar);
        }
        i += 1;
        continue;
      }
      final (length, kind, code) = r;
      if (kind == 'S') {
        if (shifted) {
          out.add(si!);
          shifted = false;
        }
        out.add(code);
      } else {
        if (stateful && !shifted) {
          out.add(so!);
          shifted = true;
        }
        out.add(code >> 8);
        out.add(code & 0xFF);
      }
      i += length;
    }
    if (shifted) out.add(si!);
    return out;
  }

  /// onError 0 エラー・1 U+FFFD・2 読み飛ばす。
  String decode(List<int> d, int onError) {
    final out = StringBuffer();
    var shifted = false;
    var i = 0;
    final n = d.length;

    int bad(int pos, int length) {
      if (onError == 0) throw invalid('$pos', '不正な値です', EncodingErrorCodes.badBytes);
      if (onError == 1) out.writeCharCode(_ffFd);
      return length;
    }

    while (i < n) {
      final b = d[i];
      if (stateful) {
        if (!shifted && b == so) {
          shifted = true;
          i += 1;
          continue;
        }
        if (b == si) {
          shifted = false;
          i += 1;
          continue;
        }
      }
      if (shifted || (!stateful && leads.contains(b) && !sdec.containsKey(b))) {
        if (i + 1 >= n) {
          i += bad(i, 1);
          continue;
        }
        final cps = ddec[(b << 8) | d[i + 1]];
        if (cps == null) {
          i += bad(i, 2);
        } else {
          out.writeAll(cps.map(String.fromCharCode));
          i += 2;
        }
        continue;
      }
      final cps = sdec[b];
      if (cps == null) {
        i += bad(i, 1);
      } else {
        out.writeAll(cps.map(String.fromCharCode));
        i += 1;
      }
    }
    if (shifted && onError == 0) throw invalid('$n', '不正な値です', EncodingErrorCodes.badBytes);
    return out.toString();
  }
}

// ---------------------------------------------------------------- EBCDIC の表（tables.dart の ebcdicText）
List<int> _parseCps(String tok) => [for (final x in tok.split('+')) int.parse(x, radix: 16)];

typedef _Built = (
  Map<int, List<CodecEntry>>,
  Map<int, Map<int, List<(List<int>, int)>>>,
  Map<int, Map<String, String>>,
);

_Built _buildEbcdic() {
  // 1390 の行は 930 との差。同じコードの行は 930 の行を置き換える
  final sb = <int, List<CodecEntry>>{};
  final db = <int, Map<int, List<(List<int>, int)>>>{};
  final cc = <int, Map<String, String>>{};
  String? curKind;
  int curNum = 0;
  var deltaSeen = <int>{};
  for (final line in ebcdicText.split('\n')) {
    if (line.isEmpty || line.startsWith('#')) continue;
    if (line.startsWith('[')) {
      final close = line.indexOf(']');
      final head = line.substring(1, close).split(RegExp(r'\s+'));
      final kind = head[0], num = int.parse(head[1]);
      final rest = line.substring(close + 1).trim().split(RegExp(r'\s+')).where((x) => x.isNotEmpty);
      curKind = kind;
      curNum = num;
      if (kind == 'sbcs') {
        sb[num] = [];
      } else if (kind == 'dbcs') {
        if (num == 930) {
          db[930] = {};
        } else {
          db[1390] = {for (final e in db[930]!.entries) e.key: List.of(e.value)};
          deltaSeen = <int>{};
        }
      } else {
        cc[num] = {
          for (final x in rest) x.split('=')[0]: x.split('=')[1],
        };
      }
      continue;
    }
    if (curKind == 'sbcs') {
      final p = line.split(' ');
      sb[curNum]!.add((int.parse(p[0], radix: 16), _parseCps(p[1]), int.parse(p[2])));
      continue;
    }
    final m = db[curNum]!;
    if (line.startsWith('-')) {
      m.remove(int.parse(line.substring(1), radix: 16));
      continue;
    }
    final p = line.split(' ');
    final code = int.parse(p[0], radix: 16), cps = _parseCps(p[1]), n = int.parse(p[2]), f = int.parse(p[3]);
    for (var k = 0; k < n; k++) {
      final c = code + k;
      if (curNum == 1390 && !deltaSeen.contains(c)) {
        deltaSeen.add(c);
        m[c] = [];
      }
      m.putIfAbsent(c, () => []).add(([for (final x in cps) x + k], f));
    }
  }
  return (sb, db, cc);
}

/// 使える CCSID
const List<int> ccsids = [37, 290, 930, 939, 1390, 1399];
_Built? _eb;
final Map<int, Codec> _codecs = {};

/// CCSID の表（37・290・930・939・1390・1399 以外は !INVALID）。最初に使うときに表を読む。
Codec ebcdicCodec(int ccsid) {
  if (!ccsids.contains(ccsid)) throw invalid(null, 'CCSID が不正です', ComErrorCodes.badEnum);
  var c = _codecs[ccsid];
  if (c == null) {
    _eb ??= _buildEbcdic();
    final (sb, db, cc) = _eb!;
    final spec = cc[ccsid]!;
    final dn = spec['dbcs']!;
    final dent = <CodecEntry>[];
    if (dn != '-') {
      for (final e in db[int.parse(dn)]!.entries) {
        for (final (cps, f) in e.value) {
          dent.add((e.key, cps, f));
        }
      }
    }
    c = Codec(sb[int.parse(spec['sbcs']!)]!, dent, dn != '-' ? 0x0E : null, dn != '-' ? 0x0F : null);
    _codecs[ccsid] = c;
  }
  return c;
}

// ---------------------------------------------------------------- 利用者の表
int? _hex(String tok, int n) {
  if (tok.length != n) return null;
  for (var i = 0; i < tok.length; i++) {
    final c = tok.codeUnitAt(i);
    if (!((c >= 0x30 && c <= 0x39) || (c >= 0x61 && c <= 0x66) || (c >= 0x41 && c <= 0x46))) return null;
  }
  return int.parse(tok, radix: 16);
}

final Map<String, Codec> _customCache = {};

/// 利用者の変換表を Codec にする（同じ表の読み直しを省く記憶つき）。
Codec parseCustom(String table) {
  var c = _customCache[table];
  if (c == null) {
    c = _parseCustom(table);
    if (_customCache.length > 16) _customCache.clear();
    _customCache[table] = c;
  }
  return c;
}

/// 書き方: `so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1`。
/// s: は 1 バイト・d: は 2 バイト。`|1` は Unicode→バイトだけ、`|3` はバイト→Unicode だけ（省略は往復）。
/// 誤りは !INVALID@table:何番目（1 始まり）。
Codec _parseCustom(String table) {
  final items = table != '' ? table.split(';') : <String>[];
  if (items.length > maxTable) throw rangeError('変換表の項目が多すぎます', EncodingErrorCodes.tableTooLarge);
  int? so, si;
  final sent = <CodecEntry>[], dent = <CodecEntry>[];
  final seenS = <int>{}, seenD = <int>{};
  for (var n = 1; n <= items.length; n++) {
    final item = items[n - 1];
    final where = 'table:$n';
    if (item.startsWith('so=') || item.startsWith('si=')) {
      final v = _hex(item.substring(3), 2);
      if (v == null) throw invalid(where, '不正な値です', EncodingErrorCodes.badConversionTable);
      if (item.substring(0, 2) == 'so') {
        if (so != null) throw invalid(where, '不正な値です', EncodingErrorCodes.badConversionTable);
        so = v;
      } else {
        if (si != null) throw invalid(where, '不正な値です', EncodingErrorCodes.badConversionTable);
        si = v;
      }
      continue;
    }
    final ir = item.runes.toList();
    if (ir.length < 3 || ir[1] != 0x3A || (ir[0] != 0x73 && ir[0] != 0x64) || !item.contains('=')) throw invalid(where, '不正な値です', EncodingErrorCodes.badConversionTable);
    final kind = String.fromCharCode(ir[0]);
    final rest = String.fromCharCodes(ir.sublist(2));
    final eq = rest.indexOf('=');
    final left = rest.substring(0, eq);
    var right = rest.substring(eq + 1);
    var flag = 0;
    final bar = right.indexOf('|');
    if (bar >= 0) {
      final fl = right.substring(bar + 1);
      right = right.substring(0, bar);
      if (fl != '0' && fl != '1' && fl != '3') throw invalid(where, '不正な値です', EncodingErrorCodes.badConversionTable);
      flag = int.parse(fl);
    }
    final code = _hex(left, kind == 's' ? 2 : 4);
    if (code == null || !right.startsWith('U+')) throw invalid(where, '不正な値です', EncodingErrorCodes.badConversionTable);
    final cps = <int>[];
    for (final h in right.substring(2).split('+')) {
      final v = (h.length >= 4 && h.length <= 6) ? _hex(h, h.length) : null;
      if (v == null || v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF)) throw invalid(where, '不正な値です', EncodingErrorCodes.badConversionTable);
      cps.add(v);
    }
    if (cps.length > 2) throw invalid(where, '不正な値です', EncodingErrorCodes.badConversionTable);
    final seen = kind == 's' ? seenS : seenD;
    if (flag == 0 || flag == 3) {
      if (seen.contains(code)) throw invalid(where, '不正な値です', EncodingErrorCodes.badConversionTable);
      seen.add(code);
    }
    (kind == 's' ? sent : dent).add((code, cps, flag));
  }
  if ((so == null) != (si == null) || (so != null && so == si)) throw invalid('table:so', '不正な値です', EncodingErrorCodes.badConversionTable);
  final sbytes = {for (final e in sent) e.$1};
  if (so != null && (sbytes.contains(so) || sbytes.contains(si))) throw invalid('table:so', '不正な値です', EncodingErrorCodes.badConversionTable);
  if (so == null) {
    final leads = {for (final e in dent) e.$1 >> 8};
    if (leads.any(sbytes.contains)) throw invalid('table:lead', '不正な値です', EncodingErrorCodes.badConversionTable);
  }
  return Codec(sent, dent, so, si);
}
