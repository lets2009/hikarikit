import 'package:hikarikit/hikarikit.dart';
import 'package:hikarikit/src/dates_calc/core.dart' show DatesCore; // 内部の部品（通日の往復の確認用）
import 'package:test/test.dart';

import 'vectors.dart';

// ---- 日付の拡充（日付の計算・日付の読み書き・会社のカレンダー・旧暦）の正解表を関数ごとに引く補助。
// 4 つのテストが共有する（見出しの fn 列で関数を選び、引数は a〜e の列、答えは expected）。

/// 関数の呼び出し: 引数の文字列 a〜e を受けて、実行役の取り決めと同じ書き方の文字列を返す
typedef ExtCall = String Function(List<String> a);

/// 正解表から、関数 [fn] の行 [a, b, c, d, e, expected] を返す
List<List<String>> extFnRows(List<String> tables, String fn) {
  final out = <List<String>>[];
  for (final t in tables) {
    for (final r in readTsv(t)) {
      if (r.isNotEmpty && r[0] == fn) {
        final c = [...r];
        while (c.length < 7) {
          c.add('');
        }
        out.add(c.sublist(1, 7));
      }
    }
  }
  return out;
}

/// 正解表の日付の引数。存在しない日（2100-02-29 など）は INVALID（実行役の取り決めと同じ）
Ymd extDate(String s) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(s);
  if (m == null) throw HikariKitDateException(DateErrorKind.invalid, '日付ではありません: $s');
  final y = int.parse(m[1]!), mo = int.parse(m[2]!), d = int.parse(m[3]!);
  if (y < 1 || mo < 1 || mo > 12 || d < 1 || d > Ymd.daysInMonth(y, mo)) {
    throw HikariKitDateException(DateErrorKind.invalid, '存在しない日付です: $s');
  }
  return Ymd(y, mo, d);
}

int extInt(String s) => int.parse(s);

String extWireTable(List<List<String>> rows) => rows
    .map((r) => r
        .map((c) => c
            .replaceAll('\\', '\\\\')
            .replaceAll(';', '\;')
            .replaceAll('|', '\\|')
            .replaceAll('\t', '\\t')
            .replaceAll('\n', '\\n'))
        .join('|'))
    .join(';');

String extWireDates(List<Ymd> ds) => ds.map((d) => d.toString()).join('|');
String extWireInts(List<int> xs) => xs.join('|');
String extWireNull(String? s) => s ?? '!NULL';

/// 例外を !RANGE・!INVALID・!PARSE（場所つきは !INVALID@場所）にして、結果の文字列を返す
String extOutcome(String Function() f) {
  try {
    return f();
  } on HikariKitDateException catch (e) {
    // 会社のカレンダーの定義の誤りだけ場所（where）を持つ。そのモジュールが無くてもこのテストが動くよう dynamic で読む
    final dynamic d = e;
    final String? where = e.runtimeType.toString() == 'HikariKitCalendarException' ? d.where as String? : null;
    return '!${e.kindName}${where == null ? '' : '@$where'}';
  }
}

/// 全関数・全件を照合する。どの関数にも 1 行以上あること、不一致が無いことを確かめる。戻りは照合した行の数
int extCheckFunctions(List<String> tables, Map<String, ExtCall> fns) {
  var count = 0;
  final ng = <String>[];
  for (final fid in fns.keys.toList()..sort()) {
    final rows = extFnRows(tables, fid);
    if (rows.isEmpty) ng.add('正解表に行がありません: $fid');
    for (final r in rows) {
      final got = extOutcome(() => fns[fid]!(r.sublist(0, 5)));
      if (got != r[5]) ng.add('$fid ${r.sublist(0, 5)}\n  期待=[${r[5]}]\n  結果=[$got]');
    }
    count += rows.length;
  }
  if (ng.isNotEmpty) fail('${ng.length} 件の不一致（$count 件中）\n${ng.take(20).join('\n')}');
  return count;
}

final _tables = ['weekday', 'add', 'diff', 'month', 'week', 'fiscal', 'period', 'era']
    .map((n) => 'dates_ext_calc_$n.tsv')
    .toList();

final Map<String, ExtCall> _fns = {
  'dates.calc.weekday': (a) => '${DateCalc.weekday(extDate(a[0]), extInt(a[1]))}',
  'dates.calc.weekday_name': (a) => DateCalc.weekdayName(extDate(a[0]), extInt(a[1])),
  'dates.calc.is_weekend': (a) => '${DateCalc.isWeekend(extDate(a[0]))}',
  'dates.calc.next_weekday': (a) => DateCalc.nextWeekday(extDate(a[0]), extInt(a[1]), a[2] == 'true').toString(),
  'dates.calc.prev_weekday': (a) => DateCalc.prevWeekday(extDate(a[0]), extInt(a[1]), a[2] == 'true').toString(),
  'dates.calc.nth_weekday': (a) => DateCalc.nthWeekday(extInt(a[0]), extInt(a[1]), extInt(a[2]), extInt(a[3])).toString(),
  'dates.calc.add_days': (a) => DateCalc.addDays(extDate(a[0]), extInt(a[1])).toString(),
  'dates.calc.add_weeks': (a) => DateCalc.addWeeks(extDate(a[0]), extInt(a[1])).toString(),
  'dates.calc.add_months': (a) => DateCalc.addMonths(extDate(a[0]), extInt(a[1]), extInt(a[2])).toString(),
  'dates.calc.add_years': (a) => DateCalc.addYears(extDate(a[0]), extInt(a[1]), extInt(a[2])).toString(),
  'dates.calc.add_ymd': (a) =>
      DateCalc.addYmd(extDate(a[0]), extInt(a[1]), extInt(a[2]), extInt(a[3]), extInt(a[4])).toString(),
  'dates.calc.diff_days': (a) => '${DateCalc.diffDays(extDate(a[0]), extDate(a[1]))}',
  'dates.calc.diff_weeks': (a) => '${DateCalc.diffWeeks(extDate(a[0]), extDate(a[1]))}',
  'dates.calc.diff_months': (a) => '${DateCalc.diffMonths(extDate(a[0]), extDate(a[1]))}',
  'dates.calc.diff_years': (a) => '${DateCalc.diffYears(extDate(a[0]), extDate(a[1]))}',
  'dates.calc.diff_ymd': (a) => extWireInts(DateCalc.diffYmd(extDate(a[0]), extDate(a[1]))),
  'dates.calc.first_of_month': (a) => DateCalc.firstOfMonth(extDate(a[0])).toString(),
  'dates.calc.end_of_month': (a) => DateCalc.endOfMonth(extDate(a[0])).toString(),
  'dates.calc.days_in_month': (a) => '${DateCalc.daysInMonth(extInt(a[0]), extInt(a[1]))}',
  'dates.calc.is_leap_year': (a) => '${DateCalc.isLeapYear(extInt(a[0]))}',
  'dates.calc.day_of_year': (a) => '${DateCalc.dayOfYear(extDate(a[0]))}',
  'dates.calc.add_year_month': (a) => DateCalc.addYearMonth(a[0], extInt(a[1])),
  'dates.calc.diff_year_month': (a) => '${DateCalc.diffYearMonth(a[0], a[1])}',
  'dates.calc.list_year_months': (a) => DateCalc.listYearMonths(a[0], a[1]).join('|'),
  'dates.calc.week_start': (a) => DateCalc.weekStart(extDate(a[0]), extInt(a[1])).toString(),
  'dates.calc.week_end': (a) => DateCalc.weekEnd(extDate(a[0]), extInt(a[1])).toString(),
  'dates.calc.iso_week': (a) => '${DateCalc.isoWeek(extDate(a[0]))}',
  'dates.calc.iso_week_year': (a) => '${DateCalc.isoWeekYear(extDate(a[0]))}',
  'dates.calc.week_of_month': (a) => '${DateCalc.weekOfMonth(extDate(a[0]), extInt(a[1]))}',
  'dates.calc.fiscal_year': (a) => '${DateCalc.fiscalYear(extDate(a[0]), extInt(a[1]))}',
  'dates.calc.fiscal_year_start': (a) => DateCalc.fiscalYearStart(extInt(a[0]), extInt(a[1])).toString(),
  'dates.calc.fiscal_year_end': (a) => DateCalc.fiscalYearEnd(extInt(a[0]), extInt(a[1])).toString(),
  'dates.calc.fiscal_quarter': (a) => '${DateCalc.fiscalQuarter(extDate(a[0]), extInt(a[1]))}',
  'dates.calc.quarter_start': (a) => DateCalc.quarterStart(extDate(a[0]), extInt(a[1])).toString(),
  'dates.calc.quarter_end': (a) => DateCalc.quarterEnd(extDate(a[0]), extInt(a[1])).toString(),
  'dates.calc.fiscal_half': (a) => '${DateCalc.fiscalHalf(extDate(a[0]), extInt(a[1]))}',
  'dates.calc.overlaps': (a) => '${DateCalc.overlaps(extDate(a[0]), extDate(a[1]), extDate(a[2]), extDate(a[3]))}',
  'dates.calc.overlap_days': (a) =>
      '${DateCalc.overlapDays(extDate(a[0]), extDate(a[1]), extDate(a[2]), extDate(a[3]))}',
  'dates.calc.list_days': (a) => extWireDates(DateCalc.listDays(extDate(a[0]), extDate(a[1]), extInt(a[2]))),
  'dates.calc.is_valid_date': (a) => '${DateCalc.isValidDate(a[0])}',
  'dates.wareki.era_of': (a) => DateCalc.eraOf(extDate(a[0])),
  'dates.wareki.era_year': (a) => '${DateCalc.eraYear(extDate(a[0]))}',
  'dates.wareki.eras': (a) => extWireTable(DateCalc.eras()),
  'dates.wareki.to_seireki': (a) => '${DateCalc.toSeireki(a[0], extInt(a[1]))}',
  'dates.wareki.year_from_code': (a) => '${DateCalc.yearFromCode(a[0], extInt(a[1]))}',
  'dates.wareki.from_code': (a) => DateCalc.fromCode(a[0], extInt(a[1])).toString(),
  'dates.wareki.to_code': (a) => DateCalc.toCode(extDate(a[0]), extInt(a[1])),
  'dates.wareki.code_to_ymd': (a) => DateCalc.codeToYmd(a[0], extInt(a[1])),
  'dates.wareki.ymd_to_code': (a) => DateCalc.ymdToCode(a[0], extInt(a[1])),
  'dates.wareki.format_with_rule': (a) => DateCalc.formatWithRule(extDate(a[0]), extInt(a[1]), extInt(a[2])),
  'dates.calc.eto_of_year': (a) => DateCalc.etoOfYear(extInt(a[0])),
  'dates.calc.eto_of_day': (a) => DateCalc.etoOfDay(extDate(a[0])),
  'dates.ages.school_grade': (a) => '${DateCalc.schoolGrade(extDate(a[0]), extDate(a[1]))}',
};

String _kind(void Function() f) {
  try {
    f();
    return 'ok';
  } on HikariKitDateException catch (e) {
    return e.kindName;
  }
}

void main() {
  test('全関数の正解表（53 関数）', () {
    expect(_fns.length, 53);
    final n = extCheckFunctions(_tables, _fns);
    expect(n, greaterThan(3000));
  });

  test('日付型で受け渡す', () {
    expect(DateCalc.addMonths(Ymd(2026, 1, 31), 1), Ymd(2026, 2, 28));
    expect(DateCalc.addMonths(Ymd(2026, 1, 31), 1, DateCalc.endOverflow), Ymd(2026, 3, 3));
    expect(DateCalc.diffYmd(Ymd(2026, 1, 31), Ymd(2027, 3, 1)), [1, 1, 1]);
    expect(DateCalc.eraOf(Ymd.fromDateTime(DateTime(2026, 12, 10, 23, 59))), '令和');
    expect(DateCalc.weekdayName(Ymd(2026, 12, 10), DateCalc.nameLong), '木曜日');
    expect(DateCalc.etoOfDay(Ymd(2000, 1, 1)), '戊午');
  });

  test('範囲とエラーの種類', () {
    expect(_kind(() => DateCalc.addDays(Ymd(9999, 12, 31), 1)), 'RANGE');
    expect(_kind(() => DateCalc.addDays(Ymd(2026, 1, 1), 9007199254740993)), 'RANGE');
    expect(_kind(() => DateCalc.nthWeekday(2026, 2, 5, 1)), 'INVALID');
    expect(_kind(() => DateCalc.eraOf(Ymd(1872, 12, 31))), 'RANGE');
    expect(_kind(() => DateCalc.addMonths(Ymd(2026, 1, 1), 1, 3)), 'INVALID');
  });

  test('一覧は 3,700 個まで', () {
    expect(DateCalc.listDays(Ymd(2026, 1, 1), Ymd(2036, 1, 1)).length, 3653);
    expect(() => DateCalc.listDays(Ymd(2000, 1, 1), Ymd(2020, 1, 1)), throwsA(isA<HikariKitDateException>()));
  });

  test('通日と標準の曜日が一致する', () {
    var n = DatesCore.minOrd;
    while (n <= DatesCore.maxOrd) {
      final (y, m, d) = DatesCore.fromOrd(n);
      expect(DatesCore.toOrd(y, m, d), n);
      n += 211;
    }
    expect(DatesCore.fromOrd(DatesCore.maxOrd).$1, 9999);
    final c = Ymd(2026, 12, 10);
    expect(DatesCore.isoWd(DatesCore.ordOf(c)), c.weekday);
  });
}
