// 実行役（runner/runner.dart）が呼ぶ「日付の読み書き」モジュールの関数の表。公開 API の一部ではない。
import '../dates_calc/core.dart';
import 'date_text.dart';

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

Map<String, _F> datesTextFunctions() => {
      'dates.text.parse_date': _f('string', 'date', (a) => DateText.parseDate(_s(a[0])).toString()),
      'dates.text.format_date': _f('date string', 'string', (a) => DateText.formatDate(_d(a[0]), _s(a[1]))),
      'dates.text.format_range':
          _f('date date enum', 'string', (a) => DateText.formatRange(_d(a[0]), _d(a[1]), _i(a[2]))),
      'dates.text.parse_year_month': _f('string', 'string', (a) => DateText.parseYearMonth(_s(a[0]))),
      'dates.text.format_year_month':
          _f('string enum', 'string', (a) => DateText.formatYearMonth(_s(a[0]), _i(a[1]))),
    };
