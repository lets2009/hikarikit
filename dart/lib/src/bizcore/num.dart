// 整数の部品: 64 ビットの範囲・ASCII の整数の読み取り・端数処理・muldiv（docs/boundary-rules.md §2・§3）。
//
// 端数処理の番号（どのモジュールも同じ）:
//   0 切り捨て・1 四捨五入（半分は 0 から遠い方）・2 切り上げ・3 銀行型（半分は偶数へ）・4 五捨六入（半分は 0 に近い方）。
//   **負の数は 0 を中心に対称**（絶対値で処理して符号を戻す）。
//
// Dart の int はネイティブでは 64 ビット、Web（dart2js）では 53 ビット。64 ビットの定数は書かず、[int64Max] を使う。
// 途中の積が 64 ビット（Web では 53 ビット）を超えうる計算は [muldiv]（BigInt）を通す。多倍長は BigInt（小さな多倍長の部品の代わり）。
import 'errors.dart';
import 'error_codes.dart';
import '../com_error_codes.dart';

/// Web（dart2js。int が 53 ビットの JavaScript の数）で動いているか。
final bool isWeb = identical(0, 0.0);

/// 扱える整数の最大（ネイティブは 2^63−1、Web は 2^53−1）。リテラルは dart2js でコンパイルできないので BigInt から作る。
final int int64Max = isWeb ? 9007199254740991 : BigInt.parse('9223372036854775807').toInt();

/// 64 ビットの最小値（ネイティブの int）。Web では表せない値なので到達しない。
final int int64Min = isWeb ? -9007199254740992 : BigInt.parse('-9223372036854775808').toInt();

final BigInt bigInt64Max = BigInt.parse('9223372036854775807');
final BigInt _bigPlatformMax = BigInt.from(int64Max);

const int int32Max = 2147483647;
const int int32Min = -2147483648;

const int roundDown = 0;
const int halfUp = 1;
const int roundUp = 2;
const int halfEven = 3;
const int halfDown = 4;

/// 掛け算の結果が 53 ビットに必ず収まる大きさ（|x| < 94,906,265）
const int _safeFactor = 94906265;

/// 10 の n 乗（n は 0〜18。ネイティブでも 10^18 まで）
int tenPow(int n) {
  var v = 1;
  for (var i = 0; i < n; i++) {
    v *= 10;
  }
  return v;
}

/// 10 の n 乗（BigInt。上限なし）
BigInt bigTenPow(int n) => BigInt.from(10).pow(n);

/// 切り下げの割り算（Python の `//`）。b は 0 でない
int fdiv(int a, int b) {
  final q = a ~/ b;
  return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q;
}

/// 割る数と同じ符号の余り（Python の `%`）
int fmod(int a, int b) {
  final r = a.remainder(b);
  return (r != 0 && (r < 0) != (b < 0)) ? r + b : r;
}

/// 空でなく、ASCII の 0〜9 だけか（全角数字・ほかの文字の数字は数字としない）
bool isAsciiDigits(String s) {
  if (s.isEmpty) return false;
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c < 0x30 || c > 0x39) return false;
  }
  return true;
}

/// コードポイントの並びが、空でなく ASCII の 0〜9 だけか（[from, to)）
bool isAsciiDigitsR(List<int> s, int from, int to) {
  if (to <= from) return false;
  for (var i = from; i < to; i++) {
    if (s[i] < 0x30 || s[i] > 0x39) return false;
  }
  return true;
}

/// ASCII の数字の並び（[from, to)）の値（9〜18 桁まで。呼び側が数字と桁数を確かめてから）
int digitsValue(List<int> s, int from, int to) {
  var v = 0;
  for (var i = from; i < to; i++) {
    v = v * 10 + (s[i] - 0x30);
  }
  return v;
}

/// BigInt を int にする。|v| が上限（2^63−1。Web は 2^53−1）を超えたら !RANGE（または [error]）。
int bigToInt(BigInt v, [Object? error]) {
  if (v > _bigPlatformMax || v < -_bigPlatformMax) {
    throw error ?? rangeError('64 ビットの整数に入りません', BizcoreErrorCodes.int64Overflow);
  }
  return v.toInt();
}

/// long の引数の −2^63 はどの関数でも受けない（!INVALID。docs/boundary-rules.md §3.1）。
int checkLongArg(int x) {
  if (!isWeb && x == int64Min) throw invalid(null, '64 ビットの最小値は受けません', ComErrorCodes.int64Min);
  return x;
}

/// 端数処理の番号が 0〜3（allowHalfDown なら 0〜4）でなければ !INVALID。
int checkRoundMode(int mode, [bool allowHalfDown = false]) {
  if (mode < 0 || mode > (allowHalfDown ? 4 : 3)) throw invalid(null, '端数処理の番号が不正です', ComErrorCodes.badEnum);
  return mode;
}

/// n ÷ d（d > 0）を端数処理した整数（BigInt）。負の n は絶対値で処理して符号を戻す（0 を中心に対称）。
BigInt bigRoundDiv(BigInt n, BigInt d, int mode) {
  if (d <= BigInt.zero) throw invalid(null, '割る数が 0 以下です', BizcoreErrorCodes.badDivisor);
  if (mode < 0 || mode > 4) throw invalid(null, '端数処理の番号が不正です', ComErrorCodes.badEnum);
  final a = n.abs();
  final q = a ~/ d;
  final r = a.remainder(d);
  bool up;
  if (r == BigInt.zero || mode == roundDown) {
    up = false;
  } else if (mode == roundUp) {
    up = true;
  } else {
    final twice = r * BigInt.two;
    if (twice != d) {
      up = twice > d;
    } else if (mode == halfUp) {
      up = true;
    } else if (mode == halfEven) {
      up = q.isOdd;
    } else {
      up = false;
    }
  }
  final v = up ? q + BigInt.one : q;
  return n.isNegative ? -v : v;
}

/// n ÷ d（d > 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す（0 を中心に対称）。
int roundDiv(int n, int d, int mode) {
  if (d <= 0) throw invalid(null, '割る数が 0 以下です', BizcoreErrorCodes.badDivisor);
  if (mode < 0 || mode > 4) throw invalid(null, '端数処理の番号が不正です', ComErrorCodes.badEnum);
  if (n == int64Min && !isWeb) return bigRoundDiv(BigInt.from(n), BigInt.from(d), mode).toInt();
  final a = n < 0 ? -n : n;
  final q = a ~/ d;
  final r = a - q * d;
  bool up;
  if (r == 0 || mode == roundDown) {
    up = false;
  } else if (mode == roundUp) {
    up = true;
  } else {
    // 2r と d の比べ: 2r が溢れないよう r と d - r で比べる
    final rest = d - r;
    if (r != rest) {
      up = r > rest;
    } else if (mode == halfUp) {
      up = true;
    } else if (mode == halfEven) {
      up = q.isOdd;
    } else {
      up = false;
    }
  }
  final v = up ? q + 1 : q;
  return n < 0 ? -v : v;
}

/// a × b ÷ c（c > 0）を端数処理した整数。答えの絶対値が [limit]（既定は [int64Max]）を超えたら !RANGE。
/// 途中の積は BigInt で計算する（答えが入るなら正しい答えを返す）。
int muldiv(int a, int b, int c, int mode, [int? limit]) {
  final lim = limit ?? int64Max;
  if (c <= 0) throw invalid(null, '割る数が 0 以下です', BizcoreErrorCodes.badDivisor);
  if (mode < 0 || mode > 4) throw invalid(null, '端数処理の番号が不正です', ComErrorCodes.badEnum);
  int v;
  if (a > -_safeFactor && a < _safeFactor && b > -_safeFactor && b < _safeFactor) {
    v = roundDiv(a * b, c, mode);
  } else {
    final r = bigRoundDiv(BigInt.from(a) * BigInt.from(b), BigInt.from(c), mode);
    if (r > BigInt.from(lim) || r < -BigInt.from(lim)) throw rangeError('答えが範囲に入りません', BizcoreErrorCodes.answerOutOfRange);
    v = r.toInt();
  }
  if (v > lim || v < -lim) throw rangeError('答えが範囲に入りません', BizcoreErrorCodes.answerOutOfRange);
  return v;
}

/// n（0 以上）の平方根の整数部（ニュートン法。浮動小数点を使わない）
BigInt bigIsqrt(BigInt n) {
  if (n.isNegative) throw invalid(null, '負の数の平方根です', BizcoreErrorCodes.negativeSqrt);
  if (n == BigInt.zero) return BigInt.zero;
  var x = BigInt.one << ((n.bitLength + 1) ~/ 2);
  while (true) {
    final y = (x + n ~/ x) >> 1;
    if (y >= x) return x;
    x = y;
  }
}

/// int 版の平方根の整数部
int isqrt(int n) => bigIsqrt(BigInt.from(n)).toInt();

/// 文字列の中の整数（spec・表の欄など）。形は `-?[0-9]+`（ASCII だけ。`+`・空白・全角は不可）で 18 桁まで。
/// 形の誤り・18 桁を超える・[lo] 未満は !INVALID@where。[hi] を超えると !INVALID@where（[rangeIsError] なら !RANGE）。
int parseAsciiInt(String s, {int? lo, int? hi, String? where, bool rangeIsError = false}) {
  final neg = s.startsWith('-');
  final body = neg ? s.substring(1) : s;
  if (!isAsciiDigits(body) || body.length > 18) throw invalid(where, '整数ではありません', BizcoreErrorCodes.notInteger);
  // 18 桁は 10^18 − 1 まで。ネイティブの int に入る。Web では 2^53 を超える値は範囲外
  final b = BigInt.parse(s);
  if (b > _bigPlatformMax || b < -_bigPlatformMax) throw rangeError('範囲の外です', BizcoreErrorCodes.integerTooLarge);
  final v = b.toInt();
  if (lo != null && v < lo) throw invalid(where, '範囲の外です', BizcoreErrorCodes.integerNotAllowed);
  if (hi != null && v > hi) {
    if (rangeIsError) throw rangeError('範囲の外です', BizcoreErrorCodes.integerTooLarge);
    throw invalid(where, '範囲の外です', BizcoreErrorCodes.integerNotAllowed);
  }
  return v;
}
