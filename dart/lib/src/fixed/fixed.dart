// 固定長（説明書_固定長モジュール.md）。位置・長さは CP932 のバイトで数える（全角＝2・半角＝1）。
// 依存: encoding（CP932 の表）。エラーは bizcore の [HikariKitError]。
// 項目の定義（spec）は `名前:位置:長さ:種類` を `,` でつなぐ（種類 X 半角・M 全角・C 混在・9 数字・S 符号つき数字。名前が `_` で始まる項目は読み飛ばす）。
import 'dart:typed_data';

import '../bizcore/errors.dart';
import '../bizcore/table.dart';
import '../encoding/encoding_api.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 幅・レコードの長さの上限（バイト）
const int maxWidth = 100000;
const int maxFields = 1000;

int _w(int c, int other, int pos) {
  final w = EncodingCp932.charWidth(c);
  if (w == null) {
    if (other == 0) throw invalid('$pos', '不正な値です', FixedErrorCodes.charNotInCp932);
    return other;
  }
  return w;
}

void _otherOk(int other) {
  if (other < 0 || other > 2) throw invalid(null, 'CP932 に無い文字の扱いが不正です', ComErrorCodes.badEnum);
}

void _widthArg(int width) {
  if (width < 0) throw invalid(null, '幅が負です', FixedErrorCodes.badWidth);
  if (width > maxWidth) throw rangeError('幅が大きすぎます', FixedErrorCodes.widthTooLarge);
}

int _byteLength(List<int> s, int other) {
  var t = 0;
  for (var i = 0; i < s.length; i++) {
    t += _w(s[i], other, i);
  }
  return t;
}

List<int> _truncate(List<int> s, int width, int other) {
  var tot = 0;
  for (var i = 0; i < s.length; i++) {
    final w = _w(s[i], other, i);
    if (tot + w > width) return s.sublist(0, i);
    tot += w;
  }
  return s;
}

/// 文字列の幅（CP932 のバイト数）。other は CP932 に無い文字の扱い: 0 エラー（!INVALID@位置）・1 1 バイトと数える・2 2 バイトと数える。
abstract final class FixedWidth {
  /// CP932 に直したときのバイト数。
  static int byteLength(String s, int other) {
    try {
      return _origByteLength(s, other);
    } catch (lookErr) {
      lookAt(lookErr, FixedErrorLook.widthByteLength, [s, other]);
      rethrow;
    }
  }

  static int _origByteLength(String s, int other) {
    _otherOk(other);
    return _byteLength(cps(s), other);
  }

  /// [width] バイトに収まるか。width が負は !INVALID・100000 超は !RANGE。
  static bool fits(String s, int width, int other) {
    try {
      return _origFits(s, width, other);
    } catch (lookErr) {
      lookAt(lookErr, FixedErrorLook.widthFits, [s, width, other]);
      rethrow;
    }
  }

  static bool _origFits(String s, int width, int other) {
    _otherOk(other);
    _widthArg(width);
    return _byteLength(cps(s), other) <= width;
  }

  /// [width] バイトに収まる先頭の部分（全角を半分に切らない）。
  static String truncate(String s, int width, int other) {
    try {
      return _origTruncate(s, width, other);
    } catch (lookErr) {
      lookAt(lookErr, FixedErrorLook.widthTruncate, [s, width, other]);
      rethrow;
    }
  }

  static String _origTruncate(String s, int width, int other) {
    _otherOk(other);
    _widthArg(width);
    return fromCps(_truncate(cps(s), width, other));
  }
}

int _fillWidth(List<int> fill) {
  if (fill.length != 1) throw invalid(null, '埋め文字は 1 文字です', FixedErrorCodes.badFillLength);
  final w = EncodingCp932.charWidth(fill[0]);
  if (w == null) throw invalid(null, '埋め文字が CP932 に無い文字です', FixedErrorCodes.fillNotInCp932);
  return w;
}

String _pad(String text, int width, String fillText, int overflow, int other, bool left) {
  _otherOk(other);
  _widthArg(width);
  if (overflow != 0 && overflow != 1) throw invalid(null, 'あふれたときの扱いが不正です', ComErrorCodes.badEnum);
  final fill = cps(fillText);
  final fw = _fillWidth(fill);
  var s = cps(text);
  var n = _byteLength(s, other);
  if (n > width) {
    if (overflow == 0) throw rangeError('幅を超えています', FixedErrorCodes.valueTooLong);
    s = _truncate(s, width, other);
    n = _byteLength(s, other);
  }
  final rem = width - n;
  final pad = <int>[];
  for (var i = 0; i < rem ~/ fw; i++) {
    pad.add(fill[0]);
  }
  if (rem % fw != 0) pad.add(0x20); // 全角の埋め文字で 1 バイト余るときは半角空白 1 つ
  return fromCps(left ? [...pad, ...s] : [...s, ...pad]);
}

/// 埋め。overflow は幅を超えたときの扱い: 0 !RANGE・1 切り詰める。
abstract final class FixedPad {
  /// 左に寄せて右を [fill] で埋める（幅は CP932 のバイト）。
  static String ljust(String s, int width, String fill, int overflow, int other) {
    try {
      return _origLjust(s, width, fill, overflow, other);
    } catch (lookErr) {
      lookAt(lookErr, FixedErrorLook.padLjust, [null, width, fill, overflow, other]);
      rethrow;
    }
  }

  static String _origLjust(String s, int width, String fill, int overflow, int other) =>
      _pad(s, width, fill, overflow, other, false);

  /// 右に寄せて左を [fill] で埋める。
  static String rjust(String s, int width, String fill, int overflow, int other) {
    try {
      return _origRjust(s, width, fill, overflow, other);
    } catch (lookErr) {
      lookAt(lookErr, FixedErrorLook.padRjust, [s, width, fill, overflow, other]);
      rethrow;
    }
  }

  static String _origRjust(String s, int width, String fill, int overflow, int other) =>
      _pad(s, width, fill, overflow, other, true);

  /// 数を [width] 桁に 0 埋め。sign 0 負の数は !INVALID・1 先頭に - を付ける（- も 1 桁に数える）。width が 1 未満は !INVALID。
  static String zeroPad(int n, int width, int sign) {
    try {
      return _origZeroPad(n, width, sign);
    } catch (lookErr) {
      lookAt(lookErr, FixedErrorLook.padZeroPad, [n, width, sign]);
      rethrow;
    }
  }

  static String _origZeroPad(int n, int width, int sign) {
    _widthArg(width);
    if (sign != 0 && sign != 1) throw invalid(null, '符号の扱いが不正です', ComErrorCodes.badEnum);
    if (width < 1) throw invalid(null, '幅は 1 以上です', FixedErrorCodes.badWidth);
    if (n < 0) {
      if (sign == 0) throw invalid(null, '負の数です', FixedErrorCodes.negativeNotAllowed);
      final d = (-n).toString();
      if (d.length + 1 > width) throw rangeError('桁があふれます', FixedErrorCodes.digitsOverflow);
      return '-${'0' * (width - 1 - d.length)}$d';
    }
    final d = n.toString();
    if (d.length > width) throw rangeError('桁があふれます', FixedErrorCodes.digitsOverflow);
    return '${'0' * (width - d.length)}$d';
  }
}

// ---------------------------------------------------------------- 項目の定義
const List<String> _kinds = ['X', 'M', 'C', '9', 'S'];

class _Field {
  final String name;
  final int pos, len;
  final String kind;
  _Field(this.name, this.pos, this.len, this.kind);
}

bool _al(int c) => (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A);

bool _isName(List<int> n) =>
    n.isNotEmpty && (_al(n[0]) || n[0] == 0x5F) && n.every((c) => _al(c) || (c >= 0x30 && c <= 0x39) || c == 0x5F);

bool _allDigits(String x) => x.isNotEmpty && x.codeUnits.every((c) => c >= 0x30 && c <= 0x39);

/// → [(名前, 位置(1 始まり), 長さ, 種類)]。誤りは !INVALID@何番目（1 始まり）、大きすぎるのは !RANGE。
List<_Field> _parseSpec(String spec) {
  if (spec == '') throw invalid('1', '不正な値です', FixedErrorCodes.specEmpty);
  final items = spec.split(',');
  if (items.length > maxFields) throw rangeError('項目が多すぎます', FixedErrorCodes.tooManyFields);
  final out = <_Field>[];
  final names = <String>{};
  for (var n = 1; n <= items.length; n++) {
    final p = items[n - 1].split(':');
    if (p.length != 4 || !_isName(cps(p[0])) || !_kinds.contains(p[3])) throw invalid('$n', '不正な値です', FixedErrorCodes.badFieldDefinition);
    for (final x in [p[1], p[2]]) {
      if (!_allDigits(x) || x.length > 9) throw invalid('$n', '不正な値です', FixedErrorCodes.badFieldDefinition);
    }
    final pos = int.parse(p[1]), ln = int.parse(p[2]);
    if (pos < 1 || ln < 1) throw invalid('$n', '不正な値です', FixedErrorCodes.badFieldDefinition);
    if (pos + ln - 1 > maxWidth) throw rangeError('レコードが長すぎます', FixedErrorCodes.recordTooLong);
    if (p[3] == 'M' && ln % 2 != 0) throw invalid('$n', '不正な値です', FixedErrorCodes.badFieldDefinition);
    if (p[0].codeUnitAt(0) != 0x5F) {
      if (names.contains(p[0])) throw invalid('$n', '不正な値です', FixedErrorCodes.badFieldDefinition);
      names.add(p[0]);
    }
    out.add(_Field(p[0], pos, ln, p[3]));
  }
  final spans = <(int, int, int)>[
    for (var i = 0; i < out.length; i++) (out[i].pos, out[i].pos + out[i].len - 1, i + 1)
  ]..sort((a, b) {
      if (a.$1 != b.$1) return a.$1.compareTo(b.$1);
      if (a.$2 != b.$2) return a.$2.compareTo(b.$2);
      return a.$3.compareTo(b.$3);
    });
  for (var i = 0; i + 1 < spans.length; i++) {
    final a = spans[i], b = spans[i + 1];
    if (b.$1 <= a.$2) throw invalid('${a.$3 > b.$3 ? a.$3 : b.$3}', '不正な値です', FixedErrorCodes.badFieldDefinition);
  }
  return out;
}

int _reclen(List<_Field> fields) => fields.map((f) => f.pos + f.len - 1).reduce((a, b) => a > b ? a : b);

List<int> _rstrip(List<int> s, int ch) {
  var e = s.length;
  while (e > 0 && s[e - 1] == ch) {
    e--;
  }
  return s.sublist(0, e);
}

/// バイト列 → 値。形が合わなければ !PARSE。
String _decodeField(List<int> raw, String kind) {
  final chars = <(int, int)>[];
  var i = 0;
  while (i < raw.length) {
    final (c, n) = EncodingCp932.decodeAt(raw, i);
    if (c == null) throw parseError('CP932 として読めません', null, FixedErrorCodes.badCp932Bytes);
    chars.add((c, n));
    i += n;
  }
  if (kind == 'X') {
    if (chars.any((e) => e.$2 != 1)) throw parseError('半角の項目に全角があります', null, FixedErrorCodes.fieldKindMismatch);
    return fromCps(_rstrip([for (final e in chars) e.$1], 0x20));
  }
  if (kind == 'M') {
    if (chars.any((e) => e.$2 != 2)) throw parseError('全角の項目に半角があります', null, FixedErrorCodes.fieldKindMismatch);
    return fromCps(_rstrip([for (final e in chars) e.$1], 0x3000));
  }
  if (kind == 'C') return fromCps(_rstrip([for (final e in chars) e.$1], 0x20));
  if (!raw.every((b) => b < 0x80)) throw parseError('数字の項目に半角英数以外があります', null, FixedErrorCodes.notANumber);
  var t = String.fromCharCodes(raw);
  if (t.replaceAll(' ', '') == '' || _rstrip(_lstrip(t.codeUnits, 0x20), 0x20).isEmpty) return '';
  // 9 は右詰め・左ゼロ埋め、S は先頭に符号（負だけ）。前後の空白は許さない（空白だけの項目は空）
  var neg = false;
  if (kind == 'S' && (t[0] == '-' || t[0] == '+')) {
    neg = t[0] == '-';
    t = t.substring(1);
  }
  if (t == '' || !_allDigits(t)) throw parseError('数字の項目が数字ではありません', null, FixedErrorCodes.notANumber);
  t = t.replaceFirst(RegExp(r'^0+'), '');
  if (t == '') t = '0';
  return neg && t != '0' ? '-$t' : t;
}

List<int> _lstrip(List<int> s, int ch) {
  var a = 0;
  while (a < s.length && s[a] == ch) {
    a++;
  }
  return s.sublist(a);
}

List<List<String>> _splitBytes(List<int> data, String spec) {
  final fields = _parseSpec(spec);
  if (data.length != _reclen(fields)) throw parseError('レコードの長さが定義と違います', null, FixedErrorCodes.recordLengthMismatch);
  final out = <List<String>>[];
  for (final f in fields) {
    if (f.name.codeUnitAt(0) == 0x5F) continue;
    out.add([f.name, _decodeField(data.sublist(f.pos - 1, f.pos - 1 + f.len), f.kind)]);
  }
  return out;
}

List<int> _lineBytes(List<int> line) {
  final out = <int>[];
  for (var i = 0; i < line.length; i++) {
    final b = EncodingCp932.encodeChar(line[i]);
    if (b == null) throw invalid('$i', '不正な値です', FixedErrorCodes.charNotInCp932);
    out.addAll(b);
  }
  return out;
}

/// 値 → ちょうど ln バイト。
List<int> _encodeField(String name, String valueText, int ln, String kind) {
  final value = cps(valueText);
  List<int> b;
  try {
    b = _lineBytes(value);
  } on HikariKitError catch (e) {
    throw invalid(name, '不正な値です', e.errorCode);
  }
  List<int> pad;
  if (kind == 'X') {
    if (b.any((x) => x >= 0x80 && !(x >= 0xA1 && x <= 0xDF)) || b.length != value.length) throw invalid(name, '不正な値です', FixedErrorCodes.valueKindMismatch);
    pad = const [0x20];
  } else if (kind == 'M') {
    if (b.length != 2 * value.length) throw invalid(name, '不正な値です', FixedErrorCodes.valueKindMismatch);
    pad = EncodingCp932.encodeChar(0x3000)!;
  } else if (kind == 'C') {
    pad = const [0x20];
  } else {
    if (value.isEmpty) {
      b = List.filled(ln, 0x20);
    } else {
      var t = valueText;
      var neg = false;
      if (kind == 'S' && t.startsWith('-')) {
        neg = true;
        t = t.substring(1);
      }
      if (t == '' || !_allDigits(t)) throw invalid(name, '不正な値です', FixedErrorCodes.valueNotANumber);
      t = t.replaceFirst(RegExp(r'^0+'), '');
      if (t == '') t = '0';
      if (t == '0') neg = false;
      final digits = (neg ? '-' : '') + t;
      if (digits.length > ln) throw rangeError('桁があふれます', FixedErrorCodes.digitsOverflow);
      b = (neg ? '-${'0' * (ln - digits.length)}$t' : '${'0' * (ln - digits.length)}$t').codeUnits;
    }
    return b;
  }
  if (b.length > ln) throw rangeError('項目の長さを超えています', FixedErrorCodes.valueTooLong);
  final out = [...b];
  for (var i = 0; i < (ln - b.length) ~/ pad.length; i++) {
    out.addAll(pad);
  }
  return out;
}

List<int> _joinBytes(String spec, List<List<String>> table) {
  needColumns(table, 2); // 行の列の数が決まった形（名前|値）と違う（!PROTOCOL）。引数の形なので spec の検査より先
  final fields = _parseSpec(spec);
  final vals = <String, String>{};
  for (final row in table) {
    if (vals.containsKey(row[0])) throw invalid(row[0], '不正な値です', FixedErrorCodes.fieldNameMismatch);
    vals[row[0]] = row[1];
  }
  final names = {for (final f in fields) if (f.name.codeUnitAt(0) != 0x5F) f.name};
  for (final k in vals.keys) {
    if (!names.contains(k)) throw invalid(k, '不正な値です', FixedErrorCodes.fieldNameMismatch);
  }
  final buf = List<int>.filled(_reclen(fields), 0x20);
  for (final f in fields) {
    if (f.name.codeUnitAt(0) == 0x5F) continue;
    if (!vals.containsKey(f.name)) throw invalid(f.name, '不正な値です', FixedErrorCodes.fieldNameMismatch);
    final e = _encodeField(f.name, vals[f.name]!, f.len, f.kind);
    buf.setRange(f.pos - 1, f.pos - 1 + f.len, e);
  }
  return buf;
}

/// 固定長のレコード。spec は `名前:位置:長さ:種類` を `,` でつなぐ。
abstract final class FixedRecord {
  /// レコードの長さ（バイト）。
  static int recordLength(String spec) {
    try {
      return _origRecordLength(spec);
    } catch (lookErr) {
      lookAt(lookErr, FixedErrorLook.recordRecordLength, [spec]);
      rethrow;
    }
  }

  static int _origRecordLength(String spec) => _reclen(_parseSpec(spec));

  /// 1 行（文字列）を項目に切る → [[名前, 値], …]（名前が `_` で始まる項目は含めない）。
  /// CP932 に無い文字は !INVALID@位置・長さの違いは !PARSE。
  static List<List<String>> split(String line, String spec) {
    try {
      return _origSplit(line, spec);
    } catch (lookErr) {
      lookAt(lookErr, FixedErrorLook.recordSplit, [line, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origSplit(String line, String spec) {
    _parseSpec(spec);
    return _splitBytes(_lineBytes(cps(line)), spec);
  }

  /// 1 レコード（CP932 のバイト列）を項目に切る。
  static List<List<String>> splitHex(List<int> data, String spec) {
    try {
      return _origSplitHex(data, spec);
    } catch (lookErr) {
      lookAt(lookErr, FixedErrorLook.recordSplitHex, [lookBytes(data), spec]);
      rethrow;
    }
  }

  static List<List<String>> _origSplitHex(List<int> data, String spec) => _splitBytes(data, spec);

  /// 項目の表（[[名前, 値], …]）からレコードのバイト列を作る。足りない項目・知らない名前・重複は !INVALID@名前。
  static Uint8List joinHex(String spec, List<List<String>> table) {
    try {
      return _origJoinHex(spec, table);
    } catch (lookErr) {
      lookAt(lookErr, FixedErrorLook.recordJoinHex, [spec, table]);
      rethrow;
    }
  }

  static Uint8List _origJoinHex(String spec, List<List<String>> table) => Uint8List.fromList(_joinBytes(spec, table));

  /// 項目の表からレコードの文字列を作る（CP932 で読み戻した文字列）。
  static String join(String spec, List<List<String>> table) {
    try {
      return _origJoin(spec, table);
    } catch (lookErr) {
      lookAt(lookErr, FixedErrorLook.recordJoin, [spec, table]);
      rethrow;
    }
  }

  static String _origJoin(String spec, List<List<String>> table) {
    final b = _joinBytes(spec, table);
    final out = StringBuffer();
    var i = 0;
    while (i < b.length) {
      final (c, n) = EncodingCp932.decodeAt(b, i);
      out.writeCharCode(c!);
      i += n;
    }
    return out.toString();
  }
}
