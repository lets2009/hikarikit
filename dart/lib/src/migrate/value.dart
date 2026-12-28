// 項目の値の変換: 空・真偽・数のゆれの読み取り、桁数・文字数・型の範囲への収め方、文字列の切り出し（仕様は docs/migrate.md）。
import '../bizcore/errors.dart';
import '../bizcore/num.dart';
import '../bizcore/table.dart';
import 'migrate_core.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';

void _needMode4(int m) {
  if (m < 0 || m > 3) throw invalid(null, '不正な値です', ComErrorCodes.badEnum);
}

/// 項目の値 1 つの変換（関数 id `migrate.value.*`）。
abstract final class MigrateValue {
  /// 空のゆれ（空・NULL・-・n/a など）かどうか調べる
  static bool isBlankText(String t) => isBlank(t);

  /// 真偽のゆれ（1・Y・有・○ など）を真偽にする（空は null）
  static bool? parseBoolText(String t) => parseBool(t);

  /// 数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする
  static String parseNumber(String t, int mode) {
    if (mode < 0 || mode > 2) throw invalid(null, '不正な値です', ComErrorCodes.badEnum);
    final (v, s) = readNumber(t, mode);
    return fmtDec(v, s);
  }

  /// 小数点以下の桁数をそろえる（端数処理を選ぶ）
  static String setScale(String t, int scale, int mode) {
    if (scale < 0 || scale > 18) throw invalid(null, '不正な値です', MigrateErrorCodes.badArgument);
    _needMode4(mode);
    final (v, s) = readNumber(t, 0);
    final r = rescale(v, s, scale, mode);
    if (ndigits(r) > maxDigits) throw rangeError('範囲の外です', MigrateErrorCodes.numberTooLong);
    return fmtDec(r, scale);
  }

  /// DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り）
  static String fitDecimal(String t, int prec, int scale, int mode) {
    if (prec < 1 || prec > maxDigits || scale < 0 || scale > prec) throw invalid(null, '不正な値です', MigrateErrorCodes.badArgument);
    _needMode4(mode);
    final (v, s) = readNumber(t, 0);
    final r = rescale(v, s, scale, mode);
    // 整数部の桁数（整数部が 0 なら 0 桁）が prec − scale を超えたら範囲外
    final ip = r.abs() ~/ bigTenPow(scale);
    if ((ip == BigInt.zero ? 0 : ip.toString().length) > prec - scale) throw rangeError('範囲の外です', MigrateErrorCodes.decimalOverflow);
    return fmtDec(r, scale);
  }

  /// 整数の型（8・16・32・64 ビット）に収まるか確かめる
  static String fitInt(String t, int bits, bool signed) {
    if (bits != 8 && bits != 16 && bits != 32 && bits != 64) throw invalid(null, '不正な値です', ComErrorCodes.badEnum);
    final (v, _) = readNumber(t, 1);
    final one = BigInt.one;
    final lo = signed ? -(one << (bits - 1)) : BigInt.zero;
    final hi = signed ? (one << (bits - 1)) - one : (one << bits) - one;
    if (v < lo || v > hi) throw rangeError('範囲の外です', MigrateErrorCodes.intOverflow);
    return v.toString();
  }

  /// 文字列の長さを数える（文字数・CP932 のバイト数・UTF-8 のバイト数）
  static int length(String t, int unit) {
    if (unit < 0 || unit > 2) throw invalid(null, '不正な値です', ComErrorCodes.badEnum);
    surrogateFree(t);
    return textLength(t, unit);
  }

  /// 文字列を上限の長さに切る／誤りにする
  static String fitText(String t, int mx, int unit, int mode) {
    if (mx < 1) throw invalid(null, '不正な値です', MigrateErrorCodes.badArgument);
    if (mx > maxLen) throw rangeError('範囲の外です', MigrateErrorCodes.valueTooLarge);
    if (unit < 0 || unit > 2 || (mode != 0 && mode != 1)) throw invalid(null, '不正な値です', ComErrorCodes.badEnum);
    surrogateFree(t);
    final r = cps(t);
    final lens = [for (final c in r) charLen(c, unit)]; // CP932 で表せない文字があれば、長さの判定より先に !INVALID
    var total = 0, k = 0;
    while (k < r.length && total + lens[k] <= mx) {
      total += lens[k];
      k++;
    }
    if (k < r.length && mode == 1) throw rangeError('範囲の外です', MigrateErrorCodes.textTooLong);
    return fromCps(r.sublist(0, k));
  }

  /// 決まった幅まで詰める（ゼロ埋めなど）
  static String pad(String t, int w, String fill, int side) {
    if (w < 0) throw invalid(null, '不正な値です', MigrateErrorCodes.badArgument);
    if (w > maxLen) throw rangeError('範囲の外です', MigrateErrorCodes.valueTooLarge);
    if (cps(fill).length != 1 || (side != 0 && side != 1)) throw invalid(null, '不正な値です', MigrateErrorCodes.badArgument);
    final n = cps(t).length;
    if (n >= w) return t;
    final f = fill * (w - n);
    return side == 0 ? f + t : t + f;
  }

  /// 文字列を切り出す（1 始まり・文字単位）
  static String substr(String t, int start, int ln) {
    if (start < 1 || ln < 0) throw invalid(null, '不正な値です', MigrateErrorCodes.badArgument);
    if (start > maxLen || ln > maxLen) throw rangeError('範囲の外です', MigrateErrorCodes.valueTooLarge);
    final r = cps(t);
    final a = start - 1;
    if (a >= r.length) return '';
    final b = a + ln;
    return fromCps(r.sublist(a, b > r.length ? r.length : b));
  }

  /// 区切り文字で分けて n 番目を取る
  static String splitPart(String t, String delim, int idx) {
    if (delim == '' || idx < 1) throw invalid(null, '不正な値です', MigrateErrorCodes.badArgument);
    if (idx > maxLen) throw rangeError('範囲の外です', MigrateErrorCodes.valueTooLarge);
    final parts = t.split(delim);
    return idx <= parts.length ? parts[idx - 1] : '';
  }
}
