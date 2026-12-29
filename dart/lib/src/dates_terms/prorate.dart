// 日割り（関数 id `dates.terms.prorate`・`dates.terms.prorate_business`）。
import '../bizcore/errors.dart';
import '../bizcore/num.dart';
import 'terms_util.dart';
import '../dates_calc/error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 日割りの金額の上限
const int _amountMax = 1000000000000;

(int, int, int, int) _prorateArgs(int amount, int a, int b) {
  if (amount < 0) throw invalid(null, '金額が負です', DatesTermsErrorCodes.negativeAmount);
  if (amount > _amountMax) throw rangeError('金額は 10^12 までです', DatesTermsErrorCodes.amountTooLarge);
  if (a > b) throw invalid(null, '開始が終了より後です', DatesCalcErrorCodes.endBeforeStart);
  final (ya, ma, da) = DatesCore.fromOrd(a);
  final (yb, mb, db) = DatesCore.fromOrd(b);
  if (ya != yb || ma != mb) throw invalid(null, '開始と終了は同じ月です', DatesTermsErrorCodes.notSameMonth);
  return (ya, ma, da, db);
}

/// 日割りの計算。金額は円の整数、期間は同じ月の中の 2 日（両端を含む）。端数処理 mode: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。
abstract final class Prorate {
  /// 月額 [amount] を fromDate〜toDate の日数で日割りする。basis: 0 その月の日数で割る・1 30 日で割る（30 日を超えない）。
  /// 月の初日から末日までなら amount そのまま。
  static int prorate(int amount, Ymd fromDate, Ymd toDate, int basis, int mode) {
    try {
      return _origProrate(amount, fromDate, toDate, basis, mode);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsProrate, [amount, lookDate(fromDate), lookDate(toDate), basis, mode]);
      rethrow;
    }
  }

  static int _origProrate(int amount, Ymd fromDate, Ymd toDate, int basis, int mode) {
    needEnum(basis, const [0, 1]);
    needEnum(mode, const [0, 1, 2, 3]);
    final a = DatesCore.ordOf(fromDate), b = DatesCore.ordOf(toDate);
    final (y, m, da, db) = _prorateArgs(amount, a, b);
    final dm = DatesCore.dim(y, m);
    if (da == 1 && db == dm) return amount;
    final days = b - a + 1;
    if (basis == 0) return roundDiv(amount * days, dm, mode);
    return roundDiv(amount * (days < 30 ? days : 30), 30, mode);
  }

  /// 月額 [amount] を営業日の数で日割りする（その月の営業日のうち fromDate〜toDate にある日数 ÷ その月の営業日数）。
  static int prorateBusiness(int amount, Ymd fromDate, Ymd toDate, String calendar, int mode) {
    try {
      return _origProrateBusiness(amount, fromDate, toDate, calendar, mode);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsProrateBusiness, [amount, lookDate(fromDate), lookDate(toDate), calendar, mode]);
      rethrow;
    }
  }

  static int _origProrateBusiness(int amount, Ymd fromDate, Ymd toDate, String calendar, int mode) {
    needEnum(mode, const [0, 1, 2, 3]);
    final a = DatesCore.ordOf(fromDate), b = DatesCore.ordOf(toDate);
    final (y, m, _, _) = _prorateArgs(amount, a, b);
    final cal = parseCalendar(calendar);
    final first = DatesCore.toOrd(y, m, 1);
    final last = DatesCore.toOrd(y, m, DatesCore.dim(y, m));
    var den = 0;
    for (var n = first; n <= last; n++) {
      if (isBusinessDay(cal, n)) den++;
    }
    if (den == 0) throw invalid(null, 'その月に営業日がありません', DatesTermsErrorCodes.noBusinessDayInMonth);
    var num = 0;
    for (var n = a; n <= b; n++) {
      if (isBusinessDay(cal, n)) num++;
    }
    return roundDiv(amount * num, den, mode);
  }
}
