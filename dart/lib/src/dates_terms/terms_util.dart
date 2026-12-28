// 締め・支払い・契約の内部の部品（公開 API ではない）。日付は 0001-01-01 を 1 とする通日（整数）で計算する。
import '../bizcore/errors.dart';
import '../bizcore/num.dart';
import '../bizcore/table.dart';
import '../dates_calc/core.dart';
import '../dates_calendar/company_calendar.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';

export '../dates_calc/core.dart' show DateErrorKind, DatesCore, HikariKitDateException, Ymd;

/// 一覧の要素の上限
const int listLimit = 3700;

/// 月の一覧の上限（100 年）
const int monthLimit = 1200;

/// 更新の回数の上限
const int renewLimit = 10000;

/// 期間の上限（1,000 年）
const int termMonthsMax = 12000;
const int termDaysMax = 3660000;
const int siteDaysMax = 3650;
const int siteMonthsMax = 120;

bool _isWs(int c) => c == 0x20 || c == 0x09 || c == 0x0D || c == 0x0A;

/// 全角英数を半角にして、空白（全角も）を全部取る。書き方（締めと支払い・期間・サイト）を読む前の整形。
List<int> squash(String text) => [
      for (final c in fullwidthAsciiToHalf(text).runes)
        if (!_isWs(c)) c
    ];

/// コードポイントの並び [s] の位置 [i] が [w] で始まるか（Python の `str.startswith(w, i)`）
bool startsAt(List<int> s, String w, int i) {
  final r = w.runes.toList();
  if (i < 0 || i + r.length > s.length) return false;
  for (var k = 0; k < r.length; k++) {
    if (s[i + k] != r[k]) return false;
  }
  return true;
}

/// [s] の位置 [i] から後ろ（Python の `s[i:]`）を文字列にする
String tailFrom(List<int> s, int i) => fromCps(i >= s.length ? const <int>[] : s.sublist(i));

bool isDigitAt(List<int> s, int i) => i < s.length && s[i] >= 0x30 && s[i] <= 0x39;

/// s の i から ASCII の数字を読む → (値, 次の位置)。数字が無い・maxlen 桁を超えるときは !PARSE
(int, int) digitsAt(List<int> s, int i, int maxlen) {
  var j = i;
  while (j < s.length && s[j] >= 0x30 && s[j] <= 0x39) {
    j++;
  }
  if (j == i || j - i > maxlen) throw parseError('読み取れません', null, DatesTermsErrorCodes.unreadable);
  return (digitsValue(s, i, j), j);
}

/// y 年 m 月の締め日（c=0 や月の日数以上は月末）の通日
int closeOf(int y, int m, int c) {
  final dm = DatesCore.dim(y, m);
  return DatesCore.toOrd(y, m, (c == 0 || c >= dm) ? dm : c);
}

/// n 日を含む締めの期間の締め日（通日）
int closingOrd(int n, int c) {
  final (y, m, _) = DatesCore.fromOrd(n);
  final e = closeOf(y, m, c);
  if (n <= e) return e;
  final (y2, m2) = DatesCore.ymAdd(y, m, 1);
  return closeOf(y2, m2, c);
}

/// 列挙の番号の確かめ（範囲の検査より先に行う。boundary-rules §4）
void needEnum(int value, List<int> allowed) {
  if (!allowed.contains(value)) throw invalid(null, '番号が不正です', ComErrorCodes.badEnum);
}

Object parseCalendar(String text) => CompanyCalendar.internalParse(text);

bool isBusinessDay(Object cal, int n) => CompanyCalendar.internalIsBd(cal, n);

/// 休みの日の寄せ方（dates.calendar.adjust と同じ。定義は読み込み済み）。0 そのまま・1 翌営業日・2 前営業日・
/// 3 翌営業日（月をまたぐなら前営業日）・4 前営業日（月をまたぐなら翌営業日）。
int adjustDay(Object cal, int n, int mode) {
  if (mode == 0 || isBusinessDay(cal, n)) return n;
  if (mode == 1) return CompanyCalendar.internalStep(cal, n, 1);
  if (mode == 2) return CompanyCalendar.internalStep(cal, n, -1);
  final ym = _ym(n);
  if (mode == 3) {
    final f = CompanyCalendar.internalStep(cal, n, 1);
    return _ym(f) == ym ? f : CompanyCalendar.internalStep(cal, n, -1);
  }
  final p = CompanyCalendar.internalStep(cal, n, -1);
  return _ym(p) == ym ? p : CompanyCalendar.internalStep(cal, n, 1);
}

int _ym(int n) {
  final (y, m, _) = DatesCore.fromOrd(n);
  return y * 100 + m;
}
