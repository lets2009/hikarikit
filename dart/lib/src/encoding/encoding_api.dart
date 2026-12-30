// 文字コードの変換（説明書_文字コードモジュール.md）。UTF-8・UTF-16・BOM・CP932・EBCDIC（日本語）・利用者の表・外字の置き換え表。
//
// 位置: 文字列の位置は「文字（コードポイント）の 0 始まり」、バイト列の位置は「バイトの 0 始まり」。
// エラーは bizcore の [HikariKitError]（kind と where）。変換できない所の位置は where（`!INVALID@位置`）。
// バイト列は `List<int>`（0〜255）で受け、`Uint8List` で返す。
import 'dart:typed_data';

import '../bizcore/errors.dart';
import '../bizcore/table.dart';
import 'codec.dart';
import 'cp932.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 置き換え表の項目数の上限
const int maxMap = 10000;

int? _parseU(String tok) {
  if (!tok.startsWith('U+')) return null;
  final h = tok.substring(2);
  if (h.length < 4 || h.length > 6) return null;
  for (var i = 0; i < h.length; i++) {
    final c = h.codeUnitAt(i);
    if (!((c >= 0x30 && c <= 0x39) || (c >= 0x61 && c <= 0x66) || (c >= 0x41 && c <= 0x46))) return null;
  }
  final v = int.parse(h, radix: 16);
  if (v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF)) return null;
  return v;
}

/// 置き換え表 → {元の 1 文字: 置き換えの文字}。誤りは !INVALID@map:何番目（1 始まり）。
Map<int, List<int>> _parseMap(String m) {
  final out = <int, List<int>>{};
  if (m == '') return out;
  final items = m.split(';');
  if (items.length > maxMap) throw rangeError('置き換え表の項目が多すぎます', EncodingErrorCodes.tableTooLarge);
  for (var n = 1; n <= items.length; n++) {
    final item = items[n - 1];
    final where = 'map:$n';
    final eq = item.indexOf('=');
    if (eq < 0) throw invalid(where, '不正な値です', EncodingErrorCodes.badReplaceTable);
    final left = item.substring(0, eq), right = item.substring(eq + 1);
    final src = _parseU(left);
    if (src == null) throw invalid(where, '不正な値です', EncodingErrorCodes.badReplaceTable);
    final dst = <int>[];
    if (right != '') {
      for (final tok in right.split(',')) {
        final v = _parseU(tok);
        if (v == null) throw invalid(where, '不正な値です', EncodingErrorCodes.badReplaceTable);
        dst.add(v);
      }
    }
    if (dst.length > 8 || out.containsKey(src)) throw invalid(where, '不正な値です', EncodingErrorCodes.badReplaceTable);
    out[src] = dst;
  }
  return out;
}

Uint8List _u8(List<int> l) => l is Uint8List ? l : Uint8List.fromList(l);

/// 外字の置き換え表の適用。
abstract final class EncodingConvert {
  /// 置き換え表（`U+301C=U+FF5E` を `;` でつなぐ。右が空なら削除）を 1 回だけ適用する。誤りは !INVALID@map:何番目。
  static String applyReplaceTable(String s, String replaceMap) {
    try {
      return _origApplyReplaceTable(s, replaceMap);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.convertApplyReplaceTable, [null, replaceMap]);
      rethrow;
    }
  }

  static String _origApplyReplaceTable(String s, String replaceMap) {
    final mp = _parseMap(replaceMap);
    final out = StringBuffer();
    for (final c in s.runes) {
      final r = mp[c];
      if (r == null) {
        out.writeCharCode(c);
      } else {
        for (final x in r) {
          out.writeCharCode(x);
        }
      }
    }
    return out.toString();
  }
}

// ================================================================ UTF-8
/// 厳密な UTF-8（最短形のみ・サロゲート・U+10FFFF 超は不可）。誤りは !INVALID@不正な並びの先頭のバイト位置。
String _utf8Decode(List<int> d) {
  final out = StringBuffer();
  var i = 0;
  final n = d.length;
  while (i < n) {
    final b = d[i];
    if (b < 0x80) {
      out.writeCharCode(b);
      i += 1;
      continue;
    }
    int need, lo, hi;
    if (b >= 0xC2 && b <= 0xDF) {
      need = 1;
      lo = 0x80;
      hi = 0xBF;
    } else if (b == 0xE0) {
      need = 2;
      lo = 0xA0;
      hi = 0xBF;
    } else if ((b >= 0xE1 && b <= 0xEC) || b == 0xEE || b == 0xEF) {
      need = 2;
      lo = 0x80;
      hi = 0xBF;
    } else if (b == 0xED) {
      need = 2;
      lo = 0x80;
      hi = 0x9F;
    } else if (b == 0xF0) {
      need = 3;
      lo = 0x90;
      hi = 0xBF;
    } else if (b >= 0xF1 && b <= 0xF3) {
      need = 3;
      lo = 0x80;
      hi = 0xBF;
    } else if (b == 0xF4) {
      need = 3;
      lo = 0x80;
      hi = 0x8F;
    } else {
      throw invalid('$i', '不正な値です', EncodingErrorCodes.badUtf8);
    }
    if (i + need >= n) throw invalid('$i', '不正な値です', EncodingErrorCodes.badUtf8);
    if (d[i + 1] < lo || d[i + 1] > hi) throw invalid('$i', '不正な値です', EncodingErrorCodes.badUtf8);
    for (var k = 2; k <= need; k++) {
      if (d[i + k] < 0x80 || d[i + k] > 0xBF) throw invalid('$i', '不正な値です', EncodingErrorCodes.badUtf8);
    }
    int o;
    if (need == 1) {
      o = ((b & 0x1F) << 6) | (d[i + 1] & 0x3F);
    } else if (need == 2) {
      o = ((b & 0x0F) << 12) | ((d[i + 1] & 0x3F) << 6) | (d[i + 2] & 0x3F);
    } else {
      o = ((b & 0x07) << 18) | ((d[i + 1] & 0x3F) << 12) | ((d[i + 2] & 0x3F) << 6) | (d[i + 3] & 0x3F);
    }
    out.writeCharCode(o);
    i += need + 1;
  }
  return out.toString();
}

/// UTF-8。
abstract final class EncodingUtf8 {
  /// 文字列 → UTF-8 のバイト列（BOM は付けない）。
  static Uint8List encode(String s) {
    final out = <int>[];
    for (final o in s.runes) {
      if (o < 0x80) {
        out.add(o);
      } else if (o < 0x800) {
        out..add(0xC0 | (o >> 6))..add(0x80 | (o & 0x3F));
      } else if (o < 0x10000) {
        out..add(0xE0 | (o >> 12))..add(0x80 | ((o >> 6) & 0x3F))..add(0x80 | (o & 0x3F));
      } else {
        out
          ..add(0xF0 | (o >> 18))
          ..add(0x80 | ((o >> 12) & 0x3F))
          ..add(0x80 | ((o >> 6) & 0x3F))
          ..add(0x80 | (o & 0x3F));
      }
    }
    return Uint8List.fromList(out);
  }

  /// UTF-8 のバイト列 → 文字列。最短形でない・サロゲート・U+10FFFF 超は !INVALID@不正な並びの先頭のバイト位置。BOM は残す。
  static String decode(List<int> data) {
    try {
      return _origDecode(data);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.utf8Decode, [lookBytes(data)]);
      rethrow;
    }
  }

  static String _origDecode(List<int> data) => _utf8Decode(data);

  /// UTF-8 として正しいか。
  static bool isValid(List<int> data) {
    try {
      _utf8Decode(data);
      return true;
    } on HikariKitError {
      return false;
    }
  }
}

// ================================================================ UTF-16
/// UTF-16。endian 0 ビッグ・1 リトル（decode だけ 2 は先頭の BOM で判定）。
abstract final class EncodingUtf16 {
  /// 文字列 → UTF-16 のバイト列。[bom] が true なら先頭に BOM（U+FEFF）を付ける。
  static Uint8List encode(String s, int endian, bool bom) {
    try {
      return _origEncode(s, endian, bom);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.utf16Encode, [null, endian]);
      rethrow;
    }
  }

  static Uint8List _origEncode(String s, int endian, bool bom) {
    if (endian != 0 && endian != 1) throw invalid(null, 'バイト順が不正です', ComErrorCodes.badEnum);
    final units = <int>[if (bom) 0xFEFF];
    for (var o in s.runes) {
      if (o >= 0x10000) {
        o -= 0x10000;
        units..add(0xD800 | (o >> 10))..add(0xDC00 | (o & 0x3FF));
      } else {
        units.add(o);
      }
    }
    final out = <int>[];
    for (final u in units) {
      if (endian == 0) {
        out..add(u >> 8)..add(u & 0xFF);
      } else {
        out..add(u & 0xFF)..add(u >> 8);
      }
    }
    return Uint8List.fromList(out);
  }

  /// UTF-16 のバイト列 → 文字列。対のないサロゲート・奇数の長さは !INVALID@バイト位置。
  /// endian 2 は先頭の BOM で判定して取り除く（無ければ !INVALID@0）。
  static String decode(List<int> d, int endian) {
    try {
      return _origDecode(d, endian);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.utf16Decode, [lookBytes(d), endian]);
      rethrow;
    }
  }

  static String _origDecode(List<int> d, int endian) {
    if (endian < 0 || endian > 2) throw invalid(null, 'バイト順が不正です', ComErrorCodes.badEnum);
    var start = 0;
    var e = endian;
    if (e == 2) {
      if (d.length >= 2 && d[0] == 0xFE && d[1] == 0xFF) {
        e = 0;
      } else if (d.length >= 2 && d[0] == 0xFF && d[1] == 0xFE) {
        e = 1;
      } else {
        throw invalid('0', '不正な値です', EncodingErrorCodes.noBom);
      }
      start = 2;
    }
    final out = StringBuffer();
    var i = start;
    final n = d.length;
    int unit(int p) => e == 0 ? (d[p] << 8 | d[p + 1]) : (d[p + 1] << 8 | d[p]);
    while (i < n) {
      if (i + 1 >= n) throw invalid('$i', '不正な値です', EncodingErrorCodes.badUtf16);
      final u = unit(i);
      if (u >= 0xD800 && u <= 0xDBFF) {
        if (i + 3 >= n) throw invalid('$i', '不正な値です', EncodingErrorCodes.badUtf16);
        final v = unit(i + 2);
        if (!(v >= 0xDC00 && v <= 0xDFFF)) throw invalid('$i', '不正な値です', EncodingErrorCodes.badUtf16);
        out.writeCharCode(0x10000 + ((u - 0xD800) << 10) + (v - 0xDC00));
        i += 4;
      } else if (u >= 0xDC00 && u <= 0xDFFF) {
        throw invalid('$i', '不正な値です', EncodingErrorCodes.badUtf16);
      } else {
        out.writeCharCode(u);
        i += 2;
      }
    }
    return out.toString();
  }
}

// ================================================================ BOM
(String, int) _bomKind(List<int> d) {
  bool at(List<int> p) {
    if (d.length < p.length) return false;
    for (var i = 0; i < p.length; i++) {
      if (d[i] != p[i]) return false;
    }
    return true;
  }

  if (at(const [0xEF, 0xBB, 0xBF])) return ('utf8', 3);
  if (at(const [0xFF, 0xFE, 0x00, 0x00])) return ('utf32le', 4);
  if (at(const [0x00, 0x00, 0xFE, 0xFF])) return ('utf32be', 4);
  if (at(const [0xFF, 0xFE])) return ('utf16le', 2);
  if (at(const [0xFE, 0xFF])) return ('utf16be', 2);
  return ('none', 0);
}

/// バイト列の先頭の BOM。
abstract final class EncodingBom {
  /// BOM の種類: utf8・utf16le・utf16be・utf32le・utf32be・none。
  static String detect(List<int> data) => _bomKind(data).$1;

  /// 先頭の BOM を取り除く（無ければそのまま）。
  static Uint8List strip(List<int> data) => _u8(data.sublist(_bomKind(data).$2));
}

// ================================================================ CP932
/// (元の位置, 置き換えたあとの文字) の並び。
Iterable<(int, int)> _cp932Pieces(List<int> s, Map<int, List<int>> mp) sync* {
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    final r = mp[c];
    if (r == null) {
      yield (i, c);
    } else {
      for (final rc in r) {
        yield (i, rc);
      }
    }
  }
}

/// CP932（Windows の Shift_JIS）。同じ字が複数のコードに当たるときは Windows と同じ（髙=FBFC・①=8740）。
abstract final class EncodingCp932 {
  /// 文字列 → CP932 のバイト列。置き換え表を先に適用する。
  /// [onError]（変換できない文字）0 エラー（!INVALID@位置）・1 ?・2 〓・3 読み飛ばす。
  static Uint8List encode(String s, int onError, [String replaceMap = '']) {
    try {
      return _origEncode(s, onError, replaceMap);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.cp932Encode, [s, onError, replaceMap]);
      rethrow;
    }
  }

  static Uint8List _origEncode(String s, int onError, [String replaceMap = '']) {
    if (onError < 0 || onError > 3) throw invalid(null, '変換できない文字の扱いが不正です', ComErrorCodes.badEnum);
    final mp = _parseMap(replaceMap);
    final out = <int>[];
    for (final (i, c) in _cp932Pieces(cps(s), mp)) {
      var b = cp932EncodeChar(c);
      if (b == null) {
        if (onError == 0) throw invalid('$i', '不正な値です', EncodingErrorCodes.charNotConvertible);
        if (onError == 1) {
          b = const [0x3F];
        } else if (onError == 2) {
          b = cp932EncodeChar(0x3013); // 〓
        } else {
          continue;
        }
      }
      out.addAll(b!);
    }
    return Uint8List.fromList(out);
  }

  /// CP932 に変換できない最初の文字の位置（置き換え表を適用したあと）。無ければ -1。
  static int findUnconvertible(String s, [String replaceMap = '']) {
    try {
      return _origFindUnconvertible(s, replaceMap);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.cp932FindUnconvertible, [null, replaceMap]);
      rethrow;
    }
  }

  static int _origFindUnconvertible(String s, [String replaceMap = '']) {
    final mp = _parseMap(replaceMap);
    for (final (i, c) in _cp932Pieces(cps(s), mp)) {
      if (cp932EncodeChar(c) == null) return i;
    }
    return -1;
  }

  /// CP932 のバイト列 → 文字列。[onError]（読めないバイト）0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす。
  static String decode(List<int> d, int onError) {
    try {
      return _origDecode(d, onError);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.cp932Decode, [lookBytes(d), onError]);
      rethrow;
    }
  }

  static String _origDecode(List<int> d, int onError) {
    if (onError < 0 || onError > 2) throw invalid(null, '読めないバイトの扱いが不正です', ComErrorCodes.badEnum);
    final out = StringBuffer();
    var i = 0;
    while (i < d.length) {
      final (c, n) = cp932DecodeAt(d, i);
      if (c == null) {
        if (onError == 0) throw invalid('$i', '不正な値です', EncodingErrorCodes.badBytes);
        if (onError == 1) out.writeCharCode(0xFFFD);
      } else {
        out.writeCharCode(c);
      }
      i += n;
    }
    return out.toString();
  }

  // ---- 固定長・文字の検査が使う 1 文字の部品
  /// 1 文字（コードポイント）→ CP932 のバイト列（表せなければ null）。
  static List<int>? encodeChar(int ch) => cp932EncodeChar(ch);

  /// 1 文字の CP932 のバイト数（1 か 2）。表せない文字は null。
  static int? charWidth(int ch) => cp932Width(ch);

  /// data[index:] の先頭の 1 文字。戻りは (文字のコードポイント か null, 使うバイト数)。
  static (int?, int) decodeAt(List<int> data, int index) => cp932DecodeAt(data, index);
}

// ================================================================ EBCDIC（日本語）
/// IBM の EBCDIC。ccsid は 37・290・930・939・1390・1399（それ以外は !INVALID）。漢字混在の表はシフトコード（0E で入り 0F で戻る）。
abstract final class EncodingEbcdic {
  /// 文字列 → EBCDIC のバイト列。[onError] 0 エラー（!INVALID@位置）・1 代わりの文字（3F）・2 読み飛ばす。
  static Uint8List encode(String s, int ccsid, int onError) {
    try {
      return _origEncode(s, ccsid, onError);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.ebcdicEncode, [s, ccsid, onError]);
      rethrow;
    }
  }

  static Uint8List _origEncode(String s, int ccsid, int onError) {
    final c = ebcdicCodec(ccsid);
    if (onError < 0 || onError > 2) throw invalid(null, '変換できない文字の扱いが不正です', ComErrorCodes.badEnum);
    return Uint8List.fromList(c.encode(cps(s), onError));
  }

  /// EBCDIC のバイト列 → 文字列。[onError] 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす。
  static String decode(List<int> d, int ccsid, int onError) {
    try {
      return _origDecode(d, ccsid, onError);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.ebcdicDecode, [null, ccsid, onError]);
      rethrow;
    }
  }

  static String _origDecode(List<int> d, int ccsid, int onError) {
    final c = ebcdicCodec(ccsid);
    if (onError < 0 || onError > 2) throw invalid(null, '読めないバイトの扱いが不正です', ComErrorCodes.badEnum);
    return c.decode(d, onError);
  }

  /// 変換できない最初の文字の位置。無ければ -1。
  static int findUnconvertible(String s, int ccsid) {
    try {
      return _origFindUnconvertible(s, ccsid);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.ebcdicFindUnconvertible, [null, ccsid]);
      rethrow;
    }
  }

  static int _origFindUnconvertible(String s, int ccsid) {
    final c = ebcdicCodec(ccsid);
    final r = cps(s);
    var i = 0;
    while (i < r.length) {
      final f = c.find(r, i);
      if (f == null) return i;
      i += f.$1;
    }
    return -1;
  }

  /// EBCDIC として読めるか（シフトの閉じ忘れも誤り）。
  static bool isValid(List<int> d, int ccsid) {
    try {
      return _origIsValid(d, ccsid);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.ebcdicIsValid, [null, ccsid]);
      rethrow;
    }
  }

  static bool _origIsValid(List<int> d, int ccsid) {
    final c = ebcdicCodec(ccsid);
    try {
      c.decode(d, 0);
      return true;
    } on HikariKitError {
      return false;
    }
  }
}

// ================================================================ 利用者の表（JEF・KEIS・JIPS などを利用者が渡す）
/// 利用者の変換表。書き方: `so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1`（s: は 1 バイト・d: は 2 バイト。
/// `|1` は Unicode→バイトだけ・`|3` はバイト→Unicode だけ。省略は往復）。誤りは !INVALID@table:何番目。
abstract final class EncodingCustom {
  /// 表を読んで検査し、変換の項目数（so・si を除く）を返す。
  static int checkTable(String table) {
    try {
      return _origCheckTable(table);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.customCheckTable, [table]);
      rethrow;
    }
  }

  static int _origCheckTable(String table) {
    parseCustom(table);
    return (table.isNotEmpty ? table.split(';') : <String>[])
        .where((it) => !it.startsWith('so=') && !it.startsWith('si='))
        .length;
  }

  /// 文字列 → バイト列。[onError] 0 エラー・1 代わりの文字（3F）・2 読み飛ばす。
  static Uint8List encode(String s, String table, int onError) {
    try {
      return _origEncode(s, table, onError);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.customEncode, [null, table, onError]);
      rethrow;
    }
  }

  static Uint8List _origEncode(String s, String table, int onError) {
    final c = parseCustom(table);
    if (onError < 0 || onError > 2) throw invalid(null, '変換できない文字の扱いが不正です', ComErrorCodes.badEnum);
    return Uint8List.fromList(c.encode(cps(s), onError));
  }

  /// バイト列 → 文字列。[onError] 0 エラー・1 U+FFFD・2 読み飛ばす。
  static String decode(List<int> d, String table, int onError) {
    try {
      return _origDecode(d, table, onError);
    } catch (lookErr) {
      lookAt(lookErr, EncodingErrorLook.customDecode, [lookBytes(d), table, onError]);
      rethrow;
    }
  }

  static String _origDecode(List<int> d, String table, int onError) {
    final c = parseCustom(table);
    if (onError < 0 || onError > 2) throw invalid(null, '読めないバイトの扱いが不正です', ComErrorCodes.badEnum);
    return c.decode(d, onError);
  }
}
