// 単価×数量・掛け率・値引き・利益率と値入率・原価から売価（allocate.price）。
// 小数の文字列は全体 18 桁・小数点以下 9 桁まで（超えたら !RANGE。形の誤りは !INVALID）。端数処理は一度だけ（結果を分数にしてから丸める）。
import '../bizcore/errors.dart';
import '../bizcore/num.dart';
import 'allocate_dec.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 単価・掛け率・値引き・利益率・値入率。金額は整数（円）。
abstract final class AllocatePrice {
  /// 単価（小数の文字列）× 数量（小数の文字列）= 金額（円）。どちらも負でよい。|結果| ≥ 10^15 は !RANGE。
  static int lineTotal(String unitPrice, String quantity, int rounding) {
    try {
      return _origLineTotal(unitPrice, quantity, rounding);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.priceLineTotal, [unitPrice, quantity, rounding]);
      rethrow;
    }
  }

  static int _origLineTotal(String unitPrice, String quantity, int rounding) {
    checkEnum(rounding, 4);
    final (p, sp) = parseDec(unitPrice);
    final (q, sq) = parseDec(quantity);
    return out(amountOk(rd(p * q, tp(sp + sq), rounding)));
  }

  /// 金額 × 掛け率（%の小数。7 掛けは `70`）。rate は 0 以上（100 を超えてよい）、負は !INVALID。金額・結果は 10^15 未満。
  static int applyRate(int amount, String rate, int rounding) {
    try {
      return _origApplyRate(amount, rate, rounding);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.priceApplyRate, [amount, rate, rounding]);
      rethrow;
    }
  }

  static int _origApplyRate(int amount, String rate, int rounding) {
    checkEnum(rounding, 4);
    checkLongArg(amount);
    final (r, s) = parseDec(rate);
    if (r.isNegative) throw invalid(null, '掛け率が負です', AllocateErrorCodes.negativeValue);
    final a = amountOk(BigInt.from(amount));
    return out(amountOk(rd(a * r, BigInt.from(100) * tp(s), rounding)));
  }

  /// 値引き後の金額。kind 0 率: 値引き額 = 金額 × 率 ÷ 100 を rounding で丸める（率は 0〜100）。
  /// kind 1 額: value は整数（小数点なし）で 0〜金額。金額が負・範囲外の値は !INVALID。
  static int discount(int amount, int kind, String value, int rounding) {
    try {
      return _origDiscount(amount, kind, value, rounding);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.priceDiscount, [amount, kind, value, rounding]);
      rethrow;
    }
  }

  static int _origDiscount(int amount, int kind, String value, int rounding) {
    checkEnum(kind, 2);
    checkEnum(rounding, 4);
    checkLongArg(amount);
    final (v, s) = parseDec(value);
    final a = BigInt.from(amount);
    if (a.isNegative || v.isNegative) throw invalid(null, '金額・値が負です', AllocateErrorCodes.negativeValue);
    BigInt? d;
    if (kind == 0) {
      if (v > BigInt.from(100) * tp(s)) throw invalid(null, '率が 100 を超えています', AllocateErrorCodes.discountRateOver100);
    } else {
      if (s != 0 || v > a) throw invalid(null, '値引きの額が不正です', AllocateErrorCodes.discountAmountInvalid);
      d = v;
    }
    amountOk(a);
    d ??= rd(a * v, BigInt.from(100) * tp(s), rounding);
    return out(a - d);
  }

  /// 利益率（%）→ 値入率（%）。`値入率 = 利益率 ÷ (100 − 利益率) × 100`。利益率 100 以上は !INVALID（負は可）。
  /// 結果は小数点以下 [scale] 桁（0〜9）の文字列。
  static String marginToMarkup(String margin, int scale, int rounding) {
    try {
      return _origMarginToMarkup(margin, scale, rounding);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.priceMarginToMarkup, [margin, scale, rounding]);
      rethrow;
    }
  }

  static String _origMarginToMarkup(String margin, int scale, int rounding) {
    checkEnum(rounding, 4);
    final (m, s) = parseDec(margin);
    final hundred = BigInt.from(100) * tp(s);
    if (scale < 0 || scale > 9 || m >= hundred) throw invalid(null, '桁数・利益率が不正です', AllocateErrorCodes.marginInvalid);
    return fmtDecChecked(rd(BigInt.from(100) * m * tp(scale), hundred - m, rounding), scale);
  }

  /// 値入率（%）→ 利益率（%）。`利益率 = 値入率 ÷ (100 + 値入率) × 100`。値入率が −100 以下は !INVALID。
  static String markupToMargin(String markup, int scale, int rounding) {
    try {
      return _origMarkupToMargin(markup, scale, rounding);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.priceMarkupToMargin, [markup, scale, rounding]);
      rethrow;
    }
  }

  static String _origMarkupToMargin(String markup, int scale, int rounding) {
    checkEnum(rounding, 4);
    final (u, s) = parseDec(markup);
    final hundred = BigInt.from(100) * tp(s);
    if (scale < 0 || scale > 9 || hundred + u <= BigInt.zero) throw invalid(null, '桁数・値入率が不正です', AllocateErrorCodes.markupInvalid);
    return fmtDecChecked(rd(BigInt.from(100) * u * tp(scale), hundred + u, rounding), scale);
  }

  /// 原価 → 売価。kind 0 利益率: `売価 = 原価 ÷ (1 − 率)`（率 100 以上は !INVALID）。
  /// kind 1 値入率: `売価 = 原価 × (1 + 率)`（率 −100 以下は !INVALID）。cost は 0 以上・10^15 未満、結果も 10^15 未満。
  static int priceFromCost(int cost, int kind, String percent, int rounding) {
    try {
      return _origPriceFromCost(cost, kind, percent, rounding);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.pricePriceFromCost, [cost, kind, percent, rounding]);
      rethrow;
    }
  }

  static int _origPriceFromCost(int cost, int kind, String percent, int rounding) {
    checkEnum(kind, 2);
    checkEnum(rounding, 4);
    checkLongArg(cost);
    final (p, s) = parseDec(percent);
    final one = BigInt.from(100) * tp(s);
    final c = BigInt.from(cost);
    if (c.isNegative) throw invalid(null, '原価が負です', AllocateErrorCodes.negativeValue);
    if (kind == 0 && p >= one) throw invalid(null, '利益率が 100 以上です', AllocateErrorCodes.marginInvalid);
    if (kind == 1 && one + p <= BigInt.zero) throw invalid(null, '値入率が −100 以下です', AllocateErrorCodes.markupInvalid);
    amountOk(c);
    final v = kind == 0 ? rd(c * one, one - p, rounding) : rd(c * (one + p), one, rounding);
    return out(amountOk(v));
  }
}
