// 時刻モジュールのテスト（全言語共通の正解表 time_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/bizcore/errors.dart';
import 'package:hikarikit/src/time/clock.dart';
import 'package:hikarikit/src/time/duration.dart';
import 'package:hikarikit/src/time/runner_time.dart';
import 'package:hikarikit/src/time/time_datetime.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = timeFunctions();
    expect(fns.length, 16);
    final n = checkWire(['time_clock.tsv', 'time_duration.tsv', 'time_datetime.tsv'], fns);
    expect(n > 500, isTrue);
  });

  test('時刻の読み書き', () {
    expect(TimeClock.parse('午後3時30分'), '15:30');
    expect(TimeClock.parse('２５：３０'), '25:30');
    expect(TimeClock.format('13:30', 3), '13時半');
    expect(TimeClock.diffMinutes('22:00', '06:00', true), 480);
  });

  test('時間と日時', () {
    expect(TimeDuration.parse('7.75時間'), 465);
    expect(TimeDuration.toDecimal(465, 2, 0), '7.75');
    expect(TimeDateTime.addMinutes('2026-12-31 23:30', 45), '2027-01-01 00:15');
    expect(TimeDateTime.diffMinutes('2026-12-10 22:00', '2026-12-11 06:00'), 480);
  });

  test('エラーの種類', () {
    void kind(void Function() f, ErrorKind k) {
      try {
        f();
        fail('例外が出ませんでした');
      } on HikariKitError catch (e) {
        expect(e.kind, k);
      }
    }

    kind(() => TimeClock.parse('abc'), ErrorKind.parse);
    kind(() => TimeClock.parse('09:60'), ErrorKind.invalid);
    kind(() => TimeClock.parse('48:00'), ErrorKind.range);
    kind(() => TimeClock.format('09:05', 9), ErrorKind.invalid);
  });
}
