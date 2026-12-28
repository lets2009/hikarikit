// 小数の一覧・固定小数の計算の部品（stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）。
// 手本は Python 版 hikarikit/bizcore/scaled.py。内部用。
//
// 小数は「整数 ＋ 小数点以下の桁数」で持つ。一覧の中の値は共通の桁数 S にそろえる（絶対値は 10^15 未満なので int に入る）。
// 途中の積・合計は 64 ビットを超えるので BigInt で計算する。答えだけを [ck] で確かめる。
import 'errors.dart';
import 'num.dart';
import 'error_codes.dart';

const int nMax = 100000; // 一覧の長さ・表の行数の上限
const int digTotal = 15; // 小数 1 つの数字の個数の上限
const int digFrac = 9; // 小数点以下の桁数の上限
const int scaledMax = 1000000000000000; // 共通の桁数にそろえた値の絶対値の上限（これ未満）

final RegExp _dec = RegExp(r'^(-?)([0-9]+)(?:\.([0-9]+))?$');

/// 答えの確かめ。|x| が 2^63−1 を超えたら !RANGE（途中の値には使わない）。int にして返す。
int ck(BigInt x) => bigToInt(x);

/// 小数の文字列 → (整数, 小数点以下の桁数)。形の誤りは !INVALID、数字が 15 個・小数が 9 桁を超えれば !RANGE。
(int, int) parseDec(String s) {
  final m = _dec.firstMatch(s);
  if (m == null) throw invalid(null, '小数ではありません', BizcoreErrorCodes.notDecimal);
  final ip = m.group(2)!;
  final fp = m.group(3) ?? '';
  if (ip.length + fp.length > digTotal || fp.length > digFrac) throw rangeError('小数の桁が多すぎます', BizcoreErrorCodes.decimalTooLong);
  final v = int.parse(ip + fp);
  return (m.group(1)!.isNotEmpty ? -v : v, fp.length);
}

/// spec の小数 → (整数, 桁数)。形・桁数の誤りは !INVALID@名前。
(int, int) sDec(Map<String, String> spec, String name) {
  try {
    return parseDec(spec[name]!);
  } on HikariKitError {
    throw invalid(name, '小数の指定が不正です', BizcoreErrorCodes.badDecimalSpec);
  }
}

/// 桁数 sc の整数 m を桁数 S（S >= sc）にそろえる。絶対値が 10^15 以上なら !RANGE。
int rescale(int m, int sc, int S) {
  final k = S - sc;
  final a = m < 0 ? -m : m;
  if (a != 0 && (k >= 15 || a >= tenPow(15 - k))) throw rangeError('値が大きすぎます', BizcoreErrorCodes.valueTooLarge);
  return m * tenPow(k);
}

/// 小数の文字列の一覧 → (共通の桁数にそろえた整数のリスト, S)。空の一覧は ([], 0)。件数が nmax を超えれば !RANGE。
(List<int>, int) parseDlist(List<String> items, [int nmax = nMax]) {
  if (items.isEmpty) return (<int>[], 0);
  final ps = [for (final p in items) parseDec(p)];
  if (ps.length > nmax) throw rangeError('件数が多すぎます', BizcoreErrorCodes.tooManyItems);
  var S = 0;
  for (final p in ps) {
    if (p.$2 > S) S = p.$2;
  }
  return ([for (final p in ps) rescale(p.$1, p.$2, S)], S);
}

/// 桁数 S の整数のリストを桁数 s2（>= S）にそろえる。
List<int> realign(List<int> xs, int S, int s2) => [for (final x in xs) rescale(x, S, s2)];

/// 文字列の一覧の件数を確かめる（nmax を超えたら !RANGE）。
List<T> needList<T>(List<T> items, [int nmax = nMax]) {
  if (items.length > nmax) throw rangeError('件数が多すぎます', BizcoreErrorCodes.tooManyItems);
  return items;
}

/// 表の行数を確かめる（nmax を超えたら !RANGE）。
List<T> needRows<T>(List<T> rows, [int nmax = nMax]) {
  if (rows.length > nmax) throw rangeError('行が多すぎます', BizcoreErrorCodes.tooManyRows);
  return rows;
}

/// (整数, 桁数) → 小数の文字列（桁数どおり。-0 は 0）。
String fmtDec(int m, int sc) => fmtDecB(m.big, sc);

String fmtDecB(BigInt m, int sc) {
  final neg = m.isNegative;
  final a = neg ? -m : m;
  var body = a.toString();
  if (sc > 0) {
    body = body.padLeft(sc + 1, '0');
    body = '${body.substring(0, body.length - sc)}.${body.substring(body.length - sc)}';
  }
  return (neg && a != BigInt.zero) ? '-$body' : body;
}

/// 答えの書き出し。|m| が 2^63−1 を超えたら !RANGE。
String fmtAns(BigInt m, int sc) => fmtDec(ck(m), sc);

/// 端数処理の番号 0〜3（外は !INVALID）。
int pMode(int mode) => checkRoundMode(mode);

/// 小数点以下の桁数 0〜9（外は !INVALID）。
int pDigits(int d) {
  if (d < 0 || d > digFrac) throw invalid(null, '桁数が 0〜9 ではありません', BizcoreErrorCodes.badDigits);
  return d;
}

/// num ÷ den × 10^e（den > 0。e は負でもよい）を端数処理した整数（答えの確かめなし）。
BigInt divRoundNock(BigInt num, BigInt den, int e, int mode) {
  if (e >= 0) return bigRoundDiv(num * bigTenPow(e), den, mode);
  return bigRoundDiv(num, den * bigTenPow(-e), mode);
}

/// num ÷ den × 10^e を端数処理した整数。答えが 64 ビットに入らなければ !RANGE。
int divRound(BigInt num, BigInt den, int e, int mode) => ck(divRoundNock(num, den, e, mode));

/// 値 num ÷ (den × 10^sFrom)（den > 0）を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。
int scaledDiv(BigInt num, BigInt den, int sFrom, int d, int mode) => divRound(num, den, d - sFrom, mode);

/// sqrt(W/D) × 10^e（W >= 0, D > 0, e >= 0）を端数処理した整数。整数の平方根で正確に。
int sqrtRatioRound(BigInt W, BigInt D, int e, int mode) {
  final X = W * bigTenPow(2 * e);
  final r = bigIsqrt(X ~/ D);
  if (mode == 0) return ck(r);
  final exact = r * r * D == X;
  if (mode == 2) return ck(r + (exact ? BigInt.zero : BigInt.one));
  final lhs = BigInt.from(4) * X;
  final t = BigInt.two * r + BigInt.one;
  final rhs = D * t * t;
  bool up;
  if (mode == 1) {
    up = lhs >= rhs;
  } else {
    up = lhs > rhs || (lhs == rhs && r.isOdd);
  }
  return ck(r + (up ? BigInt.one : BigInt.zero));
}

/// 10^k（k は 0〜18。外は !RANGE）。
int pow10(int k) {
  if (k < 0 || k > 18) throw rangeError('桁が大きすぎます', BizcoreErrorCodes.int64Overflow);
  return bigTenPow(k).toInt();
}

BigInt pow10B(int k) {
  if (k < 0 || k > 18) throw rangeError('桁が大きすぎます', BizcoreErrorCodes.int64Overflow);
  return bigTenPow(k);
}

/// 整数の一覧の合計（BigInt。64 ビットを超えてよい）。
BigInt sumB(Iterable<int> xs) {
  var t = BigInt.zero;
  for (final x in xs) {
    t += BigInt.from(x);
  }
  return t;
}

/// int を BigInt にする短い書き方（`x.big`）。
extension ScaledIntBig on int {
  BigInt get big => BigInt.from(this);
}

/// 文字列をコードポイントの順で比べる（Python の `<`。UTF-16 の並びとは、サロゲートの組を含む文字で順が違う）。
int compareCp(String a, String b) {
  final n = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < n; i++) {
    final x = a.codeUnitAt(i), y = b.codeUnitAt(i);
    if (x != y) return _cpWeight(x).compareTo(_cpWeight(y));
  }
  return a.length.compareTo(b.length);
}

int _cpWeight(int u) => (u >= 0xD800 && u <= 0xDFFF) ? u + 0x2000 : (u >= 0xE000 ? u - 0x800 : u);
