// 日時（`YYYY-MM-DD HH:MM`）の足し引き。0001-01-01 00:00〜9999-12-31 23:59。関数 id `time.datetime.*`。
import '../bizcore/errors.dart';
import '../bizcore/num.dart';
import '../bizcore/table.dart';
import '../dates_calc/core.dart';
import 'time_text.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// time.datetime.add_minutes の分の絶対値の上限（超えたら !RANGE）
const int _addLimit = 10000000000;

/// `YYYY-MM-DD HH:MM`（時は 00〜23）→ 0001-01-01 00:00 からの分。形の誤りは !INVALID。
int _parseDt(String text) {
  final s = cps(text);
  if (s.length != 16 || s[10] != 0x20 || s[13] != 0x3A || !isAsciiDigitsR(s, 11, 13) || !isAsciiDigitsR(s, 14, 16)) {
    throw invalid(null, 'YYYY-MM-DD HH:MM の形ではありません', TimeErrorCodes.datetimeFormat);
  }
  final n = DatesCore.parseIso(s.sublist(0, 10));
  final h = digitsValue(s, 11, 13), m = digitsValue(s, 14, 16);
  if (h > 23 || m > 59) throw invalid(null, '時刻が不正です', TimeErrorCodes.badDatetimeTime);
  return n * 1440 + h * 60 + m;
}

/// 日時の足し引き（関数 id `time.datetime.*`）。日時は `YYYY-MM-DD HH:MM` の文字列。
abstract final class TimeDateTime {
  /// 日時に分（負も可）を足す。0001-01-01 00:00〜9999-12-31 23:59 の外、または分の絶対値が 10^10 を超えたら !RANGE。
  static String addMinutes(String datetimeText, int minutes) {
    try {
      return _origAddMinutes(datetimeText, minutes);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.datetimeAddMinutes, [datetimeText, minutes]);
      rethrow;
    }
  }

  static String _origAddMinutes(String datetimeText, int minutes) {
    var t = _parseDt(datetimeText);
    if (minutes > _addLimit || minutes < -_addLimit) throw rangeError('分が大きすぎます', TimeErrorCodes.addMinutesTooLarge);
    t += minutes;
    final n = fdiv(t, 1440), hm = fmod(t, 1440);
    if (n < DatesCore.minOrd || n > DatesCore.maxOrd) throw rangeError('日時が範囲の外です', TimeErrorCodes.datetimeOutOfRange);
    return '${DatesCore.fmtDate(n)} ${z2(hm ~/ 60)}:${z2(hm % 60)}';
  }

  /// 2 つの日時の間の分（終了 − 開始。終了が前なら負）。
  static int diffMinutes(String fromDatetime, String toDatetime) {
    try {
      return _origDiffMinutes(fromDatetime, toDatetime);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.datetimeDiffMinutes, [fromDatetime, toDatetime]);
      rethrow;
    }
  }

  static int _origDiffMinutes(String fromDatetime, String toDatetime) {
    final a = _parseDt(fromDatetime);
    final b = _parseDt(toDatetime);
    return b - a;
  }
}
