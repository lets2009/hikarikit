// 小数の文字列（`12.345`・`-0.5`）の読み書き。値は 10^scale 倍の整数で持つ（浮動小数点を使わない）。
//
// 書き方は `-?[0-9]+(\.[0-9]+)?`（ASCII の数字だけ。`+`・`.5`・`5.`・指数・全角・桁区切りは不可）。
import 'errors.dart';
import 'num.dart';
import 'error_codes.dart';

/// 小数の形を分けた結果（符号・整数部・小数部）。形が合わなければ null。
(bool, String, String)? _split(String s) {
  var i = 0;
  var neg = false;
  if (s.isNotEmpty && s.codeUnitAt(0) == 0x2D) {
    neg = true;
    i = 1;
  }
  var j = i;
  while (j < s.length && s.codeUnitAt(j) >= 0x30 && s.codeUnitAt(j) <= 0x39) {
    j++;
  }
  if (j == i) return null;
  final ip = s.substring(i, j);
  if (j == s.length) return (neg, ip, '');
  if (s.codeUnitAt(j) != 0x2E) return null;
  final fp = s.substring(j + 1);
  if (!isAsciiDigits(fp)) return null;
  return (neg, ip, fp);
}

/// 小数の文字列 → (符号つきの整数（BigInt）, 小数点以下の桁数)。`-1.50` → (-150, 2)。形の誤りは !INVALID@where。
(BigInt, int) parseDecimalPartsBig(String s, [String? where]) {
  final p = _split(s);
  if (p == null) throw invalid(where, '小数ではありません', BizcoreErrorCodes.notDecimal);
  final v = BigInt.parse(p.$2 + p.$3);
  return (p.$1 ? -v : v, p.$3.length);
}

/// 小数の文字列を 10^scale 倍の整数（BigInt）にする。形の誤り・負（[allowNeg] でないとき）・小数点以下が scale 桁を超える・
/// 整数部（先頭の 0 を除く）が [maxIntDigits] 桁を超えるときは !INVALID@where。
BigInt parseDecimalBig(String s, int scale, {bool allowNeg = false, String? where, int? maxIntDigits}) {
  final p = _split(s);
  if (p == null || (p.$1 && !allowNeg)) throw invalid(where, '小数ではありません', BizcoreErrorCodes.notDecimal);
  final ip = p.$2, fp = p.$3;
  if (fp.length > scale) throw invalid(where, '小数点以下の桁が多すぎます', BizcoreErrorCodes.tooManyDecimals);
  if (maxIntDigits != null && ip.replaceFirst(RegExp(r'^0+'), '').length > maxIntDigits) {
    throw invalid(where, '桁が多すぎます', BizcoreErrorCodes.tooManyIntDigits);
  }
  final v = BigInt.parse(ip + fp.padRight(scale, '0'));
  return p.$1 ? -v : v;
}

/// 小数の文字列を 10^scale 倍の整数にする（[parseDecimalBig] と同じ検査。値が int に入らないときは !RANGE）。
int parseDecimal(String s, int scale, {bool allowNeg = false, String? where, int? maxIntDigits}) =>
    bigToInt(parseDecimalBig(s, scale, allowNeg: allowNeg, where: where, maxIntDigits: maxIntDigits));

/// すぐあとで上限と比べる値の読み取り。負は受けない。int に入らない値は int の上限にして返す
/// （64 ビットのあふれではなく、呼ぶ側の範囲の外のエラーにするため。上限はどれも int の上限より小さいこと）。
int parseDecimalSat(String s, int scale, {String? where}) {
  final v = parseDecimalBig(s, scale, where: where);
  return v > BigInt.from(int64Max) ? int64Max : v.toInt();
}

/// 10^scale 倍の整数 v を小数の文字列にする（`formatDecimal(-150, 2)` → `-1.50`）。
/// [trim] なら小数点以下の末尾の 0（と小数点）を省く。0 は符号を付けない。
String formatDecimal(int v, int scale, [bool trim = false]) => formatDecimalBig(BigInt.from(v), scale, trim);

/// [formatDecimal] の BigInt 版
String formatDecimalBig(BigInt v, int scale, [bool trim = false]) {
  final neg = v.isNegative;
  final a = v.abs();
  String s;
  if (scale <= 0) {
    s = a.toString();
  } else {
    final p = bigTenPow(scale);
    final ip = a ~/ p;
    var f = (a - ip * p).toString().padLeft(scale, '0');
    if (trim) f = f.replaceFirst(RegExp(r'0+$'), '');
    s = ip.toString() + (f.isNotEmpty ? '.$f' : '');
  }
  return neg && a != BigInt.zero ? '-$s' : s;
}
