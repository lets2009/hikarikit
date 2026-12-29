import 'era.dart';
import 'hikarikit_date_exception.dart';
import 'ymd.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 和暦の書式
enum WarekiStyle {
  /// 令和元年5月1日
  kanji,

  /// 令和1年5月1日
  kanjiNum,

  /// R1.5.1
  alpha,

  /// R01.05.01
  alphaPad,
}

/// 和暦（元号）の変換。
///
/// 対応範囲は 1873-01-01（明治6年＝グレゴリオ暦の採用）から。
/// 「元年」表記・英字表記・全角入力の読み取り・元号の期間外の厳密なエラーに対応する。
abstract final class Wareki {
  /// 扱う最初の日
  static final Ymd minDate = Ymd(1873, 1, 1);

  static const List<String> _shortKanji = ['明', '大', '昭', '平', '令'];

  /// 日付の元号。範囲外は [DateErrorKind.range]
  static Era eraOf(Ymd date) {
    if (date.isBefore(minDate)) {
      throw HikariKitDateException(
          DateErrorKind.range, '1873-01-01 より前は扱えません', DatesErrorCodes.warekiOutOfRange);
    }
    for (var i = Era.values.length - 1; i >= 0; i--) {
      if (!date.isBefore(Era.values[i].start)) return Era.values[i];
    }
    throw StateError('到達しない');
  }

  /// 和暦の年（元年は 1）
  static int eraYear(Ymd date) => date.year - eraOf(date).startYear + 1;

  /// 元号・和暦年・月・日 → 日付。
  /// その元号の期間に無い日付（平成31年5月1日 など）は [DateErrorKind.invalid]。
  static Ymd toDate(Era era, int eraYear, int month, int day) {
    if (eraYear < 1 || eraYear > 9999 - era.startYear + 1) {
      throw _invalid('和暦の年が不正です', DatesErrorCodes.badEraYear);
    }
    final y = era.startYear + eraYear - 1;
    if (month < 1 || month > 12 || day < 1 || day > Ymd.daysInMonth(y, month)) {
      throw _invalid('存在しない日付です', ComErrorCodes.noSuchDate);
    }
    final d = Ymd(y, month, day);
    if (d.isBefore(minDate)) {
      throw HikariKitDateException(
          DateErrorKind.range, '1873-01-01 より前は扱えません', DatesErrorCodes.warekiOutOfRange);
    }
    if (eraOf(d) != era) {
      throw _invalid(
          '${era.kanji}の期間外です', DatesErrorCodes.outsideEra);
    }
    return d;
  }

  /// 和暦の文字列にする
  static String format(Ymd date, [WarekiStyle style = WarekiStyle.kanji]) {
    try {
      return _origFormat(date, style);
    } catch (lookErr) {
      lookAt(lookErr, DatesErrorLook.warekiFormat, [lookDate(date), style.index]);
      rethrow;
    }
  }

  static String _origFormat(Ymd date, [WarekiStyle style = WarekiStyle.kanji]) {
    final era = eraOf(date);
    final ey = eraYear(date);
    final m = date.month;
    final d = date.day;
    switch (style) {
      case WarekiStyle.kanji:
        return '${era.kanji}${ey == 1 ? '元' : '$ey'}年$m月$d日';
      case WarekiStyle.kanjiNum:
        return '${era.kanji}$ey年$m月$d日';
      case WarekiStyle.alpha:
        return '${era.letter}$ey.$m.$d';
      case WarekiStyle.alphaPad:
        return '${era.letter}${_pad2(ey)}.${_pad2(m)}.${_pad2(d)}';
    }
  }

  static String _pad2(int n) => n.toString().padLeft(2, '0');

  /// 和暦の文字列を読む。
  ///
  /// ```text
  /// 令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日
  /// R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１（全角も可・空白は無視）
  /// ```
  ///
  /// 読めない形は [DateErrorKind.parse]、元号の期間外・存在しない日付は
  /// [DateErrorKind.invalid]、範囲外は [DateErrorKind.range]。
  static Ymd parse(String? text) {
    try {
      return _origParse(text);
    } catch (lookErr) {
      lookAt(lookErr, DatesErrorLook.warekiParse, [text]);
      rethrow;
    }
  }

  static Ymd _origParse(String? text) {
    if (text == null) throw _parseError(null, DatesErrorCodes.warekiUnreadable);
    var s = _normalize(text);
    if (RegExp(r'^[1-5][0-9]{6}$').hasMatch(s)) {
      // 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
      s = '${Era.values[int.parse(s[0]) - 1].letter}${s.substring(1, 3)}.${s.substring(3, 5)}.${s.substring(5, 7)}';
    }
    var pos = 0;

    Era? era;
    for (final e in Era.values) {
      if (s.startsWith(e.kanji)) {
        era = e;
        pos = e.kanji.length;
        break;
      }
    }
    for (var i = 0; era == null && i < Era.values.length; i++) {
      if (s.startsWith(_shortKanji[i])) {
        era = Era.values[i];
        pos = 1;
      }
    }
    if (era == null && s.isNotEmpty && s.codeUnitAt(0) < 0x80) {
      var c = s.codeUnitAt(0);
      if (c >= 0x61 && c <= 0x7A) c -= 0x20;
      for (final e in Era.values) {
        if (c == e.letter.codeUnitAt(0)) {
          era = e;
          pos = 1;
          break;
        }
      }
    }
    if (era == null) throw _parseError(text, DatesErrorCodes.warekiUnreadable);

    int ey;
    if (s.startsWith('元', pos)) {
      ey = 1;
      pos++;
    } else {
      final r = _readNumber(s, pos, text);
      ey = r.$1;
      pos = r.$2;
    }
    final sep1 = _readSeparator(s, pos, '年');
    pos = sep1.$2;
    if (sep1.$1 == 0) throw _parseError(text, DatesErrorCodes.warekiUnreadable);
    final rm = _readNumber(s, pos, text);
    final m = rm.$1;
    pos = rm.$2;
    final sep2 = _readSeparator(s, pos, '月');
    pos = sep2.$2;
    if (sep2.$1 == 0 || sep1.$1 != sep2.$1) throw _parseError(text, DatesErrorCodes.warekiUnreadable);
    final rd = _readNumber(s, pos, text);
    final d = rd.$1;
    pos = rd.$2;
    if (sep1.$1 == 1 && s.startsWith('日', pos)) pos++;
    if (pos != s.length) throw _parseError(text, DatesErrorCodes.warekiUnreadable);
    return toDate(era, ey, m, d);
  }

  /// 全角英数記号→半角、空白を除く
  static String _normalize(String text) {
    final out = <int>[];
    for (final u in text.codeUnits) {
      var c = u;
      if (c == 0x20 || c == 0x09 || c == 0x0D || c == 0x0A || c == 0x3000) {
        continue;
      }
      if (c >= 0xFF01 && c <= 0xFF5E) c = c - 0xFF01 + 0x21;
      out.add(c);
    }
    return String.fromCharCodes(out);
  }

  static (int, int) _readNumber(String s, int start, String original) {
    var p = start;
    var v = 0;
    var n = 0;
    while (p < s.length && s.codeUnitAt(p) >= 0x30 && s.codeUnitAt(p) <= 0x39) {
      if (n >= 4) throw _parseError(original, DatesErrorCodes.warekiUnreadable);
      v = v * 10 + (s.codeUnitAt(p) - 0x30);
      p++;
      n++;
    }
    if (n == 0) throw _parseError(original, DatesErrorCodes.warekiUnreadable);
    return (v, p);
  }

  /// （種類, 新しい位置）。種類は 1=漢字, 2=記号, 0=なし
  static (int, int) _readSeparator(String s, int pos, String kanji) {
    if (pos >= s.length) return (0, pos);
    final c = s[pos];
    if (c == kanji) return (1, pos + 1);
    if (c == '.' || c == '/' || c == '-') return (2, pos + 1);
    return (0, pos);
  }

  static HikariKitDateException _parseError(String? text, [String? errorCode]) =>
      HikariKitDateException(DateErrorKind.parse, '和暦として読めません', errorCode);

  static HikariKitDateException _invalid(String message, [String? errorCode]) =>
      HikariKitDateException(DateErrorKind.invalid, message, errorCode);
}
