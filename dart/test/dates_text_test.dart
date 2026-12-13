import 'package:hikarikit/hikarikit.dart';
import 'package:test/test.dart';

import 'dates_calc_test.dart' show ExtCall, extCheckFunctions, extDate, extInt;

final _tables = ['dates_ext_text_parse.tsv', 'dates_ext_text_format.tsv'];

final Map<String, ExtCall> _fns = {
  'dates.text.parse_date': (a) => DateText.parseDate(a[0]).toString(),
  'dates.text.format_date': (a) => DateText.formatDate(extDate(a[0]), a[1]),
  'dates.text.format_range': (a) => DateText.formatRange(extDate(a[0]), extDate(a[1]), extInt(a[2])),
  'dates.text.parse_year_month': (a) => DateText.parseYearMonth(a[0]),
  'dates.text.format_year_month': (a) => DateText.formatYearMonth(a[0], extInt(a[1])),
};

void main() {
  test('全関数の正解表（5 関数）', () {
    expect(_fns.length, 5);
    final n = extCheckFunctions(_tables, _fns);
    expect(n, greaterThan(800));
  });

  test('読み取りは日付型で返す', () {
    expect(DateText.parseDate('令和8年1月5日（月）'), Ymd(2026, 1, 5));
    expect(DateText.parseDate('令和元年5月1日'), Ymd(2019, 5, 1));
    expect(DateText.parseDate('二〇二六年十二月十日'), Ymd(2026, 12, 10));
    expect(DateText.parseDate('２０２６／１２／１０'), Ymd(2026, 12, 10));
  });

  test('誤りの種類', () {
    for (final (text, kind) in [
      ('1/5', 'PARSE'),
      ('2026/2/30', 'INVALID'),
      ('2026年1月5日(火)', 'INVALID'),
      ('平成32年1月1日', 'INVALID'),
      ('20 26年1月5日', 'PARSE'),
      ('', 'PARSE'),
      ('１２３４５６７８９０１２３４５６７８９０年1月1日', 'PARSE'),
    ]) {
      try {
        DateText.parseDate(text);
        fail('読めてしまった: $text');
      } on HikariKitDateException catch (e) {
        expect(e.kindName, kind, reason: text);
      }
    }
    // 桁の大きい漢数字でもあふれずに RANGE になる
    expect(() => DateText.parseDate('令和一二三四五六七八九〇一二三四五六七八九〇年1月1日'), throwsA(isA<HikariKitDateException>()));
  });

  test('書式', () {
    expect(DateText.formatDate(Ymd(2026, 12, 10), 'ggge年m月d日(aaa)'), '令和8年12月10日(木)');
    expect(DateText.formatRange(Ymd(2026, 4, 1), Ymd(2026, 4, 30), DateText.rangeSeirekiShort), '2026年4月1日〜30日');
    expect(DateText.formatYearMonth('2026-12', DateText.ymAbbrZero), 'R08.12');
    expect(DateText.parseYearMonth('令和8年12月分'), '2026-12');
  });
}
