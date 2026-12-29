// 契約の期間・保証・更新・通知の期限（関数 id `dates.terms.contract_end` ほか）。
import '../bizcore/errors.dart';
import '../dates_calc/date_calc.dart';
import 'terms_util.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

const String _ka = 'かヶケカヵ箇';

/// `90日`・`90d`・`3か月`・`3m`・`1年`・`1年6か月`・`2週間`・`1週間3日` など → ('m' か 'd', 数)。
/// 月の仲間（年・月）と日の仲間（週・日）を混ぜると !PARSE。0 は !INVALID。
(String, int) parsePeriod(String text) {
  final s = squash(text);
  if (s.isEmpty) throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
  var i = 0;
  int? months, days;
  final lastRank = {'m': -1, 'd': -1};
  while (i < s.length) {
    if (!isDigitAt(s, i)) throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
    final (v, j0) = digitsAt(s, i, 7);
    var j = j0;
    if (j >= s.length) throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
    String grp;
    int rank, mult;
    final c = s[j];
    if (c == 0x5E74 || c == 0x79) {
      // 年・y
      grp = 'm';
      rank = 0;
      mult = 12;
      j += 1;
    } else if (_ka.runes.contains(c) && startsAt(s, '月', j + 1)) {
      grp = 'm';
      rank = 1;
      mult = 1;
      j += 2;
    } else if (c == 0x6708 || c == 0x6D) {
      // 月・m
      grp = 'm';
      rank = 1;
      mult = 1;
      j += 1;
    } else if (startsAt(s, '週間', j)) {
      grp = 'd';
      rank = 0;
      mult = 7;
      j += 2;
    } else if (c == 0x9031 || c == 0x77) {
      // 週・w
      grp = 'd';
      rank = 0;
      mult = 7;
      j += 1;
    } else if (c == 0x65E5 || c == 0x64) {
      // 日・d
      grp = 'd';
      rank = 1;
      mult = 1;
      j += 1;
    } else {
      throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
    }
    if (rank <= lastRank[grp]!) throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
    lastRank[grp] = rank;
    if (j < s.length && s[j] == 0x9593 && !(rank == 0 && grp == 'd')) j += 1; // 間
    if (grp == 'm') {
      months = (months ?? 0) + v * mult;
    } else {
      days = (days ?? 0) + v * mult;
    }
    i = j;
  }
  if (months != null && days != null) throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
  if (months != null) {
    if (months == 0) throw invalid(null, '期間が 0 です', DatesTermsErrorCodes.badTermLength);
    if (months > termMonthsMax) throw rangeError('期間が長すぎます', DatesTermsErrorCodes.termTooLong);
    return ('m', months);
  }
  if (days == 0) throw invalid(null, '期間が 0 です', DatesTermsErrorCodes.badTermLength);
  if (days! > termDaysMax) throw rangeError('期間が長すぎます', DatesTermsErrorCodes.termTooLong);
  return ('d', days);
}

/// base 日（通日）を起算日として n か月（kind='m'）・n 日（'d'）の期間が満了する日（通日）。
/// 民法 143 条: 月は応当日の前日、応当日がなければその月の末日。
int periodEndOrd(int base, String kind, int n) {
  if (kind == 'd') return DatesCore.chk(base + n - 1);
  final (y, m, d) = DatesCore.fromOrd(base);
  final (y2, m2) = DatesCore.ymAdd(y, m, n);
  if (d <= DatesCore.dim(y2, m2)) return DatesCore.toOrd(y2, m2, d) - 1;
  return DatesCore.toOrd(y2, m2, DatesCore.dim(y2, m2));
}

void _needFirstDay(int firstDay) => needEnum(firstDay, const [0, 1]);

/// 期間の起算日（初日を入れるなら開始日、入れないなら翌日）
int _firstBase(int start, int firstDay) => firstDay == 0 ? start : DatesCore.chk(start + 1);

/// 契約の期間・更新・通知（関数 id `dates.terms.*` のうち契約）。期間 term は `1年`・`6か月`・`90日`・`2週間`・`1年6か月` など。
/// firstDay（初日の扱い）: 0 開始日を初日に入れる・1 入れない（翌日から数える）。
abstract final class Contract {
  /// 開始日 [start] から期間 [term] の契約が満了する日。
  static Ymd contractEnd(Ymd start, String term, int firstDay) {
    try {
      return _origContractEnd(start, term, firstDay);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsContractEnd, [lookDate(start), term, firstDay]);
      rethrow;
    }
  }

  static Ymd _origContractEnd(Ymd start, String term, int firstDay) {
    _needFirstDay(firstDay);
    final (kind, n) = parsePeriod(term);
    return DatesCore.dateOf(periodEndOrd(_firstBase(DatesCore.ordOf(start), firstDay), kind, n));
  }

  /// 引渡日 [delivery] の翌日から数えた保証期間の満了日。
  static Ymd warrantyEnd(Ymd delivery, String term) {
    try {
      return _origWarrantyEnd(delivery, term);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsWarrantyEnd, [lookDate(delivery), term]);
      rethrow;
    }
  }

  static Ymd _origWarrantyEnd(Ymd delivery, String term) {
    final (kind, n) = parsePeriod(term);
    return DatesCore.dateOf(periodEndOrd(DatesCore.chk(DatesCore.ordOf(delivery) + 1), kind, n));
  }

  /// 更新ごとの期間 [term] で [n] 回更新した後の満了日（n=0 は最初の期間の満了日。10,000 回まで）。
  static Ymd renewalEnd(Ymd start, String term, int n, int firstDay) {
    try {
      return _origRenewalEnd(start, term, n, firstDay);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsRenewalEnd, [lookDate(start), term, n, firstDay]);
      rethrow;
    }
  }

  static Ymd _origRenewalEnd(Ymd start, String term, int n, int firstDay) {
    _needFirstDay(firstDay);
    final (kind, k) = parsePeriod(term);
    if (n < 0) throw invalid(null, '更新の回数が負です', DatesTermsErrorCodes.badCount);
    if (n > renewLimit) throw rangeError('更新の回数は 10000 までです', DatesTermsErrorCodes.tooManyRenewals);
    var e = periodEndOrd(_firstBase(DatesCore.ordOf(start), firstDay), kind, k);
    for (var i = 0; i < n; i++) {
      e = periodEndOrd(DatesCore.chk(e + 1), kind, k);
    }
    return DatesCore.dateOf(e);
  }

  /// 日 [on] を含む期間 [初日, 満了日]（開始日 [start] から更新を繰り返したもの）。on が start より前なら !INVALID。
  static List<Ymd> currentTerm(Ymd start, String term, Ymd on, int firstDay) {
    try {
      return _origCurrentTerm(start, term, on, firstDay);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsCurrentTerm, [lookDate(start), term, lookDate(on), firstDay]);
      rethrow;
    }
  }

  static List<Ymd> _origCurrentTerm(Ymd start, String term, Ymd on, int firstDay) {
    _needFirstDay(firstDay);
    final (kind, k) = parsePeriod(term);
    final s = DatesCore.ordOf(start), o = DatesCore.ordOf(on);
    final base = _firstBase(s, firstDay);
    if (o < s) throw invalid(null, '調べる日が開始日より前です', DatesTermsErrorCodes.onBeforeStart);
    var frm = s;
    var e = periodEndOrd(base, kind, k);
    var cnt = 0;
    while (e < o) {
      frm = DatesCore.chk(e + 1);
      e = periodEndOrd(frm, kind, k);
      cnt += 1;
      if (cnt > renewLimit) throw rangeError('更新の回数が 10000 を超えます', DatesTermsErrorCodes.tooManyRenewals);
    }
    return [DatesCore.dateOf(frm), DatesCore.dateOf(e)];
  }

  /// 基準の日 [base]（満了日など）から [notice]（`60日`・`3か月`）さかのぼった通知の期限。
  /// endMode は月の戻し方（0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ）、休みの日は adjust で寄せる。
  static Ymd noticeDeadline(Ymd base, String notice, int endMode, String calendar, int adjust) {
    try {
      return _origNoticeDeadline(base, notice, endMode, calendar, adjust);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsNoticeDeadline, [lookDate(base), notice, endMode, calendar, adjust]);
      rethrow;
    }
  }

  static Ymd _origNoticeDeadline(Ymd base, String notice, int endMode, String calendar, int adjust) {
    needEnum(endMode, const [0, 1, 2]);
    needEnum(adjust, const [0, 1, 2, 3, 4]);
    final (kind, n) = parsePeriod(notice);
    final cal = parseCalendar(calendar);
    final b = DatesCore.ordOf(base);
    final d = kind == 'd' ? DatesCore.chk(b - n) : DateCalc.addMonthsOrd(b, -n, endMode);
    return DatesCore.dateOf(adjustDay(cal, d, adjust));
  }
}
