// allocate の内部部品: 小数の文字列の読み取り・書き出しと、引数の確かめ（docs/allocate-design.md の 0）。
// 途中の値は 64 ビットを超えるので BigInt で計算する。
import '../bizcore/decimal.dart';
import '../bizcore/errors.dart';
import '../bizcore/num.dart';
import 'error_codes.dart';
import '../bizcore/error_codes.dart';
import '../com_error_codes.dart';

final BigInt amountLimit = bigTenPow(15); // 金額（円）の絶対値はこの値未満
final BigInt fixedLimit = bigTenPow(18); // 固定小数の絶対値はこの値未満
const int listMax = 1000; // 一覧・表の行数の上限

/// 列挙の番号（0〜n−1）。外は !INVALID。
int checkEnum(int v, int n) {
  if (v < 0 || v >= n) throw invalid(null, '番号が不正です', ComErrorCodes.badEnum);
  return v;
}

/// long の一覧の要素の −2^63 は !INVALID
void checkLongs(Iterable<int> xs) {
  for (final x in xs) {
    checkLongArg(x);
  }
}

/// 一覧・表の件数の上限（1000）。超えたら !RANGE。
void needItems(List<Object?> xs) {
  if (xs.length > listMax) throw rangeError('件数が多すぎます（$listMax 件まで）', BizcoreErrorCodes.tooManyItems);
}

/// 小数の文字列 → (符号つきの整数, 小数点以下の桁数)。形の誤りは !INVALID、桁数（先頭の 0 も数える）の上限超過は !RANGE。
(BigInt, int) parseDec(String s, [int maxDigits = 18, int maxFrac = 9]) {
  final (v, frac) = parseDecimalPartsBig(s);
  final digits = s.length - (s.startsWith('-') ? 1 : 0) - (s.contains('.') ? 1 : 0);
  if (frac > maxFrac || digits > maxDigits) throw rangeError('桁数が多すぎます', BizcoreErrorCodes.decimalTooLong);
  return (v, frac);
}

List<(BigInt, int)> parseDecList(List<String> items, [int maxDigits = 18, int maxFrac = 9]) {
  needItems(items);
  return [for (final x in items) parseDec(x, maxDigits, maxFrac)];
}

/// 金額（円）の絶対値が 10^15 未満か。外は !RANGE。
BigInt amountOk(BigInt a) {
  if (a.abs() >= amountLimit) throw rangeError('金額が範囲の外です', AllocateErrorCodes.amountOutOfRange);
  return a;
}

/// 整数 u を 10^scale で割った小数の文字列（|u| は 10^18 未満。外は !RANGE）。
String fmtDecChecked(BigInt u, int scale) {
  if (u.abs() >= fixedLimit) throw rangeError('結果が範囲の外です', AllocateErrorCodes.resultOutOfRange);
  return formatDecimalBig(u, scale);
}

BigInt rd(BigInt n, BigInt d, int mode) => bigRoundDiv(n, d, mode);

BigInt tp(int n) => bigTenPow(n);

/// 結果を int にする（金額の範囲を確かめたあとに使う）
int out(BigInt v) => bigToInt(v);

BigInt sum(Iterable<BigInt> xs) => xs.fold(BigInt.zero, (a, b) => a + b);

BigInt minB(BigInt a, BigInt b) => a < b ? a : b;
BigInt maxB(BigInt a, BigInt b) => a > b ? a : b;
