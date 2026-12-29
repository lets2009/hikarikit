// 時刻のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 時刻のエラー番号
abstract final class TimeErrorCodes {
  /// 時刻が HH:MM の形ではありません
  static const String clockFormat = 'HK-TIME-0001';

  /// 分・秒が 00〜59 の外です
  static const String minuteOver59 = 'HK-TIME-0002';

  /// 時が 00〜47 の外です
  static const String clockHourOutOfRange = 'HK-TIME-0003';

  /// 時刻・時間の書き方が読み取れません
  static const String unreadable = 'HK-TIME-0004';

  /// 午前・午後の時が 0〜11 の外です
  static const String badAmpmHour = 'HK-TIME-0005';

  /// 24 時以上は午前・午後で表せません
  static const String ampmNotAllowed = 'HK-TIME-0006';

  /// 小数点以下の桁数が 0〜4 の外です
  static const String badDecimalDigits = 'HK-TIME-0007';

  /// 丸める単位が 1〜1440 分の外です
  static const String badRoundUnit = 'HK-TIME-0008';

  /// 分・結果が 00:00〜47:59 の外です
  static const String clockResultOutOfRange = 'HK-TIME-0009';

  /// 足す分の絶対値が大きすぎます
  static const String addMinutesTooLarge = 'HK-TIME-0010';

  /// 終了が開始より前です
  static const String timePeriodReversed = 'HK-TIME-0011';

  /// 時間が 99999 時間 59 分の外です
  static const String durationOutOfRange = 'HK-TIME-0012';

  /// 小数の時間が分で割り切れません
  static const String notWholeMinute = 'HK-TIME-0013';

  /// 日時が YYYY-MM-DD HH:MM の形ではありません
  static const String datetimeFormat = 'HK-TIME-0014';

  /// 日時の時刻が不正です
  static const String badDatetimeTime = 'HK-TIME-0015';

  /// 日時が範囲の外です
  static const String datetimeOutOfRange = 'HK-TIME-0016';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class TimeErrorLook {
  static const String clockParse = 'text|HK-TIME-0004=0';
  static const String clockFormat = 'time,style=|HK-COM-0001=1 HK-TIME-0001=0';
  static const String clockToMinutes = 'time|HK-TIME-0001=0';
  static const String clockFromMinutes = 'minutes|HK-COM-0005=0 HK-TIME-0009=0';
  static const String clockDiffMinutes = 'from,to,overnight=|HK-TIME-0001=0.1';
  static const String clockAddMinutes = 'time,minutes|HK-COM-0005=1 HK-TIME-0001=0 HK-TIME-0009=1 HK-TIME-0010=1';
  static const String clockOverlapMinutes = 'a_from,a_to,b_from,b_to|HK-TIME-0001=0.1.2.3';
  static const String durationParse = 'text|HK-TIME-0004=0';
  static const String durationFormat = 'minutes,style=|HK-COM-0001=1 HK-COM-0005=0 HK-TIME-0012=0';
  static const String durationToDecimal = 'minutes,digits=,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-TIME-0007=1 HK-TIME-0012=0';
  static const String durationFromDecimal = 'text,mode=|HK-COM-0001=1 HK-TIME-0004=0 HK-TIME-0012=0';
  static const String durationHmsToSeconds = 'text|HK-TIME-0004=0';
  static const String durationSecondsToHms = 'seconds|HK-COM-0005=0 HK-TIME-0012=0';
  static const String durationRoundMinutes = 'minutes,unit=,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-TIME-0008=1 HK-TIME-0012=0';
  static const String datetimeAddMinutes = 'datetime,minutes|HK-COM-0005=1 HK-TIME-0010=1 HK-TIME-0014=0';
  static const String datetimeDiffMinutes = 'from,to|HK-TIME-0014=0.1';
}
