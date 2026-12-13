// report モジュールのテスト（全言語共通の正解表 report_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/report/runner_report.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = reportFunctions();
    expect(fns.length, 10);
    final n = checkWire(['report_break.tsv', 'report_format.tsv', 'report_page.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
