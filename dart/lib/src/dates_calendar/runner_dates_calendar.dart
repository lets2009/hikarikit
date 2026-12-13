// 実行役（runner/runner.dart）が呼ぶ「会社のカレンダー」モジュールの関数の表。公開 API の一部ではない。
import '../dates_calc/core.dart';
import 'company_calendar.dart';
import 'hikarikit_calendar_exception.dart';
import 'holiday_list.dart';

typedef _F = (String, String, Object? Function(List<Object?>));

_F _f(String types, String ret, Object? Function(List<Object?> a) fn) => (
      types,
      ret,
      (a) {
        try {
          return fn(a);
        } on HikariKitCalendarException catch (e) {
          // 会社のカレンダーの定義の誤り: !INVALID@場所（場所が無ければ !INVALID）
          throw ('!${e.kindName}${e.where == null ? '' : '@${e.where}'}', e.message);
        } on HikariKitDateException catch (e) {
          throw ('!${e.kindName}', e.message);
        }
      }
    );

Ymd _d(Object? o) => Ymd.parse(o as String);
int _i(Object? o) => o as int;
String _s(Object? o) => o as String;

Map<String, _F> datesCalendarFunctions() => {
      'dates.calendar.normalize': _f('string', 'string', (a) => CompanyCalendar.normalize(_s(a[0]))),
      'dates.calendar.is_business_day':
          _f('date string', 'bool', (a) => CompanyCalendar.isBusinessDay(_d(a[0]), _s(a[1]))),
      'dates.calendar.closed_reason':
          _f('date string', 'string', (a) => CompanyCalendar.closedReason(_d(a[0]), _s(a[1]))),
      'dates.calendar.next_business_day':
          _f('date string', 'date', (a) => CompanyCalendar.nextBusinessDay(_d(a[0]), _s(a[1])).toString()),
      'dates.calendar.prev_business_day':
          _f('date string', 'date', (a) => CompanyCalendar.prevBusinessDay(_d(a[0]), _s(a[1])).toString()),
      'dates.calendar.add_business_days': _f('date int string', 'date',
          (a) => CompanyCalendar.addBusinessDays(_d(a[0]), _i(a[1]), _s(a[2])).toString()),
      'dates.calendar.adjust':
          _f('date enum string', 'date', (a) => CompanyCalendar.adjust(_d(a[0]), _i(a[1]), _s(a[2])).toString()),
      'dates.calendar.count_business_days': _f('date date string', 'int',
          (a) => CompanyCalendar.countBusinessDays(_d(a[0]), _d(a[1]), _s(a[2]))),
      'dates.calendar.list_business_days': _f('date date string', 'list:date', (a) => [
            for (final x in CompanyCalendar.listBusinessDays(_d(a[0]), _d(a[1]), _s(a[2]))) x.toString()
          ]),
      'dates.calendar.list_closed_days': _f('date date string', 'table',
          (a) => CompanyCalendar.listClosedDays(_d(a[0]), _d(a[1]), _s(a[2]))),
      'dates.calendar.business_days_in_month': _f('int int string', 'int',
          (a) => CompanyCalendar.businessDaysInMonth(_i(a[0]), _i(a[1]), _s(a[2]))),
      'dates.calendar.nth_business_day': _f('int int int string', 'date',
          (a) => CompanyCalendar.nthBusinessDay(_i(a[0]), _i(a[1]), _i(a[2]), _s(a[3])).toString()),
      'dates.calendar.last_business_day': _f('int int string', 'date',
          (a) => CompanyCalendar.lastBusinessDay(_i(a[0]), _i(a[1]), _s(a[2])).toString()),
      'dates.calendar.add_business_minutes': _f('string int string string', 'string',
          (a) => CompanyCalendar.addBusinessMinutes(_s(a[0]), _i(a[1]), _s(a[2]), _s(a[3]))),
      'dates.calendar.business_minutes_between': _f('string string string string', 'int',
          (a) => CompanyCalendar.businessMinutesBetween(_s(a[0]), _s(a[1]), _s(a[2]), _s(a[3]))),
      'dates.holidays.list_year': _f('int', 'table', (a) => HolidayList.listYear(_i(a[0]))),
      'dates.holidays.list_range': _f('date date', 'table', (a) => HolidayList.listRange(_d(a[0]), _d(a[1]))),
      'dates.holidays.next_holiday': _f('date', 'table', (a) => [HolidayList.nextHoliday(_d(a[0]))]),
    };
