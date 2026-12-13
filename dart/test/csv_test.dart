// CSV・TSV モジュールのテスト（全言語共通の正解表 csv_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/csv/csv.dart';
import 'package:hikarikit/src/csv/runner_csv.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = csvFunctions();
    expect(fns.length, 16);
    final n = checkWire(['csv_line.tsv', 'csv_sheet.tsv', 'csv_cell.tsv'], fns);
    expect(n > 100, isTrue);
  });

  test('代表例', () {
    expect(CsvLine.quoteField('a,b', 0, 0), '"a,b"');
    expect(CsvCell.columnToNumber('XFD'), 16384);
  });
}
