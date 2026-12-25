// 実行役（runner/runner.dart）が呼ぶ「日付の計算」モジュールの関数の表。公開 API の一部ではない。
import 'core.dart';
import 'date_calc.dart';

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
int _i(Object? o) => o as int;
String _s(Object? o) => o as String;
List<String> _ds(List<Ymd> xs) => [for (final x in xs) x.toString()];

Map<String, _F> datesCalcFunctions() => {
      'dates.calc.weekday': _f('date enum', 'int', (a) => DateCalc.weekday(_d(a[0]), _i(a[1]))),
      'dates.calc.weekday_name': _f('date enum', 'string', (a) => DateCalc.weekdayName(_d(a[0]), _i(a[1]))),
      'dates.calc.is_weekend': _f('date', 'bool', (a) => DateCalc.isWeekend(_d(a[0]))),
      'dates.calc.next_weekday':
          _f('date enum bool', 'date', (a) => DateCalc.nextWeekday(_d(a[0]), _i(a[1]), a[2] as bool).toString()),
      'dates.calc.prev_weekday':
          _f('date enum bool', 'date', (a) => DateCalc.prevWeekday(_d(a[0]), _i(a[1]), a[2] as bool).toString()),
      'dates.calc.nth_weekday': _f('int int int enum', 'date',
          (a) => DateCalc.nthWeekday(_i(a[0]), _i(a[1]), _i(a[2]), _i(a[3])).toString()),
      'dates.calc.add_days': _f('date int', 'date', (a) => DateCalc.addDays(_d(a[0]), _i(a[1])).toString()),
      'dates.calc.add_weeks': _f('date int', 'date', (a) => DateCalc.addWeeks(_d(a[0]), _i(a[1])).toString()),
      'dates.calc.add_months':
          _f('date int enum', 'date', (a) => DateCalc.addMonths(_d(a[0]), _i(a[1]), _i(a[2])).toString()),
      'dates.calc.add_years':
          _f('date int enum', 'date', (a) => DateCalc.addYears(_d(a[0]), _i(a[1]), _i(a[2])).toString()),
      'dates.calc.add_ymd': _f('date int int int enum', 'date',
          (a) => DateCalc.addYmd(_d(a[0]), _i(a[1]), _i(a[2]), _i(a[3]), _i(a[4])).toString()),
      'dates.calc.diff_days': _f('date date', 'int', (a) => DateCalc.diffDays(_d(a[0]), _d(a[1]))),
      'dates.calc.diff_weeks': _f('date date', 'int', (a) => DateCalc.diffWeeks(_d(a[0]), _d(a[1]))),
      'dates.calc.diff_months': _f('date date', 'int', (a) => DateCalc.diffMonths(_d(a[0]), _d(a[1]))),
      'dates.calc.diff_years': _f('date date', 'int', (a) => DateCalc.diffYears(_d(a[0]), _d(a[1]))),
      'dates.calc.diff_ymd': _f('date date', 'list:int', (a) => DateCalc.diffYmd(_d(a[0]), _d(a[1]))),
      'dates.calc.first_of_month': _f('date', 'date', (a) => DateCalc.firstOfMonth(_d(a[0])).toString()),
      'dates.calc.end_of_month': _f('date', 'date', (a) => DateCalc.endOfMonth(_d(a[0])).toString()),
      'dates.calc.days_in_month': _f('int int', 'int', (a) => DateCalc.daysInMonth(_i(a[0]), _i(a[1]))),
      'dates.calc.is_leap_year': _f('int', 'bool', (a) => DateCalc.isLeapYear(_i(a[0]))),
      'dates.calc.day_of_year': _f('date', 'int', (a) => DateCalc.dayOfYear(_d(a[0]))),
      'dates.calc.add_year_month':
          _f('string int', 'string', (a) => DateCalc.addYearMonth(_s(a[0]), _i(a[1]))),
      'dates.calc.diff_year_month':
          _f('string string', 'int', (a) => DateCalc.diffYearMonth(_s(a[0]), _s(a[1]))),
      'dates.calc.list_year_months':
          _f('string string', 'list:string', (a) => DateCalc.listYearMonths(_s(a[0]), _s(a[1]))),
      'dates.calc.week_start': _f('date enum', 'date', (a) => DateCalc.weekStart(_d(a[0]), _i(a[1])).toString()),
      'dates.calc.week_end': _f('date enum', 'date', (a) => DateCalc.weekEnd(_d(a[0]), _i(a[1])).toString()),
      'dates.calc.iso_week': _f('date', 'int', (a) => DateCalc.isoWeek(_d(a[0]))),
      'dates.calc.iso_week_year': _f('date', 'int', (a) => DateCalc.isoWeekYear(_d(a[0]))),
      'dates.calc.week_of_month': _f('date enum', 'int', (a) => DateCalc.weekOfMonth(_d(a[0]), _i(a[1]))),
      'dates.calc.fiscal_year': _f('date int', 'int', (a) => DateCalc.fiscalYear(_d(a[0]), _i(a[1]))),
      'dates.calc.fiscal_year_start':
          _f('int int', 'date', (a) => DateCalc.fiscalYearStart(_i(a[0]), _i(a[1])).toString()),
      'dates.calc.fiscal_year_end':
          _f('int int', 'date', (a) => DateCalc.fiscalYearEnd(_i(a[0]), _i(a[1])).toString()),
      'dates.calc.fiscal_quarter': _f('date int', 'int', (a) => DateCalc.fiscalQuarter(_d(a[0]), _i(a[1]))),
      'dates.calc.quarter_start':
          _f('date int', 'date', (a) => DateCalc.quarterStart(_d(a[0]), _i(a[1])).toString()),
      'dates.calc.quarter_end': _f('date int', 'date', (a) => DateCalc.quarterEnd(_d(a[0]), _i(a[1])).toString()),
      'dates.calc.fiscal_half': _f('date int', 'int', (a) => DateCalc.fiscalHalf(_d(a[0]), _i(a[1]))),
      'dates.calc.overlaps':
          _f('date date date date', 'bool', (a) => DateCalc.overlaps(_d(a[0]), _d(a[1]), _d(a[2]), _d(a[3]))),
      'dates.calc.overlap_days': _f(
          'date date date date', 'int', (a) => DateCalc.overlapDays(_d(a[0]), _d(a[1]), _d(a[2]), _d(a[3]))),
      'dates.calc.list_days':
          _f('date date int', 'list:date', (a) => _ds(DateCalc.listDays(_d(a[0]), _d(a[1]), _i(a[2])))),
      'dates.calc.is_valid_date': _f('string', 'bool', (a) => DateCalc.isValidDate(_s(a[0]))),
      'dates.wareki.era_of': _f('date', 'string', (a) => DateCalc.eraOf(_d(a[0]))),
      'dates.wareki.era_year': _f('date', 'int', (a) => DateCalc.eraYear(_d(a[0]))),
      'dates.wareki.eras': _f('', 'table', (a) => DateCalc.eras()),
      'dates.wareki.to_seireki': _f('string int', 'int', (a) => DateCalc.toSeireki(_s(a[0]), _i(a[1]))),
      'dates.wareki.year_from_code': _f('string enum', 'int', (a) => DateCalc.yearFromCode(_s(a[0]), _i(a[1]))),
      'dates.wareki.from_code': _f('string enum', 'date', (a) => DateCalc.fromCode(_s(a[0]), _i(a[1])).toString()),
      'dates.wareki.to_code': _f('date enum', 'string', (a) => DateCalc.toCode(_d(a[0]), _i(a[1]))),
      'dates.wareki.code_to_ymd': _f('string enum', 'string', (a) => DateCalc.codeToYmd(_s(a[0]), _i(a[1]))),
      'dates.wareki.ymd_to_code': _f('string enum', 'string', (a) => DateCalc.ymdToCode(_s(a[0]), _i(a[1]))),
      'dates.wareki.format_with_rule':
          _f('date enum enum', 'string', (a) => DateCalc.formatWithRule(_d(a[0]), _i(a[1]), _i(a[2]))),
      'dates.calc.eto_of_year': _f('int', 'string', (a) => DateCalc.etoOfYear(_i(a[0]))),
      'dates.calc.eto_of_day': _f('date', 'string', (a) => DateCalc.etoOfDay(_d(a[0]))),
      'dates.ages.school_grade': _f('date date', 'int', (a) => DateCalc.schoolGrade(_d(a[0]), _d(a[1]))),
    };
