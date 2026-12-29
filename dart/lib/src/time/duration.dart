// 時間（長さ）。分の整数で持つ（0〜5,999,999 分＝99999 時間 59 分）。関数 id `time.duration.*`。
import '../bizcore/errors.dart';
import '../bizcore/num.dart';
import 'time_text.dart';
import '../bizcore/error_codes.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 時間の上限（99999 時間 59 分）
const int durMax = 5999999;

/// 秒の上限
const int secMax = (durMax + 1) * 60 - 1;

bool _dig(String s) => isAsciiDigits(s);

/// 時間の書き方 → 分（上限は呼ぶ側が見る。7 桁の分だけ先に !RANGE）。
int durationMinutes(String text) {
  final s = readText(text);
  final colon = s.indexOf(':');
  if (colon >= 0) {
    final h = s.substring(0, colon), mm = s.substring(colon + 1);
    if (!(h.isNotEmpty && h.length <= 5 && _dig(h) && mm.length == 2 && _dig(mm))) throw parseError('読み取れません', null, TimeErrorCodes.unreadable);
    if (int.parse(mm) > 59) throw invalid(null, '分は 00〜59 です', TimeErrorCodes.minuteOver59);
    return int.parse(h) * 60 + int.parse(mm);
  }
  final ti = s.indexOf('時間');
  if (ti >= 0) {
    final hp = s.substring(0, ti), rest = s.substring(ti + 2);
    final dot = hp.indexOf('.');
    if (dot >= 0) {
      final ip = hp.substring(0, dot), fp = hp.substring(dot + 1);
      if (rest != '' || !_dig(ip) || ip.length > 5 || !_dig(fp)) throw parseError('読み取れません', null, TimeErrorCodes.unreadable);
      if (fp.length > 4) throw invalid(null, '小数点以下は 4 桁までです', BizcoreErrorCodes.tooManyDecimals);
      final d = tenPow(fp.length);
      final num = (int.parse(ip) * d + int.parse(fp)) * 60;
      if (num % d != 0) throw invalid(null, '分で割り切れません（丸めるなら from_decimal）', TimeErrorCodes.notWholeMinute);
      return num ~/ d;
    }
    if (!(_dig(hp) && hp.length <= 5)) throw parseError('読み取れません', null, TimeErrorCodes.unreadable);
    final h = int.parse(hp);
    if (rest.isEmpty) return h * 60;
    if (rest == '半') return h * 60 + 30;
    if (rest.endsWith('分') && rest.length - 1 >= 1 && rest.length - 1 <= 2 && _dig(rest.substring(0, rest.length - 1))) {
      final m = int.parse(rest.substring(0, rest.length - 1));
      if (m > 59) throw invalid(null, '分は 0〜59 です', TimeErrorCodes.minuteOver59);
      return h * 60 + m;
    }
    throw parseError('読み取れません', null, TimeErrorCodes.unreadable);
  }
  if (s.endsWith('分') && s.length - 1 >= 1 && s.length - 1 <= 7 && _dig(s.substring(0, s.length - 1))) {
    final v = int.parse(s.substring(0, s.length - 1));
    if (v > durMax) throw rangeError('時間が大きすぎます', TimeErrorCodes.durationOutOfRange);
    return v;
  }
  throw parseError('読み取れません', null, TimeErrorCodes.unreadable);
}

/// 時間（長さ）の読み書きと換算（関数 id `time.duration.*`）。時間は分の整数。
abstract final class TimeDuration {
  /// 時間の書き方（7:30・7時間30分・7時間半・7.75時間・450分。全角数字も読む）を分にする。
  /// 読めない形は !PARSE、小数が分で割り切れないものは !INVALID、99999 時間 59 分の外は !RANGE。
  static int parse(String text) {
    try {
      return _origParse(text);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.durationParse, [text]);
      rethrow;
    }
  }

  static int _origParse(String text) {
    final v = durationMinutes(text);
    if (v > durMax) throw rangeError('時間が大きすぎます', TimeErrorCodes.durationOutOfRange);
    return v;
  }

  /// 分を時間の書き方にする。style: 0 H:MM・1 HH:MM・2 H時間M分・3 0 の位を省く。0〜5,999,999 分。
  static String format(int minutes, int style) {
    try {
      return _origFormat(minutes, style);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.durationFormat, [minutes, style]);
      rethrow;
    }
  }

  static String _origFormat(int minutes, int style) {
    if (style < 0 || style > 3) throw invalid(null, '書き方の番号が不正です', ComErrorCodes.badEnum);
    if (minutes < 0 || minutes > durMax) throw rangeError('分は 0〜5999999 です', TimeErrorCodes.durationOutOfRange);
    final h = minutes ~/ 60, m = minutes % 60;
    switch (style) {
      case 0:
        return '$h:${z2(m)}';
      case 1:
        return '${z2(h)}:${z2(m)}';
      case 2:
        return '$h時間$m分';
    }
    if (h == 0) return '$m分';
    return m == 0 ? '$h時間' : '$h時間$m分';
  }

  /// 分を小数の時間にする（例: 465 分 → `7.75`）。[digits] は小数点以下の桁数（0〜4）、[mode] は端数処理（0〜3）。
  static String toDecimal(int minutes, int digits, int mode) {
    try {
      return _origToDecimal(minutes, digits, mode);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.durationToDecimal, [minutes, digits, mode]);
      rethrow;
    }
  }

  static String _origToDecimal(int minutes, int digits, int mode) {
    checkRoundMode(mode);
    if (digits < 0 || digits > 4) throw invalid(null, '桁数は 0〜4 です', TimeErrorCodes.badDecimalDigits);
    if (minutes < 0 || minutes > durMax) throw rangeError('分は 0〜5999999 です', TimeErrorCodes.durationOutOfRange);
    final d = tenPow(digits);
    final v = roundDiv(minutes * d, 60, mode);
    if (digits == 0) return '$v';
    return '${v ~/ d}.${(v % d).toString().padLeft(digits, '0')}';
  }

  /// 小数の時間（`7.75`。全角数字も読む）を分にする。小数点以下は 4 桁まで。
  static int fromDecimal(String text, int mode) {
    try {
      return _origFromDecimal(text, mode);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.durationFromDecimal, [text, mode]);
      rethrow;
    }
  }

  static int _origFromDecimal(String text, int mode) {
    checkRoundMode(mode);
    final s = readText(text);
    final di = s.indexOf('.');
    final ip = di >= 0 ? s.substring(0, di) : s;
    final dot = di >= 0;
    final fp = di >= 0 ? s.substring(di + 1) : '';
    if (!_dig(ip) || (dot && !_dig(fp))) throw parseError('読み取れません', null, TimeErrorCodes.unreadable);
    if (fp.length > 4) throw invalid(null, '小数点以下は 4 桁までです', BizcoreErrorCodes.tooManyDecimals);
    if (ip.length > 5) throw rangeError('時間が大きすぎます', TimeErrorCodes.durationOutOfRange);
    final d = tenPow(fp.length);
    return roundDiv((int.parse(ip) * d + (dot ? int.parse(fp) : 0)) * 60, d, mode);
  }

  /// `H:MM:SS` を秒にする（全角数字も読む）。読めない形は !PARSE、分・秒が 60 以上は !INVALID。
  static int hmsToSeconds(String text) {
    try {
      return _origHmsToSeconds(text);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.durationHmsToSeconds, [text]);
      rethrow;
    }
  }

  static int _origHmsToSeconds(String text) {
    final s = readText(text);
    final parts = s.split(':');
    if (parts.length != 3) throw parseError('読み取れません', null, TimeErrorCodes.unreadable);
    final h = parts[0], m = parts[1], sec = parts[2];
    if (!(h.isNotEmpty && h.length <= 5 && _dig(h) && m.length == 2 && _dig(m) && sec.length == 2 && _dig(sec))) {
      throw parseError('読み取れません', null, TimeErrorCodes.unreadable);
    }
    if (int.parse(m) > 59 || int.parse(sec) > 59) throw invalid(null, '分・秒は 00〜59 です', TimeErrorCodes.minuteOver59);
    return int.parse(h) * 3600 + int.parse(m) * 60 + int.parse(sec);
  }

  /// 秒を `H:MM:SS` にする。0〜359,999,999 秒の外は !RANGE。
  static String secondsToHms(int seconds) {
    try {
      return _origSecondsToHms(seconds);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.durationSecondsToHms, [seconds]);
      rethrow;
    }
  }

  static String _origSecondsToHms(int seconds) {
    if (seconds < 0 || seconds > secMax) throw rangeError('秒は 0〜359999999 です', TimeErrorCodes.durationOutOfRange);
    return '${seconds ~/ 3600}:${z2(seconds ~/ 60 % 60)}:${z2(seconds % 60)}';
  }

  /// 分を [unit] 分（1〜1440）の単位に丸める（例: 62 分を 15 分単位で切り上げ → 75）。
  static int roundMinutes(int minutes, int unit, int mode) {
    try {
      return _origRoundMinutes(minutes, unit, mode);
    } catch (lookErr) {
      lookAt(lookErr, TimeErrorLook.durationRoundMinutes, [minutes, unit, mode]);
      rethrow;
    }
  }

  static int _origRoundMinutes(int minutes, int unit, int mode) {
    checkRoundMode(mode);
    if (unit < 1 || unit > 1440) throw invalid(null, '単位は 1〜1440 分です', TimeErrorCodes.badRoundUnit);
    if (minutes < 0 || minutes > durMax) throw rangeError('分は 0〜5999999 です', TimeErrorCodes.durationOutOfRange);
    return roundDiv(minutes, unit, mode) * unit;
  }
}
