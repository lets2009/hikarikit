import 'rounding.dart';
import 'safe_math.dart';
import 'hikarikit_money_exception.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 消費税と端数処理。すべて整数（円）で計算し、浮動小数点は使わない。
///
/// 金額の絶対値は 1,000 兆円未満（10^15 未満）、税率は 0〜100（%）の整数。
/// 範囲外は [HikariKitMoneyException]。
///
/// 金額 × 税率の積は 10^17 に達し、Web（int が 53 ビット）ではあふれるため、
/// 積を取る部分は BigInt で計算する。ネイティブでも Web でも同じ結果になる。
abstract final class Tax {
  /// 扱う金額の絶対値の上限（この値未満）
  static const int limit = 1000000000000000;

  static final BigInt _limitBig = BigInt.from(limit);

  /// numerator / denominator を端数処理して整数にする（denominator は正）
  static int round(int numerator, int denominator, Rounding mode) {
    try {
      return _origRound(numerator, denominator, mode);
    } catch (lookErr) {
      lookAt(lookErr, MoneyErrorLook.taxRound, [numerator, denominator, mode.code]);
      rethrow;
    }
  }

  static int _origRound(int numerator, int denominator, Rounding mode) {
    // 割る数の検査を先に（Python 版と同じ順）
    if (denominator <= 0) {
      throw HikariKitMoneyException('割る数は正にしてください', MoneyErrorCodes.denominatorNotPositive);
    }
    // 64 ビットの最小値は符号を変えられない（多くの言語であふれる）。整数の引数は ±(2^63−1) まで
    if (isLongMin(numerator)) {
      throw HikariKitMoneyException('範囲外です: $numerator', ComErrorCodes.int64Min);
    }
    return _roundBig(BigInt.from(numerator), BigInt.from(denominator), mode).toInt();
  }

  /// [round] の BigInt 版（積があふれうる計算の内部用）
  static BigInt _roundBig(BigInt numerator, BigInt denominator, Rounding mode) {
    if (denominator <= BigInt.zero) {
      throw HikariKitMoneyException('割る数は正にしてください', MoneyErrorCodes.denominatorNotPositive);
    }
    final a = numerator.abs();
    final q = a ~/ denominator;
    final r = a % denominator;
    final rest = denominator - r;
    final bool up;
    switch (mode) {
      case Rounding.down:
        up = false;
      case Rounding.up:
        up = r > BigInt.zero;
      case Rounding.halfUp:
        up = r >= rest; // 2r >= d
      case Rounding.halfEven:
        up = r > rest || (r == rest && q.isOdd);
    }
    final v = up ? q + BigInt.one : q;
    return numerator.isNegative ? -v : v;
  }

  /// 税抜金額の消費税（外税）。税込は net ＋ 戻り値
  static int taxOfNet(int net, int rate, Rounding mode) {
    try {
      return _origTaxOfNet(net, rate, mode);
    } catch (lookErr) {
      lookAt(lookErr, MoneyErrorLook.taxTaxOfNet, [net, rate, mode.code]);
      rethrow;
    }
  }

  static int _origTaxOfNet(int net, int rate, Rounding mode) {
    _checkAmount(net);
    _checkRate(rate);
    return _roundBig(BigInt.from(net) * BigInt.from(rate), BigInt.from(100), mode).toInt();
  }

  /// 税抜 → 税込
  static int grossOfNet(int net, int rate, Rounding mode) {
    try {
      return _origGrossOfNet(net, rate, mode);
    } catch (lookErr) {
      lookAt(lookErr, MoneyErrorLook.taxGrossOfNet, [net, rate, mode.code]);
      rethrow;
    }
  }

  static int _origGrossOfNet(int net, int rate, Rounding mode) => net + taxOfNet(net, rate, mode);

  /// 税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値
  static int taxInGross(int gross, int rate, Rounding mode) {
    try {
      return _origTaxInGross(gross, rate, mode);
    } catch (lookErr) {
      lookAt(lookErr, MoneyErrorLook.taxTaxInGross, [gross, rate, mode.code]);
      rethrow;
    }
  }

  static int _origTaxInGross(int gross, int rate, Rounding mode) {
    _checkAmount(gross);
    _checkRate(rate);
    return _roundBig(BigInt.from(gross) * BigInt.from(rate), BigInt.from(100 + rate), mode)
        .toInt();
  }

  /// 税込 → 税抜
  static int netOfGross(int gross, int rate, Rounding mode) {
    try {
      return _origNetOfGross(gross, rate, mode);
    } catch (lookErr) {
      lookAt(lookErr, MoneyErrorLook.taxNetOfGross, [gross, rate, mode.code]);
      rethrow;
    }
  }

  static int _origNetOfGross(int gross, int rate, Rounding mode) =>
      gross - taxInGross(gross, rate, mode);

  /// インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
  ///
  /// [inclusive] が true なら明細の金額は税込、false なら税抜。
  /// 戻り値は税率の大きい順の合計（10% → 8% → …）。
  /// 合計は BigInt で足すので、明細が何行でもあふれない（税率ごとの合計が 1,000 兆円以上なら例外）。
  static List<InvoiceTotal> invoice(List<InvoiceLine> lines, bool inclusive, Rounding mode) {
    try {
      return _origInvoice(lines, inclusive, mode);
    } catch (lookErr) {
      lookAt(lookErr, MoneyErrorLook.taxInvoice, [lines, null, mode.code]);
      rethrow;
    }
  }

  static List<InvoiceTotal> _origInvoice(List<InvoiceLine> lines, bool inclusive, Rounding mode) {
    final totals = <int, BigInt>{};
    for (final l in lines) {
      _checkAmount(l.amount);
      _checkRate(l.rate);
      totals[l.rate] = (totals[l.rate] ?? BigInt.zero) + BigInt.from(l.amount);
    }
    final rates = totals.keys.toList()..sort((a, b) => b.compareTo(a));
    final out = <InvoiceTotal>[];
    for (final rate in rates) {
      final big = totals[rate]!;
      if (big.abs() >= _limitBig) {
        throw HikariKitMoneyException('税率ごとの合計が範囲外です（絶対値 1,000 兆円未満）', MoneyErrorCodes.amountOutOfRange);
      }
      final t = big.toInt();
      if (inclusive) {
        final tax = taxInGross(t, rate, mode);
        out.add(InvoiceTotal(rate, t - tax, tax, t));
      } else {
        final tax = taxOfNet(t, rate, mode);
        out.add(InvoiceTotal(rate, t, tax, t + tax));
      }
    }
    return out;
  }

  static void _checkAmount(int a) {
    if (a <= -limit || a >= limit) {
      throw HikariKitMoneyException('金額が範囲外です（絶対値 1,000 兆円未満）', MoneyErrorCodes.amountOutOfRange);
    }
  }

  static void _checkRate(int rate) {
    if (rate < 0 || rate > 100) {
      throw HikariKitMoneyException('税率が範囲外です（0〜100）', MoneyErrorCodes.rateOutOfRange);
    }
  }
}

/// インボイスの明細 1 行（税率と金額）
class InvoiceLine {
  /// 税率（%）
  final int rate;

  /// 金額
  final int amount;

  /// 明細を作る
  const InvoiceLine(this.rate, this.amount);
}

/// インボイスの税率ごとの合計
class InvoiceTotal {
  /// 税率（%）
  final int rate;

  /// 税抜の合計
  final int net;

  /// 消費税
  final int tax;

  /// 税込の合計
  final int gross;

  /// 合計を作る
  const InvoiceTotal(this.rate, this.net, this.tax, this.gross);
}
