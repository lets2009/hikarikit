// 締めと支払いの書き方・締めの期間と月度・支払日・手形のサイト（関数 id `dates.terms.parse` ほか）。
import '../bizcore/errors.dart';
import '../bizcore/spec.dart';
import '../dates_calc/date_calc.dart';
import 'terms_util.dart';
import '../dates/error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// close: 締め日（0 は月末）。after と pay: 締めの月から何か月後の何日（0 は月末）か。days: 締め日から何日後か（どちらか一方）
class TermsSpec {
  final int close;
  final int? after;
  final int? pay;
  final int? days;
  const TermsSpec(this.close, {this.after, this.pay, this.days});

  String spec() {
    if (days != null) return 'close=$close;days=$days';
    return 'close=$close;after=$after;pay=$pay';
  }

  String japanese() {
    final c = close == 0 ? '月末' : '$close日';
    if (days != null) return '$c締め$days日後払い';
    final p = pay == 0 ? '末' : '$pay日';
    final a = after! <= 2 ? const ['当月', '翌月', '翌々月'][after!] : '$afterか月後の';
    return '$c締め$a${p}払い';
  }
}

int _day31(int v) => v == 31 ? 0 : v;

TermsSpec _specTerms(String text) {
  final spec = parseSpec(text, const ['close', 'after', 'pay', 'days']);
  final close = specInt(spec, 'close', lo: 0, hi: 31);
  if (spec.containsKey('days')) {
    for (final k in const ['after', 'pay']) {
      if (spec.containsKey(k)) throw invalid(k, '不正な値です', DatesTermsErrorCodes.specKeyNotAllowed);
    }
    return TermsSpec(_day31(close), days: specInt(spec, 'days', lo: 1, hi: siteDaysMax));
  }
  final after = specInt(spec, 'after', lo: 0, hi: 120);
  final pay = specInt(spec, 'pay', lo: 0, hi: 31);
  return TermsSpec(_day31(close), after: after, pay: _day31(pay));
}

const String _ka = 'かヶケカヵ箇';
const List<String> _paySuffix = ['', 'お支払い', 'お支払', '支払い', '支払', '払い', '払', '振込み', '振込'];

/// `月末日` `月末` `末日` `末` `N日` を読む → (日・0 は月末, 次の位置)。読めなければ null
(int, int)? _dayAt(List<int> s, int i) {
  for (final w in const ['月末日', '月末', '末日', '末']) {
    if (startsAt(s, w, i)) return (0, i + w.runes.length);
  }
  if (isDigitAt(s, i)) {
    final (n, j) = digitsAt(s, i, 3);
    if (j < s.length && s[j] == 0x65E5) {
      if (n < 1 || n > 31) throw invalid(null, '日は 1〜31 です', DatesTermsErrorCodes.badClosingDay);
      return (_day31(n), j + 1);
    }
  }
  return null;
}

TermsSpec _phrasePay(List<int> s, int i, int close, int after) {
  final got = _dayAt(s, i);
  if (got == null) throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
  final (pay, j) = got;
  if (!_paySuffix.contains(tailFrom(s, j))) throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
  return TermsSpec(close, after: after, pay: pay);
}

bool _inKa(int c) => _ka.runes.contains(c);

TermsSpec _phraseTerms(String text) {
  var s = squash(text);
  // 〆 を 締め にする
  final t = <int>[];
  for (final c in s) {
    if (c == 0x3006) {
      t.addAll('締め'.runes);
    } else {
      t.add(c);
    }
  }
  s = t;
  if (startsAt(s, '毎月', 0)) s = s.sublist(2);
  final got = _dayAt(s, 0);
  if (got == null) throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
  final close = got.$1;
  var i = got.$2;
  if (startsAt(s, '締め', i)) {
    i += 2;
  } else if (startsAt(s, '締', i)) {
    i += 1;
  } else {
    throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
  }
  // N日後払い・N日サイト
  if (isDigitAt(s, i)) {
    final (n, j0) = digitsAt(s, i, 4);
    var j = j0;
    if (j < s.length && s[j] == 0x65E5 && (startsAt(s, '後', j + 1) || startsAt(s, 'サイト', j + 1))) {
      if (n < 1 || n > siteDaysMax) throw invalid(null, '日数は 1〜3650 です', DatesTermsErrorCodes.badTermLength);
      j = startsAt(s, '後', j + 1) ? j + 2 : j + 4;
      if (!_paySuffix.contains(tailFrom(s, j))) throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
      return TermsSpec(close, days: n);
    }
    if (j < s.length && _inKa(s[j]) && startsAt(s, '月後', j + 1)) {
      if (n < 1 || n > 120) throw invalid(null, '月数は 1〜120 です', DatesTermsErrorCodes.badTermLength);
      final after = n;
      i = j + 3;
      if (startsAt(s, 'の', i)) i += 1;
      return _phrasePay(s, i, close, after);
    }
  }
  for (final (w, a) in const [('翌々月', 2), ('翌翌月', 2), ('翌月', 1), ('当月', 0)]) {
    if (startsAt(s, w, i)) return _phrasePay(s, i + w.runes.length, close, a);
  }
  throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
}

/// 締めと支払いの書き方（日本語か `close=…;after=…;pay=…` の spec）を読む。
TermsSpec readTerms(String text) => text.contains('=') ? _specTerms(text) : _phraseTerms(text);

void _needClose(int c) {
  if (c < 0 || c > 31) throw invalid(null, '締め日は 0〜31 です（0 と 31 は月末）', DatesTermsErrorCodes.badClosingDay);
}

/// y 年 m 月の締めの期間の初日（前の月の締め日の翌日）
int _prevCloseNextDay(int y, int m, int c) {
  if (y == 1 && m == 1) {
    if (c == 0 || c >= 31) return 1;
    throw rangeError('0001-01 より前の締め日は扱えません', DatesErrorCodes.dateOutOfRange);
  }
  final (py, pm) = DatesCore.ymAdd(y, m, -1);
  return closeOf(py, pm, c) + 1;
}

int _payOrd(int n, TermsSpec t) {
  final e = closingOrd(n, t.close);
  if (t.days != null) return DatesCore.chk(e + t.days!);
  final (y, m, _) = DatesCore.fromOrd(e);
  final (y2, m2) = DatesCore.ymAdd(y, m, t.after!);
  return closeOf(y2, m2, t.pay!);
}

void _needNamingEnum(int naming) => needEnum(naming, const [0, 1]);

/// 期間の始まりの月で名づけるのは締め日 0〜28 だけ
void _needNaming(int c, int naming) {
  if (naming == 1 && c > 28) throw invalid(null, '期間の始まりの月で名づけるのは締め日 0〜28 だけです', DatesTermsErrorCodes.namingClosingDay);
}

/// 締めと支払い（関数 id `dates.terms.*` のうち締め・支払日・サイト）。
/// 締め日 closingDay は 0〜31（0 と 31 は月末）。カレンダー calendar は dates_calendar の定義の文字列。
///
/// 休みの日の寄せ方 adjust: 0 そのまま・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌）。
/// 月度の名づけ naming: 0 期間の終わりの月・1 期間の始まりの月（締め日 0〜28 だけ）。
abstract final class Terms {
  /// 締めと支払いの書き方を spec（`close=20;after=1;pay=10`）にする。
  static String parse(String text) {
    try {
      return _origParse(text);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsParse, [text]);
      rethrow;
    }
  }

  static String _origParse(String text) => readTerms(text).spec();

  /// 書き方か spec を日本語の書き方（`20日締め翌月10日払い`）にする。
  static String format(String text) {
    try {
      return _origFormat(text);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsFormat, [text]);
      rethrow;
    }
  }

  static String _origFormat(String text) => readTerms(text).japanese();

  /// [date] を含む締めの期間の締め日。
  static Ymd closingDate(Ymd date, int closingDay) {
    try {
      return _origClosingDate(date, closingDay);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsClosingDate, [lookDate(date), closingDay]);
      rethrow;
    }
  }

  static Ymd _origClosingDate(Ymd date, int closingDay) {
    _needClose(closingDay);
    return DatesCore.dateOf(closingOrd(DatesCore.ordOf(date), closingDay));
  }

  /// [date] を含む締めの期間 [初日, 締め日]。
  static List<Ymd> closingPeriod(Ymd date, int closingDay) {
    try {
      return _origClosingPeriod(date, closingDay);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsClosingPeriod, [lookDate(date), closingDay]);
      rethrow;
    }
  }

  static List<Ymd> _origClosingPeriod(Ymd date, int closingDay) {
    _needClose(closingDay);
    final e = closingOrd(DatesCore.ordOf(date), closingDay);
    final (y, m, _) = DatesCore.fromOrd(e);
    return [DatesCore.dateOf(_prevCloseNextDay(y, m, closingDay)), DatesCore.dateOf(e)];
  }

  /// 年月 fromYm〜toYm（`YYYY-MM`）の月ごとの締め日の一覧。1,200 か月まで。
  static List<Ymd> closingDates(String fromYm, String toYm, int closingDay) {
    try {
      return _origClosingDates(fromYm, toYm, closingDay);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsClosingDates, [fromYm, toYm, closingDay]);
      rethrow;
    }
  }

  static List<Ymd> _origClosingDates(String fromYm, String toYm, int closingDay) {
    final (ya, ma) = DatesCore.parseYm(fromYm);
    final (yb, mb) = DatesCore.parseYm(toYm);
    _needClose(closingDay);
    final cnt = (yb * 12 + mb) - (ya * 12 + ma) + 1;
    if (cnt > monthLimit) throw rangeError('月の一覧は 1200 か月までです', DatesTermsErrorCodes.tooManyMonths);
    final out = <Ymd>[];
    for (var k = 0; k < (cnt > 0 ? cnt : 0); k++) {
      final (y, m) = DatesCore.ymAdd(ya, ma, k);
      out.add(DatesCore.dateOf(closeOf(y, m, closingDay)));
    }
    return out;
  }

  /// [date] の月度（`YYYY-MM`）。naming 0 は期間の終わりの月、1 は期間の始まりの月（締め日 0〜28 だけ）。
  static String fiscalMonth(Ymd date, int closingDay, int naming) {
    try {
      return _origFiscalMonth(date, closingDay, naming);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsFiscalMonth, [lookDate(date), closingDay, naming]);
      rethrow;
    }
  }

  static String _origFiscalMonth(Ymd date, int closingDay, int naming) {
    _needNamingEnum(naming);
    _needClose(closingDay);
    _needNaming(closingDay, naming);
    var (y, m, _) = DatesCore.fromOrd(closingOrd(DatesCore.ordOf(date), closingDay));
    if (naming == 1 && closingDay != 0) {
      (y, m) = DatesCore.ymAdd(y, m, -1);
    }
    return DatesCore.fmtYm(y, m);
  }

  /// 月度 [ym]（`YYYY-MM`）の期間 [初日, 末日]。
  static List<Ymd> fiscalMonthRange(String ym, int closingDay, int naming) {
    try {
      return _origFiscalMonthRange(ym, closingDay, naming);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsFiscalMonthRange, [ym, closingDay, naming]);
      rethrow;
    }
  }

  static List<Ymd> _origFiscalMonthRange(String ym, int closingDay, int naming) {
    _needNamingEnum(naming);
    final (y, m) = DatesCore.parseYm(ym);
    _needClose(closingDay);
    _needNaming(closingDay, naming);
    if (naming == 1 && closingDay != 0) {
      final (y2, m2) = DatesCore.ymAdd(y, m, 1);
      return [DatesCore.dateOf(closeOf(y, m, closingDay) + 1), DatesCore.dateOf(closeOf(y2, m2, closingDay))];
    }
    return [DatesCore.dateOf(_prevCloseNextDay(y, m, closingDay)), DatesCore.dateOf(closeOf(y, m, closingDay))];
  }

  /// 取引日 [date] の支払日。terms は締めと支払いの書き方、calendar は会社のカレンダーの定義、adjust は休みの日の寄せ方（0〜4）。
  static Ymd paymentDate(Ymd date, String terms, String calendar, int adjust) {
    try {
      return _origPaymentDate(date, terms, calendar, adjust);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsPaymentDate, [lookDate(date), terms, calendar, adjust]);
      rethrow;
    }
  }

  static Ymd _origPaymentDate(Ymd date, String terms, String calendar, int adjust) {
    needEnum(adjust, const [0, 1, 2, 3, 4]);
    final t = readTerms(terms);
    final cal = parseCalendar(calendar);
    return DatesCore.dateOf(adjustDay(cal, _payOrd(DatesCore.ordOf(date), t), adjust));
  }

  /// 年月 fromYm〜toYm の月ごとの支払日の一覧（その月の締め日の分）。1,200 か月まで。
  static List<Ymd> paymentDates(String fromYm, String toYm, String terms, String calendar, int adjust) {
    try {
      return _origPaymentDates(fromYm, toYm, terms, calendar, adjust);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsPaymentDates, [fromYm, toYm, terms, calendar, adjust]);
      rethrow;
    }
  }

  static List<Ymd> _origPaymentDates(String fromYm, String toYm, String terms, String calendar, int adjust) {
    needEnum(adjust, const [0, 1, 2, 3, 4]);
    final (ya, ma) = DatesCore.parseYm(fromYm);
    final (yb, mb) = DatesCore.parseYm(toYm);
    final t = readTerms(terms);
    final cal = parseCalendar(calendar);
    final cnt = (yb * 12 + mb) - (ya * 12 + ma) + 1;
    if (cnt > monthLimit) throw rangeError('月の一覧は 1200 か月までです', DatesTermsErrorCodes.tooManyMonths);
    final out = <Ymd>[];
    for (var k = 0; k < (cnt > 0 ? cnt : 0); k++) {
      final (y, m) = DatesCore.ymAdd(ya, ma, k);
      out.add(DatesCore.dateOf(adjustDay(cal, _payOrd(closeOf(y, m, t.close), t), adjust)));
    }
    return out;
  }

  /// 手形のサイト（`90日`・`3か月`・`90d`・`3m`）の満期日。休みの日は adjust で寄せる。
  static Ymd billDueDate(Ymd date, String site, String calendar, int adjust) {
    try {
      return _origBillDueDate(date, site, calendar, adjust);
    } catch (lookErr) {
      lookAt(lookErr, DatesTermsErrorLook.termsBillDueDate, [lookDate(date), site, calendar, adjust]);
      rethrow;
    }
  }

  static Ymd _origBillDueDate(Ymd date, String site, String calendar, int adjust) {
    needEnum(adjust, const [0, 1, 2, 3, 4]);
    final s = squash(site);
    if (s.isEmpty) throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
    final (v, j) = digitsAt(s, 0, 6);
    final rest = tailFrom(s, j);
    String kind;
    if (rest == '日' || rest == 'd' || rest == '日間') {
      kind = 'd';
    } else if (const ['m', 'か月', 'ヶ月', 'ケ月', 'カ月', 'ヵ月', '箇月', '月'].contains(rest)) {
      kind = 'm';
    } else {
      throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
    }
    if (v < 1) throw invalid(null, 'サイトは 1 以上です', DatesTermsErrorCodes.badTermLength);
    final cal = parseCalendar(calendar);
    final base = DatesCore.ordOf(date);
    int d;
    if (kind == 'd') {
      if (v > siteDaysMax) throw rangeError('日数は 3650 までです', DatesTermsErrorCodes.termTooLong);
      d = DatesCore.chk(base + v);
    } else {
      if (v > siteMonthsMax) throw rangeError('月数は 120 までです', DatesTermsErrorCodes.termTooLong);
      d = DateCalc.addMonthsOrd(base, v, 0);
    }
    return DatesCore.dateOf(adjustDay(cal, d, adjust));
  }
}
