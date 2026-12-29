// 加重平均の単価・在庫単価（移動平均法・総平均法）（allocate.average）。
// 根拠: 法人税法施行令 第 28 条（総平均法・移動平均法）。単価の端数処理を決めた条文は無く、引数で受ける。
// 数量は小数点以下 3 桁まで（内部は 1000 倍の整数）。
import '../bizcore/decimal.dart';
import '../bizcore/errors.dart';
import 'allocate_dec.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

const int _qtyScale = 3; // 在庫の数量は小数点以下 3 桁まで

BigInt _qty(String cell) {
  var (q, s) = parseDec(cell);
  if (s > _qtyScale) throw invalid(null, '数量は小数点以下 3 桁までです', AllocateErrorCodes.qtyTooManyDecimals);
  q *= tp(_qtyScale - s);
  if (q.isNegative) throw invalid(null, '数量が負です', AllocateErrorCodes.negativeValue);
  return q;
}

BigInt _amt(String cell) {
  final (a, s) = parseDec(cell);
  if (s != 0 || a.isNegative) throw invalid(null, '金額は 0 以上の整数です', AllocateErrorCodes.amountNotNonnegInteger);
  return a;
}

/// 表の行 → [(種類, 数量×1000, 金額)]。形の誤りは !INVALID。
List<(String, BigInt, BigInt)> _rows(List<List<String>> rows, bool onlyIn) {
  if (rows.isEmpty) throw invalid(null, '表が空です', AllocateErrorCodes.tableEmpty);
  final out = <(String, BigInt, BigInt)>[];
  for (final r in rows) {
    if (r.length == 3 && r[0] == 'I') {
      final q = _qty(r[1]), a = _amt(r[2]);
      if (q <= BigInt.zero) throw invalid(null, '数量が 0 以下です', AllocateErrorCodes.qtyNotPositive);
      out.add(('I', q, a));
    } else if (r.length == 2 && r[0] == 'O' && !onlyIn) {
      final q = _qty(r[1]);
      if (q <= BigInt.zero) throw invalid(null, '数量が 0 以下です', AllocateErrorCodes.qtyNotPositive);
      out.add(('O', q, BigInt.zero));
    } else {
      throw invalid(null, '受払の行の形が不正です', AllocateErrorCodes.badLedgerRow);
    }
  }
  return out;
}

BigInt _price(BigInt a, BigInt q, int ps, int mode) => q > BigInt.zero ? rd(a * tp(ps + _qtyScale), q, mode) : BigInt.zero;

BigInt _pay(BigInt qOut, BigInt qAll, BigInt aAll, BigInt price, int ps, int mode) {
  if (qOut == qAll) return aAll;
  return minB(aAll, rd(qOut * price, tp(ps + _qtyScale), mode));
}

/// 加重平均・移動平均法・総平均法。
abstract final class AllocateAverage {
  /// `Σ(単価×数量) ÷ Σ数量`。単価・数量は小数の文字列の一覧（全体 12 桁・小数点以下 6 桁まで）で同じ件数・0 以上。
  /// 件数 0・不一致・scale が 0〜6 の外・数量の合計 0 は !INVALID。結果は小数点以下 scale 桁の文字列（10^18 以上は !RANGE）。
  static String weighted(List<String> prices, List<String> quantities, int scale, int rounding) {
    try {
      return _origWeighted(prices, quantities, scale, rounding);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.averageWeighted, [prices, quantities, scale, rounding]);
      rethrow;
    }
  }

  static String _origWeighted(List<String> prices, List<String> quantities, int scale, int rounding) {
    checkEnum(rounding, 4);
    final pr = parseDecList(prices, 12, 6);
    final qs = parseDecList(quantities, 12, 6);
    if (pr.isEmpty || pr.length != qs.length || scale < 0 || scale > 6) throw invalid(null, '件数・桁数が不正です', AllocateErrorCodes.weightedArgsInvalid);
    if (pr.any((e) => e.$1.isNegative) || qs.any((e) => e.$1.isNegative)) throw invalid(null, '負の単価・数量です', AllocateErrorCodes.negativeValue);
    final sp = pr.map((e) => e.$2).reduce((a, b) => a > b ? a : b);
    final sq = qs.map((e) => e.$2).reduce((a, b) => a > b ? a : b);
    final p = [for (final e in pr) e.$1 * tp(sp - e.$2)];
    final q = [for (final e in qs) e.$1 * tp(sq - e.$2)];
    final sQ = sum(q);
    if (sQ == BigInt.zero) throw invalid(null, '数量の合計が 0 です', AllocateErrorCodes.qtyTotalZero);
    var num = BigInt.zero;
    for (var i = 0; i < p.length; i++) {
      num += p[i] * q[i];
    }
    return fmtDecChecked(rd(num * tp(scale), sQ * tp(sp), rounding), scale);
  }

  /// 移動平均法の在庫の推移。rows は `["I", 数量, 受入金額]`（受入）と `["O", 数量]`（払出）の表。
  /// 結果の各行は `[在庫数量, 在庫金額, 平均単価, 払出金額]`（文字列）。在庫数量・在庫金額が 10^15 以上は !RANGE。
  static List<List<String>> moving(List<List<String>> rows, int priceScale, int rounding) {
    try {
      return _origMoving(rows, priceScale, rounding);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.averageMoving, [rows, priceScale, rounding]);
      rethrow;
    }
  }

  static List<List<String>> _origMoving(List<List<String>> rows, int priceScale, int rounding) {
    checkEnum(rounding, 4);
    needItems(rows);
    final ps = priceScale;
    if (ps < 0 || ps > 6) throw invalid(null, '平均単価の桁数が不正です', AllocateErrorCodes.priceScaleOutOfRange);
    final rs = _rows(rows, false);
    var q0 = BigInt.zero, a0 = BigInt.zero, price = BigInt.zero;
    final out = <List<String>>[];
    for (final (kind, q, a) in rs) {
      var pay = BigInt.zero;
      if (kind == 'I') {
        q0 += q;
        a0 += a;
        price = _price(a0, q0, ps, rounding);
      } else {
        if (q > q0) throw invalid(null, '在庫より多い払出です', AllocateErrorCodes.issueMoreThanStock);
        pay = _pay(q, q0, a0, price, ps, rounding);
        q0 -= q;
        a0 -= pay;
        if (q0 == BigInt.zero) price = BigInt.zero;
      }
      if (q0 >= amountLimit || a0 >= amountLimit || price >= fixedLimit) throw rangeError('在庫が範囲の外です', AllocateErrorCodes.stockOutOfRange);
      out.add([formatDecimalBig(q0, _qtyScale), '$a0', formatDecimalBig(price, ps), '$pay']);
    }
    return out;
  }

  /// 総平均法。rows は `["I", 数量, 金額]` の表（期首の繰越も I）。結果は `[平均単価, 払出金額, 期末数量, 期末金額]`（文字列）。
  static List<String> total(List<List<String>> rows, String issueQty, int priceScale, int rounding) {
    try {
      return _origTotal(rows, issueQty, priceScale, rounding);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.averageTotal, [rows, issueQty, priceScale, rounding]);
      rethrow;
    }
  }

  static List<String> _origTotal(List<List<String>> rows, String issueQty, int priceScale, int rounding) {
    checkEnum(rounding, 4);
    needItems(rows);
    var (iq, isc) = parseDec(issueQty);
    final ps = priceScale;
    if (ps < 0 || ps > 6) throw invalid(null, '平均単価の桁数が不正です', AllocateErrorCodes.priceScaleOutOfRange);
    final rs = _rows(rows, true);
    if (isc > _qtyScale || iq.isNegative) throw invalid(null, '払出数量が不正です', AllocateErrorCodes.issueQtyInvalid);
    iq *= tp(_qtyScale - isc);
    final q = sum(rs.map((e) => e.$2));
    final a = sum(rs.map((e) => e.$3));
    if (iq > q) throw invalid(null, '払出数量が在庫より多いです', AllocateErrorCodes.issueMoreThanStock);
    if (q >= amountLimit || a >= amountLimit) throw rangeError('在庫が範囲の外です', AllocateErrorCodes.stockOutOfRange);
    final price = _price(a, q, ps, rounding);
    final pay = iq > BigInt.zero ? _pay(iq, q, a, price, ps, rounding) : BigInt.zero;
    return [fmtDecChecked(price, ps), '$pay', formatDecimalBig(q - iq, _qtyScale), '${a - pay}'];
  }
}
