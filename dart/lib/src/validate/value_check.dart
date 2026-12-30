// 値 1 つの形の検査: 整数・小数・日付・時刻・年月・郵便番号・メール・文字の種類・マスク・数の比較（仕様は 説明書_入力の検査モジュール.md）。
import '../bizcore/errors.dart';
import '../bizcore/table.dart';
import '../dates_calc/core.dart' show DatesCore;
import '../dates_text/date_text.dart';
import '../migrate/migrate_core.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

bool _dg(List<int> s, int a, int b) => b > a && s.sublist(a, b).every((c) => c >= 0x30 && c <= 0x39);

int _num(List<int> s, int a, int b) => int.parse(fromCps(s.sublist(a, b)));

(int, int, int)? dateParts(String text, String sep) {
  final t = cps(text);
  if (sep.isNotEmpty) {
    final sc = sep.runes.first;
    if (t.length != 10 || t[4] != sc || t[7] != sc) return null;
    if (!(_dg(t, 0, 4) && _dg(t, 5, 7) && _dg(t, 8, 10))) return null;
    final yy = _num(t, 0, 4), mm = _num(t, 5, 7), dd = _num(t, 8, 10);
    return _okDate(yy, mm, dd);
  }
  if (t.length != 8) return null;
  if (!(_dg(t, 0, 4) && _dg(t, 4, 6) && _dg(t, 6, 8))) return null;
  return _okDate(_num(t, 0, 4), _num(t, 4, 6), _num(t, 6, 8));
}

(int, int, int)? _okDate(int y, int m, int d) {
  if (y < 1 || m < 1 || m > 12 || d < 1 || d > DatesCore.dim(y, m)) return null;
  return (y, m, d);
}

final Set<int> _atext = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#\$%&'*+/=?^_`{|}~.-".runes.toSet();
final Set<int> _alnum = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'.runes.toSet();

final List<(int, bool Function(int))> _classes = [
  (1, (o) => o >= 0x30 && o <= 0x39),
  (2, (o) => o >= 0x41 && o <= 0x5A),
  (4, (o) => o >= 0x61 && o <= 0x7A),
  (8, (o) => o >= 0x21 && o <= 0x7E && !(o >= 0x30 && o <= 0x39 || o >= 0x41 && o <= 0x5A || o >= 0x61 && o <= 0x7A)),
  (16, (o) => o == 0x20),
  (32, (o) => (o >= 0x30A1 && o <= 0x30F6) || o == 0x30FB || o == 0x30FC),
  (64, (o) => (o >= 0x3041 && o <= 0x3096) || o == 0x30FC),
  (128, (o) => o >= 0xFF61 && o <= 0xFF9F),
  (256, (o) => o == 0x3000),
  (512, (o) => (o >= 0xFF10 && o <= 0xFF19) || (o >= 0xFF21 && o <= 0xFF3A) || (o >= 0xFF41 && o <= 0xFF5A)),
  (1024, (o) => (o >= 0x4E00 && o <= 0x9FFF) || (o >= 0x3400 && o <= 0x4DBF) || o == 0x3005 || o == 0x3006),
];

/// マスクの 1 文字分（種類 'lit' か 'cls'、文字）
List<(String, int)> maskParse(String mask) {
  final r = cps(mask);
  final out = <(String, int)>[];
  var i = 0;
  while (i < r.length) {
    final c = r[i];
    if (c == 0x5C) {
      if (i + 1 >= r.length) throw invalid(null, '不正な値です', ValidateErrorCodes.badMask);
      out.add(('lit', r[i + 1]));
      i += 2;
    } else {
      out.add(('9AaZN*K'.runes.contains(c) ? 'cls' : 'lit', c));
      i += 1;
    }
  }
  return out;
}

bool _maskOk(String kind, int ch, int o) {
  if (kind == 'lit') return o == ch;
  switch (String.fromCharCode(ch)) {
    case '9':
      return o >= 0x30 && o <= 0x39;
    case 'A':
      return o >= 0x41 && o <= 0x5A;
    case 'a':
      return o >= 0x61 && o <= 0x7A;
    case 'Z':
      return (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A);
    case 'N':
      return (o >= 0x30 && o <= 0x39) || (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A);
    case '*':
      return true;
    default: // K
      return (o >= 0x30A1 && o <= 0x30F6) || o == 0x30FB || o == 0x30FC;
  }
}

/// 日付の読み取り（和暦・漢数字なども）で読めるか。
bool dateOk(String t) {
  try {
    DateText.parseDate(t);
  } catch (e) {
    if (!isCatch(e)) rethrow;
    return false;
  }
  return true;
}

String _body(String t) => (t.startsWith('+') || t.startsWith('-')) ? t.substring(1) : t;

/// 値 1 つの形の検査（関数 id `validate.value.*`）。
abstract final class ValueCheck {
  /// 整数の形か調べる
  static bool isInteger(String t) {
    final body = _body(t);
    return isDig(body) && body.length <= 38;
  }

  /// DECIMAL(全体の桁数, 小数点以下)に収まる小数の形か調べる
  static bool isDecimal(String t, int prec, int scale) {
    try {
      return _origIsDecimal(t, prec, scale);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.valueIsDecimal, [null, prec, scale]);
      rethrow;
    }
  }

  static bool _origIsDecimal(String t, int prec, int scale) {
    if (prec < 1 || prec > 38 || scale < 0 || scale > prec) throw invalid(null, '不正な値です', ValidateErrorCodes.badDecimalSpec);
    final body = _body(t);
    final dot = body.indexOf('.');
    final ip0 = dot >= 0 ? body.substring(0, dot) : body;
    final fp = dot >= 0 ? body.substring(dot + 1) : '';
    if (!isDig(ip0) || (dot >= 0 && !isDig(fp))) return false;
    final ip = ip0.replaceFirst(RegExp(r'^0+'), '');
    return fp.length <= scale && ip.length <= prec - scale;
  }

  /// 日付の形か調べる
  static bool isDate(String t, int mode) {
    try {
      return _origIsDate(t, mode);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.valueIsDate, [null, mode]);
      rethrow;
    }
  }

  static bool _origIsDate(String t, int mode) {
    if (mode < 0 || mode > 2) throw invalid(null, '不正な値です', ComErrorCodes.badEnum);
    if (mode == 2) return dateOk(t);
    if (dateParts(t, '-') != null) return true;
    return mode == 1 && (dateParts(t, '/') != null || dateParts(t, '') != null);
  }

  /// 時刻の形か調べる
  static bool isTime(String text, int mode) {
    try {
      return _origIsTime(text, mode);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.valueIsTime, [null, mode]);
      rethrow;
    }
  }

  static bool _origIsTime(String text, int mode) {
    if (mode < 0 || mode > 2) throw invalid(null, '不正な値です', ComErrorCodes.badEnum);
    final t = cps(text);
    final n = mode == 2 ? 8 : 5;
    if (t.length != n || t[2] != 0x3A || (mode == 2 && t[5] != 0x3A)) return false;
    final hh = t.sublist(0, 2), mm = t.sublist(3, 5);
    final ss = mode == 2 ? t.sublist(6) : [0x30, 0x30];
    bool dd(List<int> x) => x.isNotEmpty && x.every((c) => c >= 0x30 && c <= 0x39);
    if (!(dd(hh) && dd(mm) && dd(ss))) return false;
    final h = int.parse(fromCps(hh)), m = int.parse(fromCps(mm)), s = int.parse(fromCps(ss));
    if (mode == 1 && h == 24) return m == 0;
    return h <= 23 && m <= 59 && s <= 59;
  }

  /// 年月（YYYY-MM）の形か調べる
  static bool isYearMonth(String text) {
    final t = cps(text);
    if (t.length != 7 || t[4] != 0x2D || !_dg(t, 0, 4) || !_dg(t, 5, 7)) return false;
    final y = _num(t, 0, 4), m = _num(t, 5, 7);
    return y >= 1 && m >= 1 && m <= 12;
  }

  /// 郵便番号の形か調べる（存在は調べない）
  static bool isPostal(String text, int mode) {
    try {
      return _origIsPostal(text, mode);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.valueIsPostal, [null, mode]);
      rethrow;
    }
  }

  static bool _origIsPostal(String text, int mode) {
    if (mode != 0 && mode != 1) throw invalid(null, '不正な値です', ComErrorCodes.badEnum);
    final t = cps(text);
    if (t.length == 8 && t[3] == 0x2D) return _dg(t, 0, 3) && _dg(t, 4, 8);
    return mode == 1 && t.length == 7 && _dg(t, 0, 7);
  }

  /// メールアドレスの形か調べる
  static bool isEmail(String text, int mode) {
    try {
      return _origIsEmail(text, mode);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.valueIsEmail, [null, mode]);
      rethrow;
    }
  }

  static bool _origIsEmail(String text, int mode) {
    if (mode != 0 && mode != 1) throw invalid(null, '不正な値です', ComErrorCodes.badEnum);
    final t = cps(text);
    final ats = [for (var i = 0; i < t.length; i++) if (t[i] == 0x40) i];
    if (t.length > 254 || ats.length != 1) return false;
    final local = t.sublist(0, ats[0]), domain = t.sublist(ats[0] + 1);
    if (!(local.isNotEmpty && local.length <= 64) || local.any((c) => !_atext.contains(c))) return false;
    if (mode == 0) {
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
      if (!(lb.isNotEmpty && lb.length <= 63) || lb.first == 0x2D || lb.last == 0x2D || lb.any((c) => !_alnum.contains(c) && c != 0x2D)) {
        return false;
      }
    }
    return !labels.last.every((c) => c >= 0x30 && c <= 0x39);
  }

  /// 使える文字の種類だけでできているか調べる
  static bool isCharset(String t, int classes) {
    try {
      return _origIsCharset(t, classes);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.valueIsCharset, [null, classes]);
      rethrow;
    }
  }

  static bool _origIsCharset(String t, int classes) {
    if (classes < 1 || classes > 2047) throw invalid(null, '不正な値です', ValidateErrorCodes.badCharsetClasses);
    final fs = [for (final (bit, f) in _classes) if (classes & bit != 0) f];
    return t.runes.every((c) => fs.any((f) => f(c)));
  }

  /// 型（マスク）に合うか調べる（999-9999 など）
  static bool matchesMask(String t, String mask) {
    try {
      return _origMatchesMask(t, mask);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.valueMatchesMask, [null, mask]);
      rethrow;
    }
  }

  static bool _origMatchesMask(String t, String mask) {
    final m = maskParse(mask);
    if (m.isEmpty) throw invalid(null, '不正な値です', ValidateErrorCodes.badMask);
    final r = cps(t);
    if (r.length != m.length) return false;
    for (var i = 0; i < m.length; i++) {
      if (!_maskOk(m[i].$1, m[i].$2, r[i])) return false;
    }
    return true;
  }

  /// 2 つの数を比べる（-1・0・1）
  static int compareDecimal(String a, String b) {
    try {
      return _origCompareDecimal(a, b);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.valueCompareDecimal, [a, b]);
      rethrow;
    }
  }

  static int _origCompareDecimal(String a, String b) => decCmp(readNumber(a, 0), readNumber(b, 0)).sign;
}
