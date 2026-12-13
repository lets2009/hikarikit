// 実行役（runner/runner.dart）が呼ぶ「時刻」モジュールの関数の表。公開 API の一部ではない。
import '../bizcore/runner_support.dart';
import 'clock.dart';
import 'duration.dart';
import 'time_datetime.dart';

Map<String, RunnerFn> timeFunctions() => {
      'time.clock.parse': rf('string', 'string', (a) => TimeClock.parse(as_(a[0]))),
      'time.clock.format': rf('string enum', 'string', (a) => TimeClock.format(as_(a[0]), ai(a[1]))),
      'time.clock.to_minutes': rf('string', 'int', (a) => TimeClock.toMinutes(as_(a[0]))),
      'time.clock.from_minutes': rf('long', 'string', (a) => TimeClock.fromMinutes(ai(a[0]))),
      'time.clock.diff_minutes':
          rf('string string bool', 'int', (a) => TimeClock.diffMinutes(as_(a[0]), as_(a[1]), ab(a[2]))),
      'time.clock.add_minutes': rf('string long', 'string', (a) => TimeClock.addMinutes(as_(a[0]), ai(a[1]))),
      'time.clock.overlap_minutes': rf('string string string string', 'int',
          (a) => TimeClock.overlapMinutes(as_(a[0]), as_(a[1]), as_(a[2]), as_(a[3]))),
      'time.duration.parse': rf('string', 'int', (a) => TimeDuration.parse(as_(a[0]))),
      'time.duration.format': rf('long enum', 'string', (a) => TimeDuration.format(ai(a[0]), ai(a[1]))),
      'time.duration.to_decimal':
          rf('long int enum', 'string', (a) => TimeDuration.toDecimal(ai(a[0]), ai(a[1]), ai(a[2]))),
      'time.duration.from_decimal': rf('string enum', 'int', (a) => TimeDuration.fromDecimal(as_(a[0]), ai(a[1]))),
      'time.duration.hms_to_seconds': rf('string', 'int', (a) => TimeDuration.hmsToSeconds(as_(a[0]))),
      'time.duration.seconds_to_hms': rf('long', 'string', (a) => TimeDuration.secondsToHms(ai(a[0]))),
      'time.duration.round_minutes':
          rf('long int enum', 'long', (a) => TimeDuration.roundMinutes(ai(a[0]), ai(a[1]), ai(a[2]))),
      'time.datetime.add_minutes': rf('string long', 'string', (a) => TimeDateTime.addMinutes(as_(a[0]), ai(a[1]))),
      'time.datetime.diff_minutes': rf('string string', 'long', (a) => TimeDateTime.diffMinutes(as_(a[0]), as_(a[1]))),
    };
