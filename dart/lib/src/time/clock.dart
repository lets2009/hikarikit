// 時刻（HH:MM）。00:00〜47:59（25:30 のように翌日にかかる時刻を書ける）。関数 id `time.clock.*`。
import '../bizcore/errors.dart';
import '../bizcore/num.dart';
import '../bizcore/table.dart';
import 'time_text.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 時刻の上限（47:59 を 0:00 からの分で）
const int clockMax = 2879;

/// time.clock.add_minutes の分の絶対値の上限（超えたら !RANGE）
const int _addLimit = 10000000;

/// `HH:MM`（半角・ゼロ埋め・時は 00〜47）→ 0:00 からの分。形の誤り・分が 60 以上は !INVALID、時が 48 以上は !RANGE。
int clockMinutes(String text) {
  final t = cps(text);
  if (t.length != 5 || t[2] != 0x3A || !isAsciiDigitsR(t, 0, 2) || !isAsciiDigitsR(t, 3, 5)) {
    throw invalid(null, 'HH:MM の形ではありません', TimeErrorCodes.clockFormat);
  }
  final h = digitsValue(t, 0, 2), m = digitsValue(t, 3, 5);
  if (m > 59) throw invalid(null, '分は 00〜59 です', TimeErrorCodes.minuteOver59);
  if (h > 47) throw rangeError('時は 00〜47 です', TimeErrorCodes.clockHourOutOfRange);
  return h * 60 + m;
}

String formatClock(int t) => '${z2(t ~/ 60)}:${z2(t % 60)}';

/// 時刻の読み書きと計算（関数 id `time.clock.*`）。時刻は `HH:MM` の文字列。
abstract final class TimeClock {
  /// 時刻の書き方（9:05・0905・9時5分・9時半・午後3時30分・25:30。全角数字も読む）を `HH:MM` にする。
  /// 読めない形は !PARSE、分が 60 以上は !INVALID、時が 48 以上は !RANGE。午前・午後は 0〜11 時。
  static String parse(String text) {
    try {
      return _origParse(text);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.clockParse, [text]);
      rethrow;
    }
  }

  static String _origParse(String text) {
    var s = readText(text);
    int? ampm;
    if (s.startsWith('午前')) {
      ampm = 0;
      s = s.substring(2);
    } else if (s.startsWith('午後')) {
      ampm = 1;
      s = s.substring(2);
    }
    int hh, m;
    final colon = s.indexOf(':');
    final ji = s.indexOf('時');
    if (colon >= 0) {
      final h = s.substring(0, colon), mm = s.substring(colon + 1);
      if (!(h.isNotEmpty && h.length <= 2 && isAsciiDigits(h) && mm.length == 2 && isAsciiDigits(mm))) {
        throw parseError('読み取れません', null, TimeErrorCodes.unreadable);
      }
      hh = int.parse(h);
      m = int.parse(mm);
    } else if (ji >= 0) {
      final h = s.substring(0, ji), rest = s.substring(ji + 1);
      if (!(h.isNotEmpty && h.length <= 2 && isAsciiDigits(h))) throw parseError('読み取れません', null, TimeErrorCodes.unreadable);
      hh = int.parse(h);
      if (rest.isEmpty) {
        m = 0;
      } else if (rest == '半') {
        m = 30;
      } else if (rest.endsWith('分') &&
          rest.length - 1 >= 1 &&
          rest.length - 1 <= 2 &&
          isAsciiDigits(rest.substring(0, rest.length - 1))) {
        m = int.parse(rest.substring(0, rest.length - 1));
      } else {
        throw parseError('読み取れません', null, TimeErrorCodes.unreadable);
      }
    } else if (s.length == 4 && isAsciiDigits(s) && ampm == null) {
      hh = int.parse(s.substring(0, 2));
      m = int.parse(s.substring(2));
    } else {
      throw parseError('読み取れません', null, TimeErrorCodes.unreadable);
    }
    if (m > 59) throw invalid(null, '分は 00〜59 です', TimeErrorCodes.minuteOver59);
    if (ampm != null) {
      if (hh > 11) throw invalid(null, '午前・午後は 0〜11 時です', TimeErrorCodes.badAmpmHour);
      hh += 12 * ampm;
    } else if (hh > 47) {
      throw rangeError('時は 00〜47 です', TimeErrorCodes.clockHourOutOfRange);
    }
    return formatClock(hh * 60 + m);
  }

  /// 時刻を指定の書き方にする。style: 0 HH:MM・1 H:MM・2 H時M分・3 H時（0 分は省く・30 分は半）・4 午前午後（24 時未満だけ）。
  static String format(String time, int style) {
    try {
      return _origFormat(time, style);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.clockFormat, [time, style]);
      rethrow;
    }
  }

  static String _origFormat(String time, int style) {
    if (style < 0 || style > 4) throw invalid(null, '書き方の番号が不正です', ComErrorCodes.badEnum);
    final t = clockMinutes(time);
    final h = t ~/ 60, m = t % 60;
    switch (style) {
      case 0:
        return '${z2(h)}:${z2(m)}';
      case 1:
        return '$h:${z2(m)}';
      case 2:
        return '$h時$m分';
      case 3:
        if (m == 0) return '$h時';
        if (m == 30) return '$h時半';
        return '$h時$m分';
    }
    if (h >= 24) throw rangeError('午前・午後は 24 時未満だけです', TimeErrorCodes.ampmNotAllowed);
    return '${h < 12 ? '午前' : '午後'}${h % 12}時$m分';
  }

  /// 時刻を 0:00 からの分にする（00:00〜47:59）。
  static int toMinutes(String time) {
    try {
      return _origToMinutes(time);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.clockToMinutes, [time]);
      rethrow;
    }
  }

  static int _origToMinutes(String time) => clockMinutes(time);

  /// 0:00 からの分（0〜2879）を時刻にする。外は !RANGE。
  static String fromMinutes(int minutes) {
    try {
      return _origFromMinutes(minutes);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.clockFromMinutes, [minutes]);
      rethrow;
    }
  }

  static String _origFromMinutes(int minutes) {
    if (minutes < 0 || minutes > clockMax) throw rangeError('分は 0〜2879 です', TimeErrorCodes.clockResultOutOfRange);
    return formatClock(minutes);
  }

  /// 2 つの時刻の間の分。[overnight] が false で終了が前なら !INVALID、true なら翌日とみなす。
  static int diffMinutes(String fromTime, String toTime, bool overnight) {
    try {
      return _origDiffMinutes(fromTime, toTime, overnight);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.clockDiffMinutes, [fromTime, toTime]);
      rethrow;
    }
  }

  static int _origDiffMinutes(String fromTime, String toTime, bool overnight) {
    final x = clockMinutes(fromTime), y = clockMinutes(toTime);
    if (y < x) {
      if (!overnight) throw invalid(null, '終了が開始より前です', TimeErrorCodes.timePeriodReversed);
      return y + 1440 - x;
    }
    return y - x;
  }

  /// 時刻に分（負も可）を足す。結果が 00:00〜47:59 の外、または分の絶対値が 10,000,000 を超えたら !RANGE。
  static String addMinutes(String time, int minutes) {
    try {
      return _origAddMinutes(time, minutes);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.clockAddMinutes, [time, minutes]);
      rethrow;
    }
  }

  static String _origAddMinutes(String time, int minutes) {
    final t = clockMinutes(time);
    if (minutes > _addLimit || minutes < -_addLimit) throw rangeError('分が大きすぎます', TimeErrorCodes.addMinutesTooLarge);
    final r = t + minutes;
    if (r < 0 || r > clockMax) throw rangeError('結果が 00:00〜47:59 の外です', TimeErrorCodes.clockResultOutOfRange);
    return formatClock(r);
  }

  /// 2 つの時間帯の重なる分。開始が終了より後なら !INVALID。
  static int overlapMinutes(String aFrom, String aTo, String bFrom, String bTo) {
    try {
      return _origOverlapMinutes(aFrom, aTo, bFrom, bTo);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.clockOverlapMinutes, [aFrom, aTo, bFrom, bTo]);
      rethrow;
    }
  }

  static int _origOverlapMinutes(String aFrom, String aTo, String bFrom, String bTo) {
    final x1 = clockMinutes(aFrom), x2 = clockMinutes(aTo), y1 = clockMinutes(bFrom), y2 = clockMinutes(bTo);
    if (x1 > x2 || y1 > y2) throw invalid(null, '開始が終了より後です', TimeErrorCodes.timePeriodReversed);
    final v = (x2 < y2 ? x2 : y2) - (x1 > y1 ? x1 : y1);
    return v < 0 ? 0 : v;
  }
}
