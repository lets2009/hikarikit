import 'package:hikarikit/hikarikit.dart';
import 'package:test/test.dart';

import 'dates_vectors.dart';
import 'vectors.dart';

String kindOf(Object e) => e is HikariKitDateException ? e.kindName : throw e;

String tryDate(Ymd Function() f) {
  try {
    return f().toString();
  } on HikariKitDateException catch (e) {
    return e.kindName;
  }
}

void main() {
  group('Ymd', () {
    test('日数・曜日・うるう年', () {
      expect(Ymd(1970, 1, 1).epochDay, 0);
      expect(Ymd(1970, 1, 1).weekday, DateTime.thursday);
      expect(Ymd(2026, 12, 9).weekday, DateTime.wednesday);
      expect(Ymd(2000, 2, 29).plusDays(1), Ymd(2000, 3, 1));
      expect(Ymd(2026, 3, 1).plusDays(-1), Ymd(2026, 2, 28));
      expect(Ymd(1, 1, 1).plusDays(-1), Ymd(0, 12, 31));
      expect(Ymd.fromEpochDay(Ymd(9999, 12, 31).epochDay), Ymd(9999, 12, 31));
      expect(Ymd(2026, 12, 8).daysUntil(Ymd(2027, 1, 1)), 24);
      expect(Ymd.parse('2026-12-08').toString(), '2026-12-08');
      expect(() => Ymd(2026, 2, 29), throwsA(isA<HikariKitDateException>()));
      expect(() => Ymd.parse('x'), throwsA(isA<HikariKitDateException>()));
    });

    test('全日で DateTime（UTC）と一致する', () {
      var u = DateTime.utc(1800, 1, 1);
      final end = DateTime.utc(2200, 1, 1);
      while (u.isBefore(end)) {
        final y = Ymd.fromDateTime(u);
        expect(y.weekday, u.weekday, reason: '$u');
        expect(y.epochDay, u.millisecondsSinceEpoch ~/ 86400000, reason: '$u');
        expect(y.toDateTime(), u);
        u = u.add(const Duration(days: 1));
      }
    });

    test('DateTime はタイムゾーンに左右されない（年月日の数字をそのまま取る）', () {
      expect(Ymd.fromDateTime(DateTime(2026, 12, 8, 23, 59)), Ymd(2026, 12, 8));
      expect(Ymd.fromDateTime(DateTime.utc(2026, 12, 8, 0, 0)), Ymd(2026, 12, 8));
    });
  });

  group('Wareki', () {
    test('書式', () {
      final f = Failures();
      for (final r in readCsv('wareki.csv')) {
        final d = Ymd.parse(r[0]);
        for (final st in WarekiStyle.values) {
          f.check(r[1 + st.index], tryDate2(() => Wareki.format(d, st)),
              '${r[0]} ${st.name}');
        }
      }
      f.verify();
    });

    test('読み取り', () {
      final f = Failures();
      for (final r in readCsv('wareki_parse.csv')) {
        f.check(r[1], tryDate(() => Wareki.parse(r[0])), '[${r[0]}]');
      }
      f.verify();
    });

    test('元号と年', () {
      expect(Wareki.eraOf(Ymd(2019, 5, 1)), Era.reiwa);
      expect(Wareki.eraYear(Ymd(2019, 5, 1)), 1);
      expect(Wareki.toDate(Era.showa, 64, 1, 7), Ymd(1989, 1, 7));
      expect(() => Wareki.toDate(Era.showa, 64, 1, 8),
          throwsA(predicate((e) => kindOf(e as Object) == 'INVALID')));
      expect(() => Wareki.parse(null),
          throwsA(predicate((e) => kindOf(e as Object) == 'PARSE')));
      expect(Wareki.format(Ymd(2026, 12, 8)), '令和8年12月8日');
      expect(Era.reiwa.code, 5);
    });
  });

  group('Holidays', () {
    test('内閣府の表と全日一致する', () {
      final expectMap = <Ymd, String>{};
      var maxYear = 0;
      for (final r in readCsv('holidays.csv')) {
        final d = Ymd.parse(r[0]);
        expectMap[d] = r[1];
        if (d.year > maxYear) maxYear = d.year;
      }
      final ng = <String>[];
      var days = 0;
      for (var d = Ymd(Holidays.minYear, 1, 1); d.year <= maxYear; d = d.plusDays(1)) {
        final e = expectMap[d];
        final g = Holidays.nameOf(d);
        if (e != g) ng.add('$d 期待=$e 結果=$g');
        if (Holidays.isHoliday(d) != (e != null)) ng.add('$d isHoliday');
        days++;
      }
      expect(ng.take(20).toList(), isEmpty);
      expect(days > 26000, isTrue);
    });

    test('範囲外は RANGE', () {
      expect(() => Holidays.nameOf(Ymd(1954, 12, 31)),
          throwsA(predicate((e) => kindOf(e as Object) == 'RANGE')));
      expect(() => Holidays.isHoliday(Ymd(2100, 1, 1)),
          throwsA(isA<HikariKitDateException>()));
    });

    test('公表前の年は予測として妥当な数', () {
      for (var y = 2028; y <= Holidays.maxYear; y++) {
        var cnt = 0;
        for (var d = Ymd(y, 1, 1); d.year == y; d = d.plusDays(1)) {
          if (Holidays.isHoliday(d)) cnt++;
        }
        expect(cnt >= 16 && cnt <= 22, isTrue, reason: '$y 年 $cnt');
      }
      expect(Holidays.nameOf(Ymd(2028, 1, 10)), '成人の日');
      expect(Holidays.nameOf(Ymd(2032, 9, 21)), '休日');
    });

    test('春分・秋分の整数計算は元の浮動小数点の式と同じ結果', () {
      for (var y = 1955; y <= 2099; y++) {
        final v = y <= 1979
            ? (20.8357 + 0.242194 * (y - 1980) - (y - 1983) ~/ 4).toInt()
            : (20.8431 + 0.242194 * (y - 1980) - (y - 1980) ~/ 4).toInt();
        final a = y <= 1979
            ? (23.2588 + 0.242194 * (y - 1980) - (y - 1983) ~/ 4).toInt()
            : (23.2488 + 0.242194 * (y - 1980) - (y - 1980) ~/ 4).toInt();
        expect(Holidays.vernalEquinox(y), v, reason: '春分 $y');
        expect(Holidays.autumnalEquinox(y), a, reason: '秋分 $y');
      }
    });
  });

  group('BusinessCalendar', () {
    test('営業日の判定', () {
      final f = Failures();
      for (final r in readCsv('bd_is.csv')) {
        final b = tryDate2(() => '${calendar(r[1], r[2]).isBusinessDay(Ymd.parse(r[0])) ? 1 : 0}');
        final got = b;
        f.check(r[3], '$got', 'is ${r[0]} flags=${r[1]}');
      }
      f.verify();
    });

    test('n 営業日後', () {
      final f = Failures();
      for (final r in readCsv('bd_add.csv')) {
        final got = tryDate(() => calendar(r[2], r[3]).addBusinessDays(Ymd.parse(r[0]), int.parse(r[1])));
        f.check(r[4], '$got', 'add ${r[0]} n=${r[1]} flags=${r[2]}');
      }
      f.verify();
    });

    test('寄せ', () {
      final f = Failures();
      for (final r in readCsv('bd_adjust.csv')) {
        final got = tryDate(() => calendar(r[2], r[3])
            .adjust(Ymd.parse(r[0]), Adjust.ofCode(int.parse(r[1]))));
        f.check(r[4], '$got', 'adjust ${r[0]} mode=${r[1]}');
      }
      f.verify();
    });

    test('営業日数', () {
      final f = Failures();
      for (final r in readCsv('bd_count.csv')) {
        final got = tryDate2(() => '${calendar(r[2], r[3]).countBusinessDays(Ymd.parse(r[0]), Ymd.parse(r[1]))}');
        f.check(r[4], '$got', 'count ${r[0]}〜${r[1]}');
      }
      f.verify();
    });

    test('締め日と支払日', () {
      final f = Failures();
      for (final r in readCsv('payment.csv')) {
        final got = tryDate(() => calendar(r[5], r[6]).paymentDate(Ymd.parse(r[0]), int.parse(r[1]),
            int.parse(r[2]), int.parse(r[3]), Adjust.ofCode(int.parse(r[4]))));
        f.check(r[7], '$got', 'payment ${r.join(',')}');
      }
      f.verify();
    });

    test('月の n 番目の営業日', () {
      final f = Failures();
      for (final r in readCsv('bd_nth.csv')) {
        final got = tryDate(() => calendar(r[3], r[4]).nthBusinessDayOfMonth(
            int.parse(r[0]), int.parse(r[1]), int.parse(r[2])));
        f.check(r[5], got, 'nth ${r[0]}-${r[1]} n=${r[2]} flags=${r[3]}');
      }
      f.verify();
      expect(BusinessCalendar.government.lastBusinessDayOfMonth(2026, 12), Ymd(2026, 12, 28));
      expect(BusinessCalendar.government.firstBusinessDayOfMonth(2027, 1), Ymd(2027, 1, 4));
    });

    test('エラー', () {
      expect(() => BusinessCalendar.standard.isBusinessDay(Ymd(2100, 1, 4)),
          throwsA(predicate((e) => kindOf(e as Object) == 'RANGE')));
      expect(BusinessCalendar.of(0).isBusinessDay(Ymd(2100, 1, 4)), isTrue);
      expect(() => BusinessCalendar.standard.addBusinessDays(Ymd(2099, 12, 30), 5),
          throwsA(isA<HikariKitDateException>()));
      expect(() => Adjust.ofCode(9), throwsA(isA<HikariKitDateException>()));
      expect(
          () => BusinessCalendar.standard
              .paymentDate(Ymd(2026, 1, 1), -1, 1, 0, Adjust.none),
          throwsA(isA<HikariKitDateException>()));
      // 毎日休み → 無限ループせず INVALID
      final all = <Ymd>[];
      for (var d = Ymd(2026, 1, 1); d.year == 2026; d = d.plusDays(1)) {
        all.add(d);
      }
      all.add(Ymd(2027, 1, 1));
      expect(
          () => BusinessCalendar.of(0).withClosedDays(all).addBusinessDays(Ymd(2025, 12, 31), 1),
          throwsA(predicate((e) => kindOf(e as Object) == 'INVALID')));
    });
  });

  group('Ages', () {
    test('満年齢', () {
      for (final r in readCsv('age.csv')) {
        expect(Ages.age(Ymd.parse(r[0]), Ymd.parse(r[1])), int.parse(r[2]),
            reason: '${r[0]} ${r[1]}');
      }
      expect(() => Ages.age(Ymd(2026, 12, 9), Ymd(2026, 12, 8)),
          throwsA(isA<HikariKitDateException>()));
    });

    test('入学年', () {
      for (final r in readCsv('school_entry.csv')) {
        expect(Ages.schoolEntryYear(Ymd.parse(r[0])), int.parse(r[1]), reason: r[0]);
      }
    });
  });
}

String tryDate2(String Function() f) {
  try {
    return f();
  } on HikariKitDateException catch (e) {
    return e.kindName;
  }
}
