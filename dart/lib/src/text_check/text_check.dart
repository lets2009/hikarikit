// 文字の検査（[TextCheckKind]）と文字の整え（[TextCheckClean]）（docs/text-check.md）。
// 文字の位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）。言語の文字クラス・地域設定・浮動小数点は使わない。
// 依存: encoding（CP932 の表。検査の 3 関数だけ）。エラーは bizcore の [HikariKitError]。
import '../bizcore/errors.dart';
import '../bizcore/table.dart';
import '../encoding/encoding_api.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

const int _spaceFull = 0x3000;
const int _spaceHalf = 0x20;
const int _bomChar = 0xFEFF;

final Set<int> _wsSpaces = {0x20, 0x3000, 0xA0, 0x09};
final Set<int> _wsAll = {
  0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000,
  for (var i = 0x2000; i < 0x200B; i++) i,
};
final Set<int> _invisible = {
  0xAD, 0x061C, 0x180E, 0xFEFF,
  for (var i = 0x200B; i < 0x2010; i++) i,
  for (var i = 0x202A; i < 0x202F; i++) i,
  for (var i = 0x2060; i < 0x2065; i++) i,
  for (var i = 0x2066; i < 0x2070; i++) i,
};

// ---------------------------------------------------------------- 文字の集まり
bool _zkana(int o) => (o >= 0x30A1 && o <= 0x30FA) || (o >= 0x30FC && o <= 0x30FE); // ァ〜ヺ・ー・ヽ・ヾ（中黒 U+30FB は含めない）
bool _hkana(int o) => o >= 0xFF66 && o <= 0xFF9F; // ｦ〜ﾟ（ｰ ﾞ ﾟ を含む）
bool _hira(int o) => (o >= 0x3041 && o <= 0x3096) || o == 0x309D || o == 0x309E || o == 0x30FC; // ぁ〜ゖ・ゝ・ゞ・ー

void _flagsOk(int flags, int mx) {
  if (flags < 0 || flags > mx) throw invalid(null, 'flags が不正です', TextCheckErrorCodes.badFlags);
}

bool _alnumCh(int o, int width, bool letters) {
  final half = (o >= 0x30 && o <= 0x39) || (letters && ((o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A)));
  final full = (o >= 0xFF10 && o <= 0xFF19) ||
      (letters && ((o >= 0xFF21 && o <= 0xFF3A) || (o >= 0xFF41 && o <= 0xFF5A)));
  if (width == 0) return half;
  if (width == 1) return full;
  return half || full;
}

/// CP932 の 2 バイトのコード（無い・1 バイト文字は null）。
int? _code(int c) {
  final b = EncodingCp932.encodeChar(c);
  if (b == null || b.length != 2) return null;
  return (b[0] << 8) | b[1];
}

int _level(int o) {
  if (o < 0x80 || (o >= 0xFF61 && o <= 0xFF9F)) return 0;
  final code = _code(o);
  if (code == null) return -1;
  final lead = code >> 8, trail = code & 0xFF;
  final row = (lead - (lead <= 0x9F ? 0x81 : 0xC1)) * 2 + 1 + (trail >= 0x9F ? 1 : 0);
  if (row >= 1 && row <= 8) return 1;
  if (row >= 16 && row <= 47) return 2;
  if (row >= 48 && row <= 84) return 3;
  return 4;
}

bool _isCtl(int o, int flags) {
  if (flags & 1 != 0 &&
      ((o >= 0 && o <= 0x1F && o != 9 && o != 10 && o != 13) || o == 0x7F || (o >= 0x80 && o <= 0x9F))) {
    return true;
  }
  if (flags & 2 != 0 && (o == 9 || o == 10 || o == 13)) return true;
  if (flags & 4 != 0 && _invisible.contains(o)) return true;
  if (flags & 8 != 0 &&
      ((o >= 0xE000 && o <= 0xF8FF) || (o >= 0xF0000 && o <= 0xFFFFD) || (o >= 0x100000 && o <= 0x10FFFD))) {
    return true;
  }
  return false;
}

List<int>? _postalDigits(List<int> s, int style) {
  if (style < 0 || style > 2) throw invalid(null, '形の番号が不正です', ComErrorCodes.badEnum);
  List<int> d;
  if (s.length == 8 && s[3] == 0x2D && (style == 0 || style == 2)) {
    d = [...s.sublist(0, 3), ...s.sublist(4)];
  } else if (s.length == 7 && (style == 1 || style == 2)) {
    d = s;
  } else {
    return null;
  }
  return d.every((c) => c >= 0x30 && c <= 0x39) ? d : null;
}

final Set<int> _atext = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#\$%&'*+-/=?^_`{|}~".runes.toSet();
final Set<int> _label = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-'.runes.toSet();

/// 文字の検査。`is*` は空の文字列なら false。位置を返す関数は、無ければ -1。flags は足し合わせる整数（決めたビット以外は !INVALID）。
abstract final class TextCheckKind {
  /// 全部が全角カタカナ（ァ〜ヺ・ー・ヽ・ヾ）。flags 1 空白（全角・半角）も許す・2 中黒（・）も許す。
  static bool isZenkakuKana(String s, int flags) {
    try {
      return _origIsZenkakuKana(s, flags);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.kindIsZenkakuKana, [null, flags]);
      rethrow;
    }
  }

  static bool _origIsZenkakuKana(String s, int flags) {
    _flagsOk(flags, 3);
    if (s == '') return false;
    for (final o in s.runes) {
      if (_zkana(o)) continue;
      if (flags & 1 != 0 && (o == _spaceFull || o == _spaceHalf)) continue;
      if (flags & 2 != 0 && o == 0x30FB) continue;
      return false;
    }
    return true;
  }

  /// 全部が半角カタカナ（ｦ〜ﾟ）。flags 1 半角空白・2 ･・4 ｡ ｢ ｣ ､（0〜7）。
  static bool isHankakuKana(String s, int flags) {
    try {
      return _origIsHankakuKana(s, flags);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.kindIsHankakuKana, [null, flags]);
      rethrow;
    }
  }

  static bool _origIsHankakuKana(String s, int flags) {
    _flagsOk(flags, 7);
    if (s == '') return false;
    for (final o in s.runes) {
      if (_hkana(o)) continue;
      if (flags & 1 != 0 && o == _spaceHalf) continue;
      if (flags & 2 != 0 && o == 0xFF65) continue;
      if (flags & 4 != 0 && o >= 0xFF61 && o <= 0xFF64) continue;
      return false;
    }
    return true;
  }

  /// 全部がひらがな（ぁ〜ゖ・ゝ・ゞ・ー）。flags 1 空白・2 中黒（・）。
  static bool isHiragana(String s, int flags) {
    try {
      return _origIsHiragana(s, flags);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.kindIsHiragana, [null, flags]);
      rethrow;
    }
  }

  static bool _origIsHiragana(String s, int flags) {
    _flagsOk(flags, 3);
    if (s == '') return false;
    for (final o in s.runes) {
      if (_hira(o)) continue;
      if (flags & 1 != 0 && (o == _spaceFull || o == _spaceHalf)) continue;
      if (flags & 2 != 0 && o == 0x30FB) continue;
      return false;
    }
    return true;
  }

  /// 英数字だけ。width 0 半角・1 全角・2 文字ごとにどちらでも。
  static bool isAlnum(String s, int width) {
    try {
      return _origIsAlnum(s, width);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.kindIsAlnum, [null, width]);
      rethrow;
    }
  }

  static bool _origIsAlnum(String s, int width) {
    if (width < 0 || width > 2) throw invalid(null, '幅の番号が不正です', ComErrorCodes.badEnum);
    return s != '' && s.runes.every((c) => _alnumCh(c, width, true));
  }

  /// 数字だけ。width は isAlnum と同じ。
  static bool isDigits(String s, int width) {
    try {
      return _origIsDigits(s, width);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.kindIsDigits, [null, width]);
      rethrow;
    }
  }

  static bool _origIsDigits(String s, int width) {
    if (width < 0 || width > 2) throw invalid(null, '幅の番号が不正です', ComErrorCodes.badEnum);
    return s != '' && s.runes.every((c) => _alnumCh(c, width, false));
  }

  /// 機種依存文字（CP932 に直すと 87 区・FA〜FC になる字）の最初の位置。無ければ -1。
  static int findPlatformDependent(String s) {
    var i = 0;
    for (final c in s.runes) {
      final code = _code(c);
      if (code != null) {
        final h = code >> 8;
        if (h == 0x87 || h == 0xFA || h == 0xFB || h == 0xFC) return i;
      }
      i++;
    }
    return -1;
  }

  /// 1 文字の水準。0 1 バイト文字・1 JIS X 0208 の非漢字・2 第 1 水準・3 第 2 水準・4 JIS X 0208 の外の CP932 の字・-1 CP932 に無い。
  /// 1 文字でなければ !INVALID。
  static int jisLevel(String ch) {
    try {
      return _origJisLevel(ch);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.kindJisLevel, [ch]);
      rethrow;
    }
  }

  static int _origJisLevel(String ch) {
    final r = cps(ch);
    if (r.length != 1) throw invalid(null, '1 文字ではありません', TextCheckErrorCodes.notOneChar);
    return _level(r[0]);
  }

  /// 全部が JIS X 0208 の字。[maxLevel] 1 は第 1 水準まで・2 は第 2 水準まで（ほかは !INVALID）。
  /// [singleByte] が true なら半角（ASCII・半角カナ）も許す。
  static bool isJisX0208(String s, int maxLevel, bool singleByte) {
    try {
      return _origIsJisX0208(s, maxLevel, singleByte);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.kindIsJisX0208, [null, maxLevel]);
      rethrow;
    }
  }

  static bool _origIsJisX0208(String s, int maxLevel, bool singleByte) {
    if (maxLevel != 1 && maxLevel != 2) throw invalid(null, '水準が不正です', TextCheckErrorCodes.badLevel);
    if (s == '') return false;
    for (final c in s.runes) {
      final lv = _level(c);
      if (lv == 0) {
        if (!singleByte) return false;
      } else if (lv == 1 || lv == 2) {
        // 許す
      } else if (lv == 3) {
        if (maxLevel < 2) return false;
      } else {
        return false;
      }
    }
    return true;
  }

  /// U+10000 以上の字（UTF-16 でサロゲートペアになる字）の最初の位置。無ければ -1。
  static int findNonbmp(String s) {
    var i = 0;
    for (final c in s.runes) {
      if (c >= 0x10000) return i;
      i++;
    }
    return -1;
  }

  /// U+10000 以上の字の数。
  static int countNonbmp(String s) => s.runes.where((c) => c >= 0x10000).length;

  /// flags の種類の文字の最初の位置。1 制御文字・2 タブ・改行・4 ゼロ幅・向きの制御・BOM・8 私用領域（0〜15）。無ければ -1。
  static int findControl(String s, int flags) {
    try {
      return _origFindControl(s, flags);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.kindFindControl, [null, flags]);
      rethrow;
    }
  }

  static int _origFindControl(String s, int flags) {
    _flagsOk(flags, 15);
    var i = 0;
    for (final c in s.runes) {
      if (_isCtl(c, flags)) return i;
      i++;
    }
    return -1;
  }

  /// 半角数字 3 桁＋4 桁。style 0 `123-4567`・1 `1234567`・2 どちらでも。実在は調べない。
  static bool isPostalCode(String s, int style) {
    try {
      return _origIsPostalCode(s, style);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.kindIsPostalCode, [null, style]);
      rethrow;
    }
  }

  static bool _origIsPostalCode(String s, int style) => _postalDigits(cps(s), style) != null;

  /// どちらの形も受けて、[hyphen] が true なら `123-4567`、false なら `1234567`。形が違えば !INVALID。
  static String formatPostalCode(String s, bool hyphen) {
    try {
      return _origFormatPostalCode(s, hyphen);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.kindFormatPostalCode, [s]);
      rethrow;
    }
  }

  static String _origFormatPostalCode(String s, bool hyphen) {
    final d = _postalDigits(cps(s), 2);
    if (d == null) throw invalid(null, '郵便番号の形ではありません', TextCheckErrorCodes.badPostalFormat);
    return hyphen ? '${fromCps(d.sublist(0, 3))}-${fromCps(d.sublist(3))}' : fromCps(d);
  }

  /// 実務の簡易なメールアドレスの形（RFC 5322 の全部ではない）。[legacy] が true のときだけ先頭・末尾のドットと連続ドットを許す。
  static bool isEmail(String text, bool legacy) {
    final s = cps(text);
    final at = [for (var i = 0; i < s.length; i++) if (s[i] == 0x40) i];
    if (at.length != 1 || s.length > 254) return false;
    final local = s.sublist(0, at[0]), domain = s.sublist(at[0] + 1);
    if (!(local.isNotEmpty && local.length <= 64) || !(domain.isNotEmpty && domain.length <= 253)) return false;
    for (final c in local) {
      if (c != 0x2E && !_atext.contains(c)) return false;
    }
    if (!legacy) {
      if (local.first == 0x2E || local.last == 0x2E) return false;
      for (var i = 0; i + 1 < local.length; i++) {
        if (local[i] == 0x2E && local[i + 1] == 0x2E) return false;
      }
    }
    final labels = <List<int>>[];
    var cur = <int>[];
    for (final c in domain) {
      if (c == 0x2E) {
        labels.add(cur);
        cur = [];
      } else {
        cur.add(c);
      }
    }
    labels.add(cur);
    if (labels.length < 2) return false;
    for (final lb in labels) {
      if (!(lb.isNotEmpty && lb.length <= 63) || lb.first == 0x2D || lb.last == 0x2D) return false;
      for (final c in lb) {
        if (!_label.contains(c)) return false;
      }
    }
    return !labels.last.every((c) => c >= 0x30 && c <= 0x39);
  }

  /// カナ（ひらがな）の氏名。kind 0 全角カナ・1 半角カナ・2 ひらがな。sep 0 空白 1 つで姓と名を区切る・1 区切りなし・2 どちらでも。
  static bool isKanaName(String text, int kind, int sep) {
    try {
      return _origIsKanaName(text, kind, sep);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.kindIsKanaName, [null, kind, sep]);
      rethrow;
    }
  }

  static bool _origIsKanaName(String text, int kind, int sep) {
    if (kind < 0 || kind > 2 || sep < 0 || sep > 2) throw invalid(null, '種類・区切りの番号が不正です', ComErrorCodes.badEnum);
    final ok = const [_zkana, _hkana, _hira][kind];
    bool part(List<int> p) => p.isNotEmpty && p.every(ok);
    final s = cps(text);
    final spaces = [for (var i = 0; i < s.length; i++) if (s[i] == _spaceHalf || s[i] == _spaceFull) i];
    if (spaces.isEmpty) return (sep == 1 || sep == 2) && part(s);
    if (spaces.length != 1 || sep == 1) return false;
    final i = spaces[0];
    return part(s.sublist(0, i)) && part(s.sublist(i + 1));
  }
}

Set<int> _ws(int scope) {
  if (scope == 0) return _wsSpaces;
  if (scope == 1) return _wsAll;
  throw invalid(null, '空白の範囲の番号が不正です', ComErrorCodes.badEnum);
}

/// 文字の整え。空白の範囲 scope 0 空白類（U+0020・U+3000・U+00A0・タブ）・1 Unicode の White_Space 全部。
abstract final class TextCheckClean {
  /// 前後の空白を取り除く。mode 0 両端・1 前だけ・2 後ろだけ。
  static String trim(String text, int scope, int mode) {
    try {
      return _origTrim(text, scope, mode);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.cleanTrim, [null, scope, mode]);
      rethrow;
    }
  }

  static String _origTrim(String text, int scope, int mode) {
    final ws = _ws(scope);
    if (mode < 0 || mode > 2) throw invalid(null, '取り除く側の番号が不正です', ComErrorCodes.badEnum);
    final s = cps(text);
    var a = 0, b = s.length;
    if (mode == 0 || mode == 1) {
      while (a < b && ws.contains(s[a])) {
        a++;
      }
    }
    if (mode == 0 || mode == 2) {
      while (b > a && ws.contains(s[b - 1])) {
        b--;
      }
    }
    return fromCps(s.sublist(a, b));
  }

  /// 空白の並びを 1 つにする。keep 0 半角空白にする・1 並びの最初の文字を残す。
  static String squeezeSpaces(String text, int scope, int keep) {
    try {
      return _origSqueezeSpaces(text, scope, keep);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.cleanSqueezeSpaces, [null, scope, keep]);
      rethrow;
    }
  }

  static String _origSqueezeSpaces(String text, int scope, int keep) {
    final ws = _ws(scope);
    if (keep != 0 && keep != 1) throw invalid(null, '残し方の番号が不正です', ComErrorCodes.badEnum);
    final s = cps(text);
    final out = <int>[];
    var i = 0;
    while (i < s.length) {
      if (ws.contains(s[i])) {
        var j = i;
        while (j < s.length && ws.contains(s[j])) {
          j++;
        }
        out.add(keep == 0 ? 0x20 : s[i]);
        i = j;
      } else {
        out.add(s[i]);
        i++;
      }
    }
    return fromCps(out);
  }

  /// CRLF・LF・CR を style（0 CRLF・1 LF・2 CR）にそろえる。U+2028・U+0085・VT・FF は改行として扱わない。
  static String normalizeNewline(String text, int style) {
    try {
      return _origNormalizeNewline(text, style);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.cleanNormalizeNewline, [null, style]);
      rethrow;
    }
  }

  static String _origNormalizeNewline(String text, int style) {
    if (style < 0 || style > 2) throw invalid(null, '改行の番号が不正です', ComErrorCodes.badEnum);
    final nl = const ['\r\n', '\n', '\r'][style];
    final s = cps(text);
    final out = StringBuffer();
    var i = 0;
    while (i < s.length) {
      final c = s[i];
      if (c == 0x0D) {
        out.write(nl);
        i += (i + 1 < s.length && s[i + 1] == 0x0A) ? 2 : 1;
      } else if (c == 0x0A) {
        out.write(nl);
        i += 1;
      } else {
        out.writeCharCode(c);
        i += 1;
      }
    }
    return out.toString();
  }

  /// 先頭が U+FEFF か。
  static bool hasBom(String s) => s.isNotEmpty && s.runes.first == _bomChar;

  /// 先頭の U+FEFF を 1 つだけ取り除く。
  static String stripBom(String s) => hasBom(s) ? fromCps(cps(s).sublist(1)) : s;

  /// 先頭が U+FEFF でなければ付ける。
  static String addBom(String s) => hasBom(s) ? s : String.fromCharCode(_bomChar) + s;

  /// findControl と同じ種類の文字を取り除く。
  static String removeControl(String s, int flags) {
    try {
      return _origRemoveControl(s, flags);
    } catch (lookErr) {
      lookAt(lookErr, TextCheckErrorLook.cleanRemoveControl, [null, flags]);
      rethrow;
    }
  }

  static String _origRemoveControl(String s, int flags) {
    _flagsOk(flags, 15);
    return fromCps(s.runes.where((c) => !_isCtl(c, flags)));
  }
}
