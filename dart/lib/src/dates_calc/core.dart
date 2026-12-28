// 日付の拡充（日付の計算・日付の読み書き・会社のカレンダー・旧暦）の共通の部品。内部用（公開 API ではない）。
//
// 日付は 0001-01-01 を 1 とする通日（整数）で計算する（先発グレゴリオ暦。浮動小数点・DateTime には頼らない）。
// 公開の関数は [Ymd] で受け渡し、境目（[DatesCore.ordOf]・[DatesCore.dateOf]）だけで通日と変換する。
// エラーは日付モジュールと同じ [HikariKitDateException]（kind が range / invalid / parse）。
//
// Web（JavaScript）の整数は 53 ビットまで。通日・年は小さい値（最大でも 4,000,000 前後）で、
// 途中の掛け算も 53 ビットに収まるよう、引数の整数は [DatesCore.add]・[DatesCore.mul] で大きさを確かめてから足し引きする。
import '../dates/holidays.dart';
import '../dates/ymd.dart';
import '../dates/hikarikit_date_exception.dart';
import '../com_error_codes.dart';
import '../dates/error_codes.dart';
import 'error_codes.dart';

export '../dates/hikarikit_date_exception.dart' show DateErrorKind, HikariKitDateException;
export '../dates/ymd.dart' show Ymd;

/// 元号の 1 行
class EraRow {
  /// 0（明治）〜 4（令和）
  final int index;

  /// 明治
  final String name;

  /// M
  final String abbr;

  /// 明
  final String one;

  /// 初日（通日）
  final int start;

  /// 末日（通日）。令和は null
  final int? end;

  /// 名前・略記・1 文字の文字コード（読み取りで使う）
  final List<int> nameRunes;
  final int abbrRune;
  final int oneRune;

  EraRow(this.index, this.name, this.abbr, this.one, this.start, this.end)
      : nameRunes = name.runes.toList(),
        abbrRune = abbr.runes.first,
        oneRune = one.runes.first;
}

/// 共通の部品（名前空間）
abstract final class DatesCore {
  /// 一覧の要素・営業日を探す日数の上限
  static const int listLimit = 3700;

  /// 祝日の範囲（年）
  static const int holMin = 1955;
  static const int holMax = 2099;

  /// 和暦の範囲（年）
  static const int warekiMinYear = 1873;
  static const int warekiMaxYear = 2099;

  static const int minOrd = 1;

  /// 9999-12-31
  static const int maxOrd = 3652059;

  /// 整数の引数の大きさの限界（Web の 53 ビットに収まる。これを超える引数は範囲外として扱う）
  // 2^52。Web の `<<` は 32 ビットに切られるので、シフトでは書かず数で書く
  static const int _big = 4503599627370496;

  static const List<int> _cum = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];

  // ---- エラー
  static HikariKitDateException rangeError([String message = '日付が範囲外です', String? errorCode = DatesErrorCodes.dateOutOfRange]) =>
      HikariKitDateException(DateErrorKind.range, message, errorCode);

  static HikariKitDateException invalid([String message = '不正な値です', String? errorCode]) =>
      HikariKitDateException(DateErrorKind.invalid, message, errorCode);

  static HikariKitDateException parseError([String message = '読み取れません', String? errorCode]) =>
      HikariKitDateException(DateErrorKind.parse, message, errorCode);

  // ---- 整数の割り算（切り下げ・割る数が正のときの余り）
  /// 切り下げの割り算
  static int fdiv(int a, int b) {
    final q = a ~/ b;
    return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q;
  }

  /// 割る数（正）と同じ符号の余り（0 以上）
  static int fmod(int a, int b) => a % b;

  /// 0 の方へ切り捨てる整数の割り算
  static int tdiv(int a, int b) => a ~/ b;

  /// 大きすぎる整数との足し算は範囲外（RANGE）にする
  static int add(int a, int b) {
    if (a.abs() > _big || b.abs() > _big) throw rangeError();
    return a + b;
  }

  /// 大きすぎる整数との掛け算は範囲外（RANGE）にする
  static int mul(int a, int b) {
    if (a.abs() > _big || b.abs() > _big) throw rangeError();
    final r = a * b;
    if (r.abs() > _big) throw rangeError();
    return r;
  }

  // ---- 暦
  static bool isLeap(int y) => (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;

  static int dim(int y, int m) {
    if (m == 2) return isLeap(y) ? 29 : 28;
    return (m == 4 || m == 6 || m == 9 || m == 11) ? 30 : 31;
  }

  /// 年月日 → 通日（0001-01-01 = 1）
  static int toOrd(int y, int m, int d) {
    final y1 = y - 1;
    return y1 * 365 + fdiv(y1, 4) - fdiv(y1, 100) + fdiv(y1, 400) + _cum[m - 1] + (m > 2 && isLeap(y) ? 1 : 0) + d;
  }

  /// 通日 → (年, 月, 日)
  static (int, int, int) fromOrd(int n) {
    final n0 = n - 1;
    final q400 = fdiv(n0, 146097);
    var r = n0 - q400 * 146097;
    final q100 = r ~/ 36524 < 3 ? r ~/ 36524 : 3;
    r -= q100 * 36524;
    final q4 = r ~/ 1461;
    r -= q4 * 1461;
    final q1 = r ~/ 365 < 3 ? r ~/ 365 : 3;
    r -= q1 * 365;
    final y = q400 * 400 + q100 * 100 + q4 * 4 + q1 + 1;
    var m = 1;
    while (r >= dim(y, m)) {
      r -= dim(y, m);
      m += 1;
    }
    return (y, m, r + 1);
  }

  /// ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜
  static int isoWd(int n) => fmod(n - 1, 7) + 1;

  /// 通日が 0001-01-01〜9999-12-31 の中か確かめる（外なら RANGE）
  static int chk(int n) {
    if (n < minOrd || n > maxOrd) throw rangeError();
    return n;
  }

  /// [Ymd] → 通日（西暦 1〜9999 年の外は RANGE）
  static int ordOf(Ymd d) {
    if (d.year < 1 || d.year > 9999) throw rangeError();
    return toOrd(d.year, d.month, d.day);
  }

  /// 通日 → [Ymd]（範囲外は RANGE）
  static Ymd dateOf(int n) {
    chk(n);
    final (y, m, d) = fromOrd(n);
    return Ymd(y, m, d);
  }

  // ---- 文字
  /// 0 埋め
  static String zpad(int v, int width) => v.toString().padLeft(width, '0');

  static String fmtDate(int n) {
    final (y, m, d) = fromOrd(n);
    return '${zpad(y, 4)}-${zpad(m, 2)}-${zpad(d, 2)}';
  }

  static String fmtYm(int y, int m) => '${zpad(y, 4)}-${zpad(m, 2)}';

  /// 半角の数字だけの並びか（空は false）。範囲は [from, to)
  static bool isdig(List<int> s, [int from = 0, int? to]) {
    final end = to ?? s.length;
    if (end <= from) return false;
    for (var i = from; i < end; i++) {
      if (s[i] < 0x30 || s[i] > 0x39) return false;
    }
    return true;
  }

  /// 半角の数字の並び [from, to) の値（呼び出し側が [isdig] を確かめてから。9 桁を超えない前提）
  static int digVal(List<int> s, int from, int to) {
    var v = 0;
    for (var i = from; i < to; i++) {
      v = v * 10 + (s[i] - 0x30);
    }
    return v;
  }

  /// 文字（コードポイントの並び）→ 文字列
  static String str(Iterable<int> s) => String.fromCharCodes(s);

  /// `YYYY-MM-DD`（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID。
  static int parseIso(List<int> s) {
    if (s.length != 10 || s[4] != 0x2D || s[7] != 0x2D || !isdig(s, 0, 4) || !isdig(s, 5, 7) || !isdig(s, 8, 10)) {
      throw invalid('YYYY-MM-DD の形ではありません', DatesCalcErrorCodes.dateFormat);
    }
    final y = digVal(s, 0, 4), m = digVal(s, 5, 7), d = digVal(s, 8, 10);
    if (y < 1 || m < 1 || m > 12 || d < 1 || d > dim(y, m)) {
      throw invalid('存在しない日付です', ComErrorCodes.noSuchDate);
    }
    return toOrd(y, m, d);
  }

  static int parseIsoText(String s) => parseIso(s.runes.toList());

  /// `YYYY-MM` → (年, 月)。形の誤り・月が 1〜12 以外は INVALID、0000 年は RANGE。
  static (int, int) parseYm(String text) {
    final s = text.runes.toList();
    if (s.length != 7 || s[4] != 0x2D || !isdig(s, 0, 4) || !isdig(s, 5, 7)) {
      throw invalid('YYYY-MM の形ではありません', DatesCalcErrorCodes.yearMonthFormat);
    }
    final y = digVal(s, 0, 4), m = digVal(s, 5, 7);
    if (m < 1 || m > 12) throw invalid('月は 1〜12 です', DatesCalcErrorCodes.badMonth);
    if (y < 1) throw rangeError();
    return (y, m);
  }

  static (int, int) ymAdd(int y, int m, int k) {
    final t = add(y * 12 + (m - 1), k);
    final y2 = fdiv(t, 12), m2 = fmod(t, 12) + 1;
    if (y2 < 1 || y2 > 9999) throw rangeError();
    return (y2, m2);
  }

  static void needYear(int y) {
    if (y < 1 || y > 9999) throw rangeError('年は 1〜9999 です', DatesErrorCodes.yearOutOfRange);
  }

  static void needMonth(int m) {
    if (m < 1 || m > 12) throw invalid('月は 1〜12 です', DatesCalcErrorCodes.badMonth);
  }

  // ---- 曜日の名前
  static const String wdKanji = '月火水木金土日';
  static final List<int> wdKanjiRunes = wdKanji.runes.toList();
  static const List<String> wdEn3 = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const List<String> wdEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  // ---- 元号
  static final List<EraRow> eras = [
    EraRow(0, '明治', 'M', '明', toOrd(1868, 1, 25), toOrd(1912, 7, 29)),
    EraRow(1, '大正', 'T', '大', toOrd(1912, 7, 30), toOrd(1926, 12, 24)),
    EraRow(2, '昭和', 'S', '昭', toOrd(1926, 12, 25), toOrd(1989, 1, 7)),
    EraRow(3, '平成', 'H', '平', toOrd(1989, 1, 8), toOrd(2019, 4, 30)),
    EraRow(4, '令和', 'R', '令', toOrd(2019, 5, 1), null),
  ];
  static final int warekiMinOrd = toOrd(warekiMinYear, 1, 1);
  static final int warekiMaxOrd = toOrd(warekiMaxYear, 12, 31);

  /// 通日の元号の行（1873-01-01〜2099-12-31 の外は RANGE）
  static EraRow eraOfOrd(int n) {
    if (n < warekiMinOrd || n > warekiMaxOrd) {
      throw rangeError('和暦は 1873-01-01〜2099-12-31 だけです', DatesErrorCodes.warekiOutOfRange);
    }
    for (final e in eras.reversed) {
      if (n >= e.start) return e;
    }
    throw rangeError('和暦は 1873-01-01〜2099-12-31 だけです', DatesErrorCodes.warekiOutOfRange); // 到達しない
  }

  /// (元号の行, 元号の年)
  static (EraRow, int) eraParts(int n) {
    final e = eraOfOrd(n);
    return (e, fromOrd(n).$1 - fromOrd(e.start).$1 + 1);
  }

  // ---- 祝日（既存の日付モジュールの表。範囲外は RANGE）
  /// 祝日の名前。祝日でなければ null。1955〜2099 年の外は RANGE。
  static String? holidayName(int n) {
    final (y, m, d) = fromOrd(n);
    if (y < holMin || y > holMax) throw rangeError('祝日は 1955〜2099 年だけです', DatesErrorCodes.holidayYearOutOfRange);
    return Holidays.nameOf(Ymd(y, m, d));
  }
}
