/// 掛け算の途中で 2^53 を超えうる計算を、Web（dart2js・int は 53 ビット）でも
/// ネイティブでも同じ結果にするための内部の道具。ライブラリの外には公開しない。
library;

/// Web（dart2js・int が 53 ビットの JavaScript の数）で動いているか。
final bool isWeb = identical(0, 0.0);

/// 64 ビットの最小値（−2^63）か。リテラルは dart2js でコンパイルできないので BigInt で比べる。
bool isLongMin(int n) => BigInt.from(n) == -(BigInt.one << 63);

/// a × m ÷ d（a は 0 以上、m・d は小さな正の整数）を切り捨てで返す。
/// a を d で割った商と余りに分けて計算するので、a × m の積を作らず、途中であふれない。
/// 結果が 2^53 未満に収まるときに限り Web でも正確。
int mulDivFloor(int a, int m, int d) => (a ~/ d) * m + (a % d) * m ~/ d;

/// BigInt の結果が 64 ビットの符号付き整数（±(2^63−1)）に入るなら int にして返し、入らなければ null。
/// 境目の決まり（docs/boundary-rules.md の 3.3）: 答えが 64 ビットに入るなら正しく返す。
/// ネイティブの int は 64 ビットなのでそのまま表せる。Web（int が 53 ビット）では 2^53 を超える答えは
/// 丸めずに null（＝範囲外のエラー）にする。
int? bigToLong(BigInt v) {
  final limit = BigInt.parse(isWeb ? '9007199254740991' : '9223372036854775807');
  if (v > limit || v < -limit) return null;
  return v.toInt();
}
