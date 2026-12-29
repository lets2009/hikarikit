import 'hikarikit_money_exception.dart';
import 'safe_math.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 数を漢数字・大字で書く。0 以上 1 京（10^16）未満。
///
/// - 漢数字: 12345 → 一万二千三百四十五（十・百・千の前の 一 は書かない。万・億・兆の前は書く）
/// - 大字: 12345 → 壱万弐千参百四拾五（壱 弐 参 拾 を使い、十・百・千の前の 1 も書く。書き換えを防ぐため）
///
/// Web（int が 53 ビット）では 9,007,199,254,740,991 を超える値は int で表せないため、
/// それより大きい金額は BigInt 版（[toKanjiBig] など）に渡す。
abstract final class KanjiNumbers {
  static const String _digits = '〇一二三四五六七八九';
  static const List<String> _groupUnits = ['', '万', '億', '兆'];
  static final BigInt _max = BigInt.from(10000000000000000);
  static final BigInt _man = BigInt.from(10000);

  /// 漢数字。0 は「零」
  static String toKanji(int n) {
    try {
      return _origToKanji(n);
    } catch (lookErr) {
      lookAt(lookErr, MoneyErrorLook.kanjiNumbersToKanji, [n]);
      rethrow;
    }
  }

  static String _origToKanji(int n) => _build(BigInt.from(n), false);

  /// 大字（壱 弐 参 拾）。0 は「零」
  static String toDaiji(int n) {
    try {
      return _origToDaiji(n);
    } catch (lookErr) {
      lookAt(lookErr, MoneyErrorLook.kanjiNumbersToDaiji, [n]);
      rethrow;
    }
  }

  static String _origToDaiji(int n) => _build(BigInt.from(n), true);

  /// 領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上）
  static String receiptAmount(int n) {
    try {
      return _origReceiptAmount(n);
    } catch (lookErr) {
      lookAt(lookErr, MoneyErrorLook.kanjiNumbersReceiptAmount, [n]);
      rethrow;
    }
  }

  static String _origReceiptAmount(int n) => receiptAmountBig(BigInt.from(n));

  /// 3 桁区切り（-1234567 → -1,234,567）
  /// −(2^63−1)〜2^63−1（−2^63 は範囲外）
  static String withCommas(int n) {
    try {
      return _origWithCommas(n);
    } catch (lookErr) {
      lookAt(lookErr, MoneyErrorLook.kanjiNumbersWithCommas, [n]);
      rethrow;
    }
  }

  static String _origWithCommas(int n) {
    if (isLongMin(n)) throw HikariKitMoneyException('範囲外です: $n', ComErrorCodes.int64Min);
    return withCommasBig(BigInt.from(n));
  }

  /// [toKanji] の BigInt 版
  static String toKanjiBig(BigInt n) => _build(n, false);

  /// [toDaiji] の BigInt 版
  static String toDaijiBig(BigInt n) => _build(n, true);

  /// [receiptAmount] の BigInt 版
  static String receiptAmountBig(BigInt n) {
    if (n <= BigInt.zero || n >= _max) {
      throw HikariKitMoneyException('金額が範囲外です（1 以上 1 京未満）', MoneyErrorCodes.receiptAmountOutOfRange);
    }
    return '金${toDaijiBig(n)}円也';
  }

  /// [withCommas] の BigInt 版
  static String withCommasBig(BigInt n) {
    final s = n.abs().toString();
    final out = StringBuffer();
    final first = s.length % 3 == 0 ? 3 : s.length % 3;
    out.write(s.substring(0, first));
    for (var i = first; i < s.length; i += 3) {
      out
        ..write(',')
        ..write(s.substring(i, i + 3));
    }
    return '${n.isNegative ? '-' : ''}$out';
  }

  static String _build(BigInt n, bool daiji) {
    if (n.isNegative || n >= _max) {
      throw HikariKitMoneyException('範囲外です（0 以上 1 京未満）', MoneyErrorCodes.kanjiOutOfRange);
    }
    if (n == BigInt.zero) return '零';
    // 4 桁ごとの組（下から）
    final groups = <int>[];
    var rest = n;
    for (var i = 0; i < 4; i++) {
      groups.add((rest % _man).toInt());
      rest = rest ~/ _man;
    }
    final sb = StringBuffer();
    const vals = [1000, 100, 10, 1];
    const units = ['千', '百', '十', ''];
    for (var gi = 3; gi >= 0; gi--) {
      final g = groups[gi];
      if (g == 0) continue;
      for (var k = 0; k < 4; k++) {
        final d = g ~/ vals[k] % 10;
        if (d == 0) continue;
        if (!(d == 1 && k < 3 && !daiji)) sb.write(_digit(d, daiji));
        sb.write(daiji && k == 2 ? '拾' : units[k]);
      }
      sb.write(_groupUnits[gi]);
    }
    return sb.toString();
  }

  static String _digit(int d, bool daiji) {
    if (daiji) {
      switch (d) {
        case 1:
          return '壱';
        case 2:
          return '弐';
        case 3:
          return '参';
      }
    }
    return _digits[d];
  }
}
