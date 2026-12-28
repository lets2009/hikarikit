// 実行役（runner/runner.dart）が呼ぶ「日付」モジュールの関数の表。公開 API の一部ではない。
import 'adjust.dart';
import 'ages.dart';
import 'business_calendar.dart';
import 'holidays.dart';
import 'hikarikit_date_exception.dart';
import 'wareki.dart';
import 'ymd.dart';
import '../com_error_codes.dart';

typedef _F = (String, String, Object? Function(List<Object?>));

_F _f(String types, String ret, Object? Function(List<Object?> a) fn) => (
      types,
      ret,
      (a) {
        try {
          return fn(a);
        } on HikariKitDateException catch (e) {
          throw ('!${e.kindName}', e.message);
        }
      }
    );

Ymd _d(Object? o) => Ymd.parse(o as String);

BusinessCalendar _cal(Object? flags, Object? closed) =>
    BusinessCalendar.of(flags as int).withClosedDays([for (final x in closed as List) _d(x)]);

WarekiStyle _style(int code) {
  if (code < 0 || code >= WarekiStyle.values.length) {
    throw ('!INVALID', '[${ComErrorCodes.badEnum}] 列挙の番号が不正です: $code');
  }
  return WarekiStyle.values[code];
}

Map<String, _F> datesFunctions() => {
      'dates.wareki.format': _f('date enum', 'string', (a) => Wareki.format(_d(a[0]), _style(a[1] as int))),
      'dates.wareki.parse': _f('string', 'date', (a) => Wareki.parse(a[0] as String).toString()),
      'dates.holidays.name_of': _f('date', 'string', (a) => Holidays.nameOf(_d(a[0]))),
      'dates.holidays.is_holiday': _f('date', 'bool', (a) => Holidays.isHoliday(_d(a[0]))),
      'dates.business_calendar.is_business_day':
          _f('date int list:date', 'bool', (a) => _cal(a[1], a[2]).isBusinessDay(_d(a[0]))),
      'dates.business_calendar.add_business_days': _f('date int int list:date', 'date',
          (a) => _cal(a[2], a[3]).addBusinessDays(_d(a[0]), a[1] as int).toString()),
      'dates.business_calendar.adjust': _f('date enum int list:date', 'date',
          (a) => _cal(a[2], a[3]).adjust(_d(a[0]), Adjust.ofCode(a[1] as int)).toString()),
      'dates.business_calendar.count_business_days': _f('date date int list:date', 'int',
          (a) => _cal(a[2], a[3]).countBusinessDays(_d(a[0]), _d(a[1]))),
      'dates.business_calendar.payment_date': _f(
          'date int int int enum int list:date',
          'date',
          (a) => _cal(a[5], a[6])
              .paymentDate(_d(a[0]), a[1] as int, a[2] as int, a[3] as int, Adjust.ofCode(a[4] as int))
              .toString()),
      'dates.business_calendar.nth_business_day_of_month': _f('int int int int list:date', 'date',
          (a) => _cal(a[3], a[4]).nthBusinessDayOfMonth(a[0] as int, a[1] as int, a[2] as int).toString()),
      'dates.ages.age': _f('date date', 'int', (a) => Ages.age(_d(a[0]), _d(a[1]))),
      'dates.ages.school_entry_year': _f('date', 'int', (a) => Ages.schoolEntryYear(_d(a[0]))),
    };
