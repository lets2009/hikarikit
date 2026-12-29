// 按分・均等割り・値引きの配分・消費税の明細への戻し（allocate.split）。
import '../bizcore/errors.dart';
import '../money/rounding.dart';
import '../money/tax.dart';
import 'allocate_dec.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

const int _remainderModes = 4; // 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整

/// total（0 以上）を重み w（0 以上・合計は正）で配る。
List<BigInt> _splitAbs(BigInt total, List<BigInt> w, int mode) {
  final s = sum(w);
  final n = w.length;
  final pos = [for (var i = 0; i < n; i++) if (w[i] > BigInt.zero) i];
  if (mode == 3) {
    final shares = [for (final x in w) rd(total * x, s, 1)];
    shares[pos.last] += total - sum(shares);
    if (shares[pos.last].isNegative) throw rangeError('調整した値が負になります', AllocateErrorCodes.adjustedNegative);
    return shares;
  }
  final shares = [for (final x in w) total * x ~/ s];
  final rem = (total - sum(shares)).toInt();
  if (mode == 0) {
    final order = List.of(pos)
      ..sort((a, b) {
        final ra = (total * w[a]) % s, rb = (total * w[b]) % s;
        final c = rb.compareTo(ra); // -(余り) の昇順 = 余りの降順
        return c != 0 ? c : a.compareTo(b);
      });
    for (final i in order.take(rem)) {
      shares[i] += BigInt.one;
    }
  } else if (mode == 1) {
    shares[pos.first] += BigInt.from(rem);
  } else {
    shares[pos.last] += BigInt.from(rem);
  }
  return shares;
}

List<BigInt> _byRatio(BigInt total, List<BigInt> weights, int mode) {
  checkEnum(mode, _remainderModes);
  if (weights.isEmpty || weights.any((x) => x.isNegative) || sum(weights) == BigInt.zero) {
    throw invalid(null, '重みが不正です', AllocateErrorCodes.weightsInvalid);
  }
  amountOk(total);
  if (sum(weights) >= amountLimit) throw rangeError('重みの合計が範囲の外です', AllocateErrorCodes.sumOutOfRange);
  final sh = _splitAbs(total.abs(), weights, mode);
  return total.isNegative ? [for (final x in sh) -x] : sh;
}

List<BigInt> _bl(List<int> xs) => [for (final x in xs) BigInt.from(x)];
List<int> _il(List<BigInt> xs) => [for (final x in xs) x.toInt()];

List<BigInt> _discountShares(List<BigInt> amounts, BigInt disc, int mode) {
  final n = amounts.length;
  final total = sum(amounts);
  if (disc == BigInt.zero || total == BigInt.zero) return List.filled(n, BigInt.zero);
  if (mode == 3) {
    final sh = [for (final a in amounts) rd(disc * a, total, 1)];
    var carry = disc - sum(sh);
    for (var i = n - 1; i >= 0; i--) {
      // 合計との差を最後の行から。入りきらない分は前の行へ順に回す
      final v = sh[i] + carry;
      sh[i] = minB(maxB(v, BigInt.zero), amounts[i]);
      carry = v - sh[i];
    }
    return sh;
  }
  final sh = [for (final a in amounts) disc * a ~/ total];
  var rem = disc - sum(sh);
  if (mode == 0) {
    final order = [for (var i = 0; i < n; i++) if (amounts[i] > BigInt.zero) i]..sort((a, b) {
        final ra = (disc * amounts[a]) % total, rb = (disc * amounts[b]) % total;
        final c = rb.compareTo(ra);
        return c != 0 ? c : a.compareTo(b);
      });
    for (final i in order.take(rem.toInt())) {
      sh[i] += BigInt.one;
    }
  } else {
    final idx = mode == 1 ? [for (var i = 0; i < n; i++) i] : [for (var i = n - 1; i >= 0; i--) i];
    for (final i in idx) {
      final take = minB(rem, amounts[i] - sh[i]);
      sh[i] += take;
      rem -= take;
    }
  }
  return sh;
}

/// 按分・均等割り・値引きの配分・消費税の明細への戻し。金額は整数（円）。
abstract final class AllocateSplit {
  /// total を重み（0 以上の整数の一覧）の比で配る。合計は必ず total に合う。負の total は絶対値で配って符号を戻す。
  /// remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整。
  static List<int> byRatio(int total, List<int> weights, int remainder) {
    try {
      return _origByRatio(total, weights, remainder);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.splitByRatio, [total, weights, remainder]);
      rethrow;
    }
  }

  static List<int> _origByRatio(int total, List<int> weights, int remainder) {
    checkEnum(remainder, _remainderModes);
    checkLongs([total]);
    checkLongs(weights);
    needItems(weights);
    return _il(_byRatio(BigInt.from(total), _bl(weights), remainder));
  }

  /// total を n 等分する。remainder: 0 先頭から 1 円ずつ・1 最後から 1 円ずつ・2 先頭にまとめる・3 最後にまとめる。
  static List<int> equal(int total, int n, int remainder) {
    try {
      return _origEqual(total, n, remainder);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.splitEqual, [total, n, remainder]);
      rethrow;
    }
  }

  static List<int> _origEqual(int total, int n, int remainder) {
    checkEnum(remainder, 4);
    checkLongs([total]);
    if (n < 1) throw invalid(null, '人数が 1 未満です', AllocateErrorCodes.peopleLessThan1);
    amountOk(BigInt.from(total));
    if (n > 1000) throw rangeError('人数が多すぎます', AllocateErrorCodes.peopleTooMany);
    final a = total.abs();
    final q = a ~/ n, r = a % n;
    final o = List.filled(n, q);
    if (remainder == 0) {
      for (var i = 0; i < r; i++) {
        o[i] += 1;
      }
    } else if (remainder == 1) {
      for (var i = 0; i < r; i++) {
        o[n - 1 - i] += 1;
      }
    } else if (remainder == 2) {
      o[0] += r;
    } else {
      o[n - 1] += r;
    }
    return total < 0 ? [for (final x in o) -x] : o;
  }

  /// 明細ごとの値引き額（行ごと）を返す。どの行も 0 以上・行の金額以下で、合計は discount に一致する。
  /// amounts は 0 以上の整数の一覧（空は !INVALID）、0 ≤ discount ≤ 合計（外は !INVALID）。合計が 0 なら全部 0。
  /// 範囲の上限（10^15 など）は見ない（呼び出し側の関数が決める）。
  static List<int> discountShares(List<int> amounts, int discount, int remainder) {
    checkEnum(remainder, _remainderModes);
    checkLongs(amounts);
    checkLongs([discount]);
    final a = _bl(amounts);
    if (a.isEmpty || a.any((x) => x.isNegative) || discount < 0 || BigInt.from(discount) > sum(a)) {
      throw invalid(null, '明細・値引きが不正です', AllocateErrorCodes.linesDiscountInvalid);
    }
    return _il(_discountShares(a, BigInt.from(discount), remainder));
  }

  /// 明細ごとの値引きの配分。値引きの合計を明細の金額の比で配り、**値引き後の金額**を返す。
  static List<int> discount(List<int> amounts, int discount, int remainder) {
    try {
      return _origDiscount(amounts, discount, remainder);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.splitDiscount, [amounts, discount, remainder]);
      rethrow;
    }
  }

  static List<int> _origDiscount(List<int> amounts, int discount, int remainder) {
    checkEnum(remainder, _remainderModes);
    checkLongs(amounts);
    checkLongs([discount]);
    needItems(amounts);
    final a = _bl(amounts);
    final d = BigInt.from(discount);
    if (a.isEmpty || a.any((x) => x.isNegative) || discount < 0 || d > sum(a)) {
      throw invalid(null, '明細・値引きが不正です', AllocateErrorCodes.linesDiscountInvalid);
    }
    if (discount == 0) return List.of(amounts);
    amountOk(d);
    if (sum(a) >= amountLimit) throw rangeError('明細の合計が範囲の外です', AllocateErrorCodes.sumOutOfRange);
    final sh = _discountShares(a, d, remainder);
    return [for (var i = 0; i < a.length; i++) (a[i] - sh[i]).toInt()];
  }

  /// 税抜の合計に 1 回だけ消費税を計算し（money の `Tax.taxOfNet`）、その税を明細の税抜金額の比で配る。
  /// 行は `[税抜, 消費税, 税込]`（文字列）。
  static List<List<String>> taxToLines(List<int> nets, int rate, int rounding, int remainder) {
    try {
      return _origTaxToLines(nets, rate, rounding, remainder);
    } catch (lookErr) {
      lookAt(lookErr, AllocateErrorLook.splitTaxToLines, [nets, rate, rounding, remainder]);
      rethrow;
    }
  }

  static List<List<String>> _origTaxToLines(List<int> nets, int rate, int rounding, int remainder) {
    checkEnum(rounding, 4);
    checkEnum(remainder, _remainderModes);
    checkLongs(nets);
    needItems(nets);
    final n = _bl(nets);
    if (n.isEmpty || n.any((x) => x.isNegative) || rate < 0 || rate > 100) throw invalid(null, '明細・税率が不正です', AllocateErrorCodes.linesTaxInvalid);
    final total = sum(n);
    amountOk(total);
    final tax = Tax.taxOfNet(total.toInt(), rate, Rounding.ofCode(rounding));
    final sh = total > BigInt.zero ? _byRatio(BigInt.from(tax), n, remainder) : List.filled(n.length, BigInt.zero);
    return [for (var i = 0; i < n.length; i++) ['${n[i]}', '${sh[i]}', '${n[i] + sh[i]}']];
  }
}
