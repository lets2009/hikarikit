// aggregate モジュールのテスト（全言語共通の正解表 aggregate_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/aggregate/runner_aggregate.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = aggregateFunctions();
    expect(fns.length, 9);
    final n = checkWire(['aggregate_age.tsv', 'aggregate_cross.tsv', 'aggregate_histogram.tsv', 'aggregate_period.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
