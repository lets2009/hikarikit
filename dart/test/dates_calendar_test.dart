import 'package:hikarikit/hikarikit.dart';
import 'package:test/test.dart';

import 'dates_calc_test.dart' show ExtCall, extCheckFunctions, extDate, extInt, extWireDates, extWireNull, extWireTable;

final _tables = [
  'dates_ext_calendar_def.tsv',
  'dates_ext_calendar_move.tsv',
  'dates_ext_calendar_count.tsv',
  'dates_ext_holidays.tsv',
  'dates_ext_hours.tsv',
];

final Map<String, ExtCall> _fns = {
  'dates.calendar.normalize': (a) => CompanyCalendar.normalize(a[0]),
  'dates.calendar.is_business_day': (a) => '${CompanyCalendar.isBusinessDay(extDate(a[0]), a[1])}',
  'dates.calendar.closed_reason': (a) => extWireNull(CompanyCalendar.closedReason(extDate(a[0]), a[1])),
  'dates.calendar.next_business_day': (a) => CompanyCalendar.nextBusinessDay(extDate(a[0]), a[1]).toString(),
  'dates.calendar.prev_business_day': (a) => CompanyCalendar.prevBusinessDay(extDate(a[0]), a[1]).toString(),
  'dates.calendar.add_business_days': (a) =>
      CompanyCalendar.addBusinessDays(extDate(a[0]), extInt(a[1]), a[2]).toString(),
  'dates.calendar.adjust': (a) => CompanyCalendar.adjust(extDate(a[0]), extInt(a[1]), a[2]).toString(),
  'dates.calendar.count_business_days': (a) =>
      '${CompanyCalendar.countBusinessDays(extDate(a[0]), extDate(a[1]), a[2])}',
  'dates.calendar.list_business_days': (a) =>
      extWireDates(CompanyCalendar.listBusinessDays(extDate(a[0]), extDate(a[1]), a[2])),
  'dates.calendar.list_closed_days': (a) =>
      extWireTable(CompanyCalendar.listClosedDays(extDate(a[0]), extDate(a[1]), a[2])),
  'dates.calendar.business_days_in_month': (a) =>
      '${CompanyCalendar.businessDaysInMonth(extInt(a[0]), extInt(a[1]), a[2])}',
  'dates.calendar.nth_business_day': (a) =>
      CompanyCalendar.nthBusinessDay(extInt(a[0]), extInt(a[1]), extInt(a[2]), a[3]).toString(),
  'dates.calendar.last_business_day': (a) =>
      CompanyCalendar.lastBusinessDay(extInt(a[0]), extInt(a[1]), a[2]).toString(),
  'dates.calendar.add_business_minutes': (a) =>
      CompanyCalendar.addBusinessMinutes(a[0], extInt(a[1]), a[2], a[3]),
  'dates.calendar.business_minutes_between': (a) =>
      '${CompanyCalendar.businessMinutesBetween(a[0], a[1], a[2], a[3])}',
  'dates.holidays.list_year': (a) => extWireTable(HolidayList.listYear(extInt(a[0]))),
  'dates.holidays.list_range': (a) => extWireTable(HolidayList.listRange(extDate(a[0]), extDate(a[1]))),
  'dates.holidays.next_holiday': (a) => extWireTable([HolidayList.nextHoliday(extDate(a[0]))]),
};

void main() {
  test('全関数の正解表（18 関数）', () {
    expect(_fns.length, 18);
    final n = extCheckFunctions(_tables, _fns);
    expect(n, greaterThan(1500));
  });

  test('定義の誤りは場所つき', () {
    try {
      CompanyCalendar.normalize('base=std;yearly=12-29..01-03,13-01');
      fail('通ってしまった');
    } on HikariKitCalendarException catch (e) {
      expect(e.kind, DateErrorKind.invalid);
      expect(e.where, 'yearly:2');
    }
    try {
      CompanyCalendar.normalize('foo=1');
      fail('通ってしまった');
    } on HikariKitCalendarException catch (e) {
      expect(e.where, 'foo');
    }
    try {
      CompanyCalendar.adjust(Ymd(2026, 1, 1), 9, 'base=std');
      fail('通ってしまった');
    } on HikariKitCalendarException catch (e) {
      expect(e.where, isNull); // 場所が無いときは null（空文字と区別する）
    }
    // 場所つきの誤りも HikariKitDateException の一種として受けられる
    expect(() => CompanyCalendar.normalize('foo=1'), throwsA(isA<HikariKitDateException>()));
  });

  test('日付型で受け渡す', () {
    expect(CompanyCalendar.addBusinessDays(Ymd(2026, 12, 25), 3, 'base=std'), Ymd(2026, 12, 30));
    expect(CompanyCalendar.closedReason(Ymd(2026, 12, 10), 'base=std'), isNull);
    expect(CompanyCalendar.closedReason(Ymd(2026, 12, 12), 'base=std'), '土曜');
    expect(HolidayList.nextHoliday(Ymd(2026, 12, 9)), ['2027-01-01', '元日']);
  });

  test('全部休みの定義は 3,700 日で見つからない', () {
    expect(() => CompanyCalendar.nextBusinessDay(Ymd(2026, 1, 1), 'weekly=mon,tue,wed,thu,fri,sat,sun'),
        throwsA(isA<HikariKitDateException>()));
  });
}
