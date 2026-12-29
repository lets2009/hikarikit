// 数値の読み書き（numtext）: 数字のゆれを読む・漢数字を読む・固定小数・単位（千円・万円）・負の金額の書き方。
// 設計書 docs/numtext-design.md・説明書 docs/numtext.md。
// 金額（円）は絶対値 10^15 未満、固定小数は 10^18 未満。エラーは bizcore の [HikariKitError]。
import '../bizcore/errors.dart';
import '../bizcore/num.dart';
import '../bizcore/table.dart';
import '../bizcore/error_codes.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

final int _amountLimit = tenPow(15);
final int _fixedLimit = tenPow(18);
const int _textMax = 100;
const int _runIntMax = 18;
const int _runFracAmount = 6;
const int _runFracFixed = 18;
final RegExp _numFull = RegExp(r'^(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)?$');
final RegExp _num = RegExp(r'(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)?');
const List<int> _negMarks = [0x2D, 0x25B2, 0x25B3];
const List<int> _signs = [0x2D, 0x2B, 0x25B2, 0x25B3];

void _checkMode(int mode) {
  if (mode < 0 || mode > 3) throw invalid(null, '端数処理の番号が不正です', ComErrorCodes.badEnum);
}

void _checkEnum(int v, int n) {
  if (v < 0 || v >= n) throw invalid(null, '番号が不正です', ComErrorCodes.badEnum);
}

/// 全角英数・記号と全角の空白を半角にする。さらに `−`（U+2212）を `-`、`￥`（U+FFE5）を `¥` にする。
List<int> _toHalf(String s) => [
      for (final c in fullwidthAsciiToHalf(s).runes)
        c == 0x2212 ? 0x2D : (c == 0xFFE5 ? 0xA5 : c)
    ];

bool _isSp(int c) => c == 0x20 || c == 0x3000;

List<int> _strip(List<int> t, {bool left = true, bool right = true}) {
  var a = 0, b = t.length;
  if (left) {
    while (a < b && _isSp(t[a])) {
      a++;
    }
  }
  if (right) {
    while (b > a && _isSp(t[b - 1])) {
      b--;
    }
  }
  return t.sublist(a, b);
}

/// 符号・かっこ・通貨記号・円 を取り除いて (本体, 負か) を返す。読めなければ !PARSE。
(String, bool) _stripWrappers(String text) {
  if (cps(text).length > _textMax) throw parseError('文字列が長すぎます', null, NumtextErrorCodes.textTooLong);
  var t = _strip(_toHalf(text));
  final signs = <int>[];
  if (t.length >= 2 && t.first == 0x28 && t.last == 0x29) {
    signs.add(0x28);
    t = _strip(t.sublist(1, t.length - 1));
  }
  if (t.isNotEmpty && _signs.contains(t[0])) {
    signs.add(t[0]);
    t = _strip(t.sublist(1), right: false);
  }
  var cur = false;
  if (t.isNotEmpty && t[0] == 0xA5) {
    cur = true;
    t = _strip(t.sublist(1), right: false);
  }
  if (t.isNotEmpty && _signs.contains(t[0])) {
    signs.add(t[0]);
    t = _strip(t.sublist(1), right: false);
  }
  if (t.isNotEmpty && t.last == 0x5186) {
    if (cur) throw parseError('¥ と 円 が両方あります', null, NumtextErrorCodes.currencyMarkConflict);
    t = _strip(t.sublist(0, t.length - 1), left: false);
  }
  if (signs.length > 1) throw parseError('符号が 2 つあります', null, NumtextErrorCodes.tooManySigns);
  final neg = signs.isNotEmpty && (signs[0] == 0x28 || _negMarks.contains(signs[0]));
  return (fromCps(t), neg);
}

/// 数字の並び（桁区切り・小数点あり）→ (整数部と小数部をつなげた整数, 小数部の桁数, 桁数の上限超過)
(BigInt, int, bool) _numValue(String m, int fracMax) {
  final s = m.replaceAll(',', '');
  final dot = s.indexOf('.');
  final ip = dot >= 0 ? s.substring(0, dot) : s;
  final fp = dot >= 0 ? s.substring(dot + 1) : '';
  if (ip.length > _runIntMax || fp.length > fracMax) return (BigInt.zero, 0, true);
  return (BigInt.parse(ip + fp), fp.length, false);
}

const Map<String, int> _small = {'千': 3, '百': 2, '十': 1};
const Map<String, int> _big = {'兆': 3, '億': 2, '万': 1};

/// 数字のゆれを読む。
abstract final class NumtextParse {
  /// 数字のゆれを読んで固定小数（整数。小数点以下 [scale] 桁）にする。形が読めなければ !PARSE、scale が 0〜9 の外は !INVALID、
  /// 10^18 以上・桁数の上限（整数部 18 桁・小数部 18 桁）超過は !RANGE。
  static int fixed(String text, int scale, int rounding) {
    try {
      return _origFixed(text, scale, rounding);
    } catch (lookErr) {
      lookAt(lookErr, NumtextErrorLook.parseFixed, [text, scale, rounding]);
      rethrow;
    }
  }

  static int _origFixed(String text, int scale, int rounding) {
    _checkMode(rounding);
    if (scale < 0 || scale > 9) throw invalid(null, '小数点以下の桁数が 0〜9 の外です', BizcoreErrorCodes.badDigits);
    final (body, neg) = _stripWrappers(text);
    if (!_numFull.hasMatch(body)) throw parseError('数字として読めません', null, NumtextErrorCodes.notANumber);
    final (u, f, over) = _numValue(body, _runFracFixed);
    if (over) throw rangeError('桁数が多すぎます', NumtextErrorCodes.tooManyDigits);
    final v = bigRoundDiv(u * bigTenPow(scale), bigTenPow(f), rounding);
    if (v >= BigInt.from(_fixedLimit)) throw rangeError('範囲の外です', NumtextErrorCodes.valueOutOfRange);
    return neg ? -v.toInt() : v.toInt();
  }

  /// 数字のゆれ（全角・,・円・¥・▲△・(1,234)・1.2万・3億5千万 など）を読んで金額（円）にする。
  /// 読めなければ !PARSE。10^15 以上・桁数の上限超過は !RANGE。小数点以下は数字の並び 1 つにつき 6 桁まで。
  static int amount(String text, int rounding) {
    try {
      return _origAmount(text, rounding);
    } catch (lookErr) {
      lookAt(lookErr, NumtextErrorLook.parseAmount, [text, rounding]);
      rethrow;
    }
  }

  static int _origAmount(String text, int rounding) {
    _checkMode(rounding);
    final (body, neg) = _stripWrappers(text);
    if (body == '') throw parseError('数字がありません', null, NumtextErrorCodes.notANumber);
    final b = cps(body);
    var flagged = false;
    final kUnit = bigTenPow(_runFracAmount);
    (BigInt?, int) numAt(int pos) {
      final m = _num.matchAsPrefix(body.length == b.length ? body : fromCps(b), pos);
      if (m == null) return (null, pos);
      final (u, f, over) = _numValue(m.group(0)!, _runFracAmount);
      if (over) flagged = true;
      return (u * bigTenPow(_runFracAmount - f), m.end);
    }

    var pos = 0;
    final n = b.length;
    var lastBig = 4;
    var total = BigInt.zero;
    while (true) {
      var sec = BigInt.zero;
      var lastSmall = 4;
      var anyTerm = false;
      while (true) {
        final (num, p) = numAt(pos);
        pos = p;
        if (pos < n && _small.containsKey(String.fromCharCode(b[pos]))) {
          final o = _small[String.fromCharCode(b[pos])]!;
          if (o >= lastSmall) throw parseError('単位の順序が不正です', null, NumtextErrorCodes.badUnitOrder);
          sec += (num ?? kUnit) * bigTenPow(o);
          lastSmall = o;
          pos += 1;
          anyTerm = true;
          continue;
        }
        if (num != null) {
          sec += num;
          anyTerm = true;
        }
        break;
      }
      if (!anyTerm) throw parseError('数字がありません', null, NumtextErrorCodes.notANumber);
      if (pos < n && _big.containsKey(String.fromCharCode(b[pos]))) {
        final o = _big[String.fromCharCode(b[pos])]!;
        if (o >= lastBig) throw parseError('単位の順序が不正です', null, NumtextErrorCodes.badUnitOrder);
        total += sec * bigTenPow(4 * o);
        lastBig = o;
        pos += 1;
        if (pos == n) break;
        continue;
      }
      total += sec;
      if (pos != n) throw parseError('読めない文字があります', null, NumtextErrorCodes.notANumber);
      break;
    }
    if (flagged) throw rangeError('桁数が多すぎます', NumtextErrorCodes.tooManyDigits);
    final v = bigRoundDiv(total, kUnit, rounding);
    if (v >= BigInt.from(_amountLimit)) throw rangeError('範囲の外です', NumtextErrorCodes.valueOutOfRange);
    return neg ? -v.toInt() : v.toInt();
  }
}

// ---------------------------------------------------------------- 漢数字・大字の読み取り
const Map<String, int> _kd = {
  '〇': 0, '一': 1, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6, '七': 7, '八': 8, '九': 9, '壱': 1, '弐': 2, '参': 3,
};
const Map<String, int> _ks = {'十': 1, '拾': 1, '百': 2, '千': 3};
const Map<String, int> _kb = {'万': 1, '億': 2, '兆': 3};
const int _kanjiMax = 60;
final int _kanjiValueLimit = tenPow(16);

/// 漢数字・大字。
abstract final class NumtextKanji {
  /// 漢数字・大字（一万二千・壱万弐千・金壱万円也・二〇二六）を数にする。money の書き出しの逆。読めなければ !PARSE（60 文字まで）。
  /// 位取りの書き方（二〇二六）は 16 桁を超えると !RANGE。
  static int parse(String text) {
    try {
      return _origParse(text);
    } catch (lookErr) {
      lookAt(lookErr, NumtextErrorLook.kanjiParse, [text]);
      rethrow;
    }
  }

  static int _origParse(String text) {
    var t = cps(text).map(String.fromCharCode).toList();
    if (t.length > _kanjiMax) throw parseError('文字列が長すぎます', null, NumtextErrorCodes.textTooLong);
    if (t.isNotEmpty && t.first == '金') t = t.sublist(1);
    if (t.length >= 2 && t[t.length - 2] == '円' && t.last == '也') {
      t = t.sublist(0, t.length - 2);
    } else if (t.isNotEmpty && t.last == '円') {
      t = t.sublist(0, t.length - 1);
    }
    if (t.isEmpty) throw parseError('数字がありません', null, NumtextErrorCodes.notANumber);
    if (t.length == 1 && t[0] == '零') return 0;
    if (t.every(_kd.containsKey)) {
      if (t.length > 16) throw rangeError('桁数が多すぎます', NumtextErrorCodes.tooManyDigits);
      var v = 0;
      for (final c in t) {
        v = v * 10 + _kd[c]!;
      }
      return v;
    }
    var pos = 0;
    final n = t.length;
    var lastBig = 4;
    var total = 0;
    while (true) {
      var sec = 0;
      var lastSmall = 4;
      var anyTerm = false;
      while (true) {
        int? d;
        if (pos < n && _kd.containsKey(t[pos]) && t[pos] != '〇') {
          d = _kd[t[pos]];
          pos += 1;
        }
        if (pos < n && _ks.containsKey(t[pos])) {
          final o = _ks[t[pos]]!;
          if (o >= lastSmall) throw parseError('単位の順序が不正です', null, NumtextErrorCodes.badUnitOrder);
          sec += (d ?? 1) * tenPow(o);
          lastSmall = o;
          pos += 1;
          anyTerm = true;
          continue;
        }
        if (d != null) {
          sec += d;
          anyTerm = true;
        }
        break;
      }
      if (!anyTerm) throw parseError('数字がありません', null, NumtextErrorCodes.notANumber);
      if (pos < n && _kb.containsKey(t[pos])) {
        final o = _kb[t[pos]]!;
        if (o >= lastBig) throw parseError('単位の順序が不正です', null, NumtextErrorCodes.badUnitOrder);
        total += sec * tenPow(4 * o);
        lastBig = o;
        pos += 1;
        if (pos == n) break;
        continue;
      }
      total += sec;
      if (pos != n) throw parseError('読めない文字があります', null, NumtextErrorCodes.notANumber);
      break;
    }
    return total;
  }

  /// 数を位取りの漢数字（2026 → 二〇二六）にする。0 以上 1 京未満。外は !RANGE。
  static String toPositional(int number) {
    try {
      return _origToPositional(number);
    } catch (lookErr) {
      lookAt(lookErr, NumtextErrorLook.kanjiToPositional, [number]);
      rethrow;
    }
  }

  static String _origToPositional(int number) {
    checkLongArg(number);
    if (number < 0 || number >= _kanjiValueLimit) throw rangeError('範囲の外です', NumtextErrorCodes.valueOutOfRange);
    const d = '〇一二三四五六七八九';
    return number.toString().codeUnits.map((c) => d[c - 0x30]).join();
  }
}

String _commas(String digits) {
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

String _absStr(int v) => v < 0 ? v.toString().substring(1) : v.toString();

final List<int> _unitFactor = [1, tenPow(3), tenPow(4), tenPow(6), tenPow(7), tenPow(8)];

/// 固定小数・負の金額・万億の形・単位の書き出しと換算。
abstract final class NumtextFormat {
  /// 固定小数（整数・小数点以下 [scale] 桁）を小数の文字列にする。scale は 0〜18（外は !INVALID）。[withComma] なら整数部を 3 桁区切り。
  static String fixed(int value, int scale, bool withComma) {
    try {
      return _origFixed(value, scale, withComma);
    } catch (lookErr) {
      lookAt(lookErr, NumtextErrorLook.formatFixed, [value, scale]);
      rethrow;
    }
  }

  static String _origFixed(int value, int scale, bool withComma) {
    checkLongArg(value);
    if (scale < 0 || scale > 18) throw invalid(null, '小数点以下の桁数が 0〜18 の外です', NumtextErrorCodes.scaleOutOfRange);
    final neg = value < 0;
    final s = _absStr(value).padLeft(scale + 1, '0');
    var ip = scale > 0 ? s.substring(0, s.length - scale) : s;
    final fp = scale > 0 ? s.substring(s.length - scale) : '';
    if (withComma) ip = _commas(ip);
    return '${neg ? '-' : ''}$ip${scale > 0 ? '.$fp' : ''}';
  }

  /// 負の金額の書き方（3 桁区切りつき）。style: 0 `-1,234`・1 `▲1,234`・2 `△1,234`・3 `(1,234)`。0 以上は符号なし。
  static String negative(int amount, int style) {
    try {
      return _origNegative(amount, style);
    } catch (lookErr) {
      lookAt(lookErr, NumtextErrorLook.formatNegative, [amount, style]);
      rethrow;
    }
  }

  static String _origNegative(int amount, int style) {
    _checkEnum(style, 4);
    checkLongArg(amount);
    final s = _commas(_absStr(amount));
    if (amount >= 0) return s;
    return ['-$s', '▲$s', '△$s', '($s)'][style];
  }

  /// `3億5,000万` の形にする。style: 0 そのまま・1 末尾に 円。絶対値が 1 京未満（外は !RANGE）。
  static String manOku(int amount, int style) {
    try {
      return _origManOku(amount, style);
    } catch (lookErr) {
      lookAt(lookErr, NumtextErrorLook.formatManOku, [amount, style]);
      rethrow;
    }
  }

  static String _origManOku(int amount, int style) {
    _checkEnum(style, 2);
    checkLongArg(amount);
    final a = amount.abs();
    if (a >= _kanjiValueLimit) throw rangeError('範囲の外です', NumtextErrorCodes.valueOutOfRange);
    final parts = [
      (a ~/ tenPow(12), '兆'),
      (a ~/ tenPow(8) % tenPow(4), '億'),
      (a ~/ tenPow(4) % tenPow(4), '万'),
      (a % tenPow(4), ''),
    ];
    var s = parts.where((p) => p.$1 != 0).map((p) => _commas('${p.$1}') + p.$2).join();
    if (s == '') s = '0';
    if (style == 1) s += '円';
    return (amount < 0 ? '-' : '') + s;
  }

  /// 金額（円）を千円・万円などの単位にする（結果は小数点以下 [scale] 桁の固定小数）。
  /// unit: 0 円・1 千円・2 万円・3 百万円・4 千万円・5 億円。|amount| ≥ 10^15・結果 ≥ 10^18 は !RANGE。
  static int toUnit(int amount, int unit, int scale, int rounding) {
    try {
      return _origToUnit(amount, unit, scale, rounding);
    } catch (lookErr) {
      lookAt(lookErr, NumtextErrorLook.formatToUnit, [amount, unit, scale, rounding]);
      rethrow;
    }
  }

  static int _origToUnit(int amount, int unit, int scale, int rounding) {
    _checkEnum(unit, 6);
    _checkMode(rounding);
    checkLongArg(amount);
    if (scale < 0 || scale > 9) throw invalid(null, '小数点以下の桁数が 0〜9 の外です', BizcoreErrorCodes.badDigits);
    if (amount.abs() >= _amountLimit) throw rangeError('金額が範囲の外です', NumtextErrorCodes.valueOutOfRange);
    int v;
    try {
      v = muldiv(amount, tenPow(scale), _unitFactor[unit], rounding);
    } on HikariKitError catch (e) {
      if (e.kind == ErrorKind.range) throw rangeError('結果が範囲の外です', NumtextErrorCodes.valueOutOfRange);
      rethrow;
    }
    if (v.abs() >= _fixedLimit) throw rangeError('結果が範囲の外です', NumtextErrorCodes.valueOutOfRange);
    return v;
  }

  /// 単位つきの固定小数（[value]・小数点以下 [scale] 桁）を円にする。toUnit の逆。|value| ≥ 10^18・結果 ≥ 10^15 は !RANGE。
  static int fromUnit(int value, int scale, int unit, int rounding) {
    try {
      return _origFromUnit(value, scale, unit, rounding);
    } catch (lookErr) {
      lookAt(lookErr, NumtextErrorLook.formatFromUnit, [value, scale, unit, rounding]);
      rethrow;
    }
  }

  static int _origFromUnit(int value, int scale, int unit, int rounding) {
    _checkEnum(unit, 6);
    _checkMode(rounding);
    checkLongArg(value);
    if (scale < 0 || scale > 9) throw invalid(null, '小数点以下の桁数が 0〜9 の外です', BizcoreErrorCodes.badDigits);
    if (value.abs() >= _fixedLimit) throw rangeError('値が範囲の外です', NumtextErrorCodes.valueOutOfRange);
    int v;
    try {
      v = muldiv(value, _unitFactor[unit], tenPow(scale), rounding);
    } on HikariKitError catch (e) {
      if (e.kind == ErrorKind.range) throw rangeError('結果が範囲の外です', NumtextErrorCodes.valueOutOfRange);
      rethrow;
    }
    if (v.abs() >= _amountLimit) throw rangeError('結果が範囲の外です', NumtextErrorCodes.valueOutOfRange);
    return v;
  }
}

/// 固定小数。
abstract final class NumtextFixed {
  /// 固定小数の桁数を変える。桁を減らすときだけ端数処理。|value|・結果が 10^18 以上は !RANGE。
  static int rescale(int value, int fromScale, int toScale, int rounding) {
    try {
      return _origRescale(value, fromScale, toScale, rounding);
    } catch (lookErr) {
      lookAt(lookErr, NumtextErrorLook.fixedRescale, [value, fromScale, toScale, rounding]);
      rethrow;
    }
  }

  static int _origRescale(int value, int fromScale, int toScale, int rounding) {
    _checkMode(rounding);
    checkLongArg(value);
    if (fromScale < 0 || fromScale > 18 || toScale < 0 || toScale > 18) {
      throw invalid(null, '小数点以下の桁数が 0〜18 の外です', NumtextErrorCodes.scaleOutOfRange);
    }
    if (value.abs() >= _fixedLimit) throw rangeError('値が範囲の外です', NumtextErrorCodes.valueOutOfRange);
    BigInt v;
    if (toScale >= fromScale) {
      v = BigInt.from(value) * bigTenPow(toScale - fromScale);
    } else {
      v = bigRoundDiv(BigInt.from(value), bigTenPow(fromScale - toScale), rounding);
    }
    if (v.abs() >= BigInt.from(_fixedLimit)) throw rangeError('結果が範囲の外です', NumtextErrorCodes.valueOutOfRange);
    return v.toInt();
  }
}
